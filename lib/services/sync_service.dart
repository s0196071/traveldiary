import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart' show FirebaseException;
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:path/path.dart' as p;

import '../config.dart';
import '../l10n.dart';
import '../models.dart';
import '../store.dart';
import 'auth_service.dart';
import 'photo_service.dart';

/// Синхронизация записей с сервером.
///
/// • Тексты и данные записей — Firestore: users/{uid}/entries/{id}.
/// • Фотографии — Yandex Object Storage через облачную функцию (временные ссылки).
/// • Побеждает более новая версия записи (по времени изменения).
/// • Приложение работает и без интернета: изменения уходят на сервер при следующей синхронизации.
class SyncService {
  SyncService._();
  static final SyncService instance = SyncService._();

  Timer? _debounce;
  Future<bool>? _current;
  bool _again = false;

  /// true, пока идёт загрузка записей при входе в аккаунт (для надписи «Загружаем…»).
  final ValueNotifier<bool> loading = ValueNotifier(false);

  /// Текст последней ошибки (для показа пользователю).
  String? lastError;

  void init() {
    AppStore.instance.onLocalChange = schedule;
  }

  /// Запускает синхронизацию через пару секунд после изменения.
  void schedule() {
    if (AuthService.user == null) return;
    _debounce?.cancel();
    _debounce = Timer(const Duration(seconds: 2), () => sync());
  }

  /// true — всё синхронизировано; false — ошибка (см. [lastError]).
  ///
  /// [initial] — первая загрузка при входе: на это время показывается надпись
  /// «Загружаем ваши записи…». Только для вошедших пользователей.
  Future<bool> sync({bool initial = false}) {
    if (AuthService.user == null) return Future.value(false);
    if (initial) loading.value = true;
    if (_current != null) {
      _again = true;
      return _current!;
    }
    final f = _run().whenComplete(() {
      _current = null;
      loading.value = false;
      if (_again) {
        _again = false;
        schedule();
      }
    });
    _current = f;
    return f;
  }

  Future<bool> _run() async {
    final user = AuthService.user;
    if (user == null) return false;
    try {
      await _syncAll(user.uid);
      lastError = null;
      return true;
    } on FirebaseException catch (e) {
      debugPrint('Sync firebase error: ${e.code} ${e.message}');
      lastError = e.code == 'permission-denied'
          ? tr('нет доступа к базе (проверьте правила Firestore)')
          : e.code == 'unavailable'
              ? tr('нет связи с сервером')
              : '${e.code}';
      return false;
    } catch (e) {
      debugPrint('Sync error: $e');
      lastError = e is TimeoutException || e is SocketException
          ? tr('нет связи с сервером')
          : '$e';
      return false;
    }
  }

  // ───────────────────────── основная логика ─────────────────────────

  Future<void> _syncAll(String uid) async {
    // Профиль синхронизируем первым; его сбой не мешает записям.
    try {
      await _syncProfile(uid);
    } catch (e) {
      debugPrint('Profile sync error: $e');
    }

    final store = AppStore.instance;
    final dir = await PhotoService.photosDir();
    final col =
        FirebaseFirestore.instance.collection('users').doc(uid).collection('entries');

    // GetOptions(source: server): без интернета будет ошибка, а не «успех» из кэша.
    final snap = await col
        .get(const GetOptions(source: Source.server))
        .timeout(const Duration(seconds: 20));
    final remote = <String, Map<String, dynamic>>{
      for (final d in snap.docs) d.id: d.data(),
    };

    // 1. Сервер → телефон: берём записи, которые там новее.
    for (final id in remote.keys) {
      final data = remote[id]!;
      final rUpdated = (data['updatedAt'] as num?)?.toInt() ?? 0;
      final local = store.findAny(id);
      final lUpdated = local?.updatedAt.millisecondsSinceEpoch ?? -1;
      final names = _names(data);

      if (local == null || rUpdated > lUpdated) {
        final deleted = data['deleted'] == true;
        final photos = deleted ? <String>[] : await _resolvePhotos(uid, id, names, dir);
        if (local != null) {
          for (final old in local.photos) {
            if (!photos.contains(old)) _deleteFile(old);
          }
        }
        store.applyFromSync(Entry.fromJson({...data, 'id': id, 'photos': photos}));
      } else if (rUpdated == lUpdated && local != null && !local.deleted) {
        // Версии совпадают: докачиваем фото, которых нет на этом телефоне.
        final have = local.photos.map(p.basename).toSet();
        if (names.any((n) => !have.contains(n))) {
          final photos = await _resolvePhotos(uid, id, names, dir);
          if (photos.length != local.photos.length) {
            local.photos = photos;
            store.applyFromSync(local);
          }
        }
      }
    }

    // 2. Телефон → сервер: отправляем то, что у нас новее.
    for (final e in store.allForSync) {
      final r = remote[e.id];
      final rUpdated = (r?['updatedAt'] as num?)?.toInt() ?? -1;
      if (e.updatedAt.millisecondsSinceEpoch <= rUpdated) continue;

      final remoteNames = r == null ? <String>[] : _names(r);
      final names = <String>[];
      if (!e.deleted) {
        for (final path in e.photos) {
          final name = p.basename(path);
          if (!remoteNames.contains(name)) {
            if (!File(path).existsSync()) continue;
            await _upload(e.id, name, path);
          }
          names.add(name);
        }
      }
      await col
          .doc(e.id)
          .set(_toRemote(e, names))
          .timeout(const Duration(seconds: 30));

      // Удаляем из облака фото, которых в записи больше нет.
      for (final n in remoteNames) {
        if (!names.contains(n)) {
          try {
            await _call({'action': 'delete', 'key': 'users/$uid/${e.id}/$n'});
          } catch (err) {
            debugPrint('Delete photo error: $err');
          }
        }
      }
    }
  }

  // ───────────────────────── профиль ─────────────────────────

  /// Профиль: users/{uid}/profile/main; аватар — в хранилище как users/{uid}/profile/<имя>.
  Future<void> _syncProfile(String uid) async {
    final store = AppStore.instance;
    final dir = await PhotoService.photosDir();
    final ref = FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection('profile')
        .doc('main');
    final snap = await ref
        .get(const GetOptions(source: Source.server))
        .timeout(const Duration(seconds: 20));
    final r = snap.data();

    // Первый вход в новый аккаунт: профиль пуст везде — подставляем e-mail регистрации.
    // Делаем это один раз; дальше поле можно менять свободно.
    final loginEmail = AuthService.user?.email;
    if (r == null &&
        store.profileUpdatedAt == 0 &&
        store.profile.email.isEmpty &&
        loginEmail != null &&
        loginEmail.isNotEmpty) {
      final pr = store.profile;
      store.saveProfile(Profile(
        name: pr.name,
        surname: pr.surname,
        gender: pr.gender,
        email: loginEmail,
        home: pr.home,
        avatar: pr.avatar,
      ));
    }

    final rUpdated = (r?['updatedAt'] as num?)?.toInt() ?? 0;
    final lUpdated = store.profileUpdatedAt;
    final rAvatar = (r?['avatarName'] as String?) ?? '';

    if (r != null && rUpdated > lUpdated) {
      // Сервер → телефон.
      String? avatar;
      if (rAvatar.isNotEmpty) {
        final path = p.join(dir.path, rAvatar);
        if (!File(path).existsSync()) {
          try {
            final res = await _call({'action': 'download', 'key': 'users/$uid/profile/$rAvatar'});
            final resp = await http
                .get(Uri.parse(res['url'] as String))
                .timeout(const Duration(seconds: 60));
            if (resp.statusCode == 200) await File(path).writeAsBytes(resp.bodyBytes);
          } catch (err) {
            debugPrint('Avatar download error: $err');
          }
        }
        if (File(path).existsSync()) avatar = path;
      }
      String s(String k) => (r[k] as String?) ?? '';
      store.applyProfileFromSync(
        Profile(
          name: s('name'),
          surname: s('surname'),
          gender: s('gender'),
          email: s('email'),
          home: s('home'),
          avatar: avatar,
        ),
        rUpdated,
      );
    } else if (lUpdated > rUpdated) {
      // Телефон → сервер.
      final pr = store.profile;
      var avatarName = '';
      final path = pr.avatar;
      if (path != null && File(path).existsSync()) {
        avatarName = p.basename(path);
        if (avatarName != rAvatar) await _upload('profile', avatarName, path);
      }
      await ref.set({
        'name': pr.name,
        'surname': pr.surname,
        'gender': pr.gender,
        'email': pr.email,
        'home': pr.home,
        'avatarName': avatarName,
        'updatedAt': lUpdated,
      }).timeout(const Duration(seconds: 30));
      if (rAvatar.isNotEmpty && rAvatar != avatarName) {
        try {
          await _call({'action': 'delete', 'key': 'users/$uid/profile/$rAvatar'});
        } catch (err) {
          debugPrint('Delete avatar error: $err');
        }
      }
    }
  }

  // ───────────────────────── вспомогательное ─────────────────────────

  List<String> _names(Map<String, dynamic> data) =>
      ((data['photoNames'] as List?) ?? const []).map((e) => e.toString()).toList();

  Map<String, dynamic> _toRemote(Entry e, List<String> names) {
    final m = e.toJson();
    m.remove('photos');
    m['photoNames'] = names;
    return m;
  }

  void _deleteFile(String path) {
    try {
      final f = File(path);
      if (f.existsSync()) f.deleteSync();
    } catch (_) {}
  }

  /// Возвращает пути к фото записи (в нужном порядке); недостающие скачивает.
  Future<List<String>> _resolvePhotos(
      String uid, String entryId, List<String> names, Directory dir) async {
    final out = <String>[];
    for (final n in names) {
      final path = p.join(dir.path, n);
      if (!File(path).existsSync()) {
        try {
          final res = await _call({'action': 'download', 'key': 'users/$uid/$entryId/$n'});
          final r = await http
              .get(Uri.parse(res['url'] as String))
              .timeout(const Duration(seconds: 60));
          if (r.statusCode == 200) {
            await File(path).writeAsBytes(r.bodyBytes);
          } else {
            debugPrint('Photo download status ${r.statusCode}');
          }
        } catch (err) {
          debugPrint('Photo download error: $err');
        }
      }
      if (File(path).existsSync()) out.add(path);
    }
    return out;
  }

  Future<void> _upload(String entryId, String name, String path) async {
    final ctype = _contentType(name);
    final res = await _call({
      'action': 'upload',
      'entryId': entryId,
      'filename': name,
      'contentType': ctype,
    });
    final bytes = await File(path).readAsBytes();
    final r = await http
        .put(Uri.parse(res['url'] as String), headers: {'Content-Type': ctype}, body: bytes)
        .timeout(const Duration(seconds: 90));
    if (r.statusCode != 200) {
      throw Exception(trf('загрузка фото: код {code}', {'code': r.statusCode}));
    }
  }

  String _contentType(String name) {
    final ext = p.extension(name).toLowerCase();
    if (ext == '.png') return 'image/png';
    if (ext == '.webp') return 'image/webp';
    return 'image/jpeg';
  }

  /// Запрос к облачной функции Yandex Cloud с токеном Firebase.
  Future<Map<String, dynamic>> callFunction(Map<String, dynamic> body) => _call(body);

  Future<Map<String, dynamic>> _call(Map<String, dynamic> body) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) throw Exception(tr('не выполнен вход'));
    final token = await user.getIdToken();
    final r = await http
        .post(
          Uri.parse(BackendConfig.photoFunctionUrl),
          // Токен Firebase передаём в теле: заголовок Authorization в Yandex Cloud
          // Functions проверяет сама платформа и отвечает 403.
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({...body, 'token': token}),
        )
        .timeout(const Duration(seconds: 30));
    if (r.statusCode != 200) {
      final text = utf8.decode(r.bodyBytes, allowMalformed: true);
      throw Exception(trf('функция фото: код {code} {text}', {
        'code': r.statusCode,
        'text': text.length > 160 ? text.substring(0, 160) : text,
      }));
    }
    final data = jsonDecode(utf8.decode(r.bodyBytes));
    return data is Map ? Map<String, dynamic>.from(data) : <String, dynamic>{};
  }
}
