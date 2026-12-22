import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'models.dart';

/// Простое локальное хранилище (JSON в shared_preferences).
class AppStore extends ChangeNotifier {
  AppStore._();
  static final AppStore instance = AppStore._();

  late SharedPreferences _prefs;
  final List<Entry> _entries = [];
  Profile profile = Profile();
  bool notifications = true;
  bool guest = false;

  /// Время напоминания о поездке: минут от полуночи (по умолчанию 09:00).
  int reminderMinutes = 540;

  /// Время последнего изменения профиля (для синхронизации между телефонами).
  int profileUpdatedAt = 0;

  /// Вызывается после каждого локального изменения записей (запускает синхронизацию).
  VoidCallback? onLocalChange;

  List<Entry> get entries => List.unmodifiable(_entries.where((e) => !e.deleted));

  /// Все записи, включая удалённые (нужны для синхронизации).
  List<Entry> get allForSync => List.of(_entries);

  Entry? findAny(String id) {
    for (final e in _entries) {
      if (e.id == id) return e;
    }
    return null;
  }

  Future<void> load() async {
    _prefs = await SharedPreferences.getInstance();
    try {
      final raw = _prefs.getString('entries');
      if (raw != null) {
        final list = jsonDecode(raw) as List;
        _entries
          ..clear()
          ..addAll(list.map((e) => Entry.fromJson(Map<String, dynamic>.from(e as Map))));
        // В архиве избранных не бывает (в том числе в старых данных).
        for (final e in _entries) {
          if (e.archived) e.favorite = false;
        }
      }
    } catch (_) {}
    try {
      final p = _prefs.getString('profile');
      if (p != null) {
        profile = Profile.fromJson(Map<String, dynamic>.from(jsonDecode(p) as Map));
      }
    } catch (_) {}
    notifications = _prefs.getBool('notifications') ?? true;
    guest = _prefs.getBool('guest') ?? false;
    reminderMinutes = _prefs.getInt('reminderMinutes') ?? 540;
    profileUpdatedAt = _prefs.getInt('profileUpdatedAt') ?? 0;
  }

  Entry? byId(String id) {
    for (final e in _entries) {
      if (e.id == id && !e.deleted) return e;
    }
    return null;
  }

  List<Entry> byKind(EntryKind k) =>
      _entries.where((e) => e.kind == k && !e.deleted).toList();

  void upsert(Entry e) {
    e.updatedAt = DateTime.now();
    e.deleted = false;
    if (e.archived) e.favorite = false;
    final i = _entries.indexWhere((x) => x.id == e.id);
    if (i >= 0) {
      final old = _entries[i];
      for (final p in old.photos) {
        if (!e.photos.contains(p)) _deleteFile(p);
      }
      _entries[i] = e;
    } else {
      _entries.add(e);
    }
    _saveEntries();
  }

  /// Запись не стирается совсем, а помечается удалённой, чтобы удаление
  /// дошло до сервера и других устройств.
  void delete(Entry e) {
    for (final p in e.photos) {
      _deleteFile(p);
    }
    e.photos = [];
    e.deleted = true;
    e.updatedAt = DateTime.now();
    _saveEntries();
  }

  void toggleFavorite(Entry e) {
    if (e.archived) return; // архивные записи не отмечаем избранными
    e.favorite = !e.favorite;
    e.updatedAt = DateTime.now();
    _saveEntries();
  }

  void toggleArchive(Entry e) {
    e.archived = !e.archived;
    if (e.archived) e.favorite = false; // в архиве не должно быть избранного
    e.updatedAt = DateTime.now();
    _saveEntries();
  }

  /// Применяет запись, полученную с сервера (без запуска новой синхронизации).
  void applyFromSync(Entry e) {
    if (e.archived) e.favorite = false;
    final i = _entries.indexWhere((x) => x.id == e.id);
    if (i >= 0) {
      _entries[i] = e;
    } else {
      _entries.add(e);
    }
    _saveEntries(local: false);
  }

  /// Очищает записи и фото на этом телефоне (при выходе из аккаунта).
  Future<void> clearAll() async {
    for (final e in _entries) {
      for (final p in e.photos) {
        _deleteFile(p);
      }
    }
    _entries.clear();
    // Профиль тоже очищаем: на телефоне не должно остаться данных прошлого аккаунта.
    profile = Profile();
    profileUpdatedAt = 0;
    _prefs.remove('profile');
    _prefs.remove('profileUpdatedAt');
    _saveEntries(local: false);
  }

  /// Меняем аватар, не затрагивая остальные поля профиля.
  void setAvatar(String path) {
    final p = profile;
    saveProfile(Profile(
      name: p.name,
      surname: p.surname,
      gender: p.gender,
      email: p.email,
      home: p.home,
      avatar: path,
    ));
  }

  void saveProfile(Profile p) {
    profile = p;
    profileUpdatedAt = DateTime.now().millisecondsSinceEpoch;
    _prefs.setString('profile', jsonEncode(p.toJson()));
    _prefs.setInt('profileUpdatedAt', profileUpdatedAt);
    notifyListeners();
    onLocalChange?.call();
  }

  /// Применяет профиль, полученный с сервера (без новой синхронизации).
  void applyProfileFromSync(Profile p, int updatedAt) {
    profile = p;
    profileUpdatedAt = updatedAt;
    _prefs.setString('profile', jsonEncode(p.toJson()));
    _prefs.setInt('profileUpdatedAt', updatedAt);
    notifyListeners();
  }

  /// «Продолжить без аккаунта»: приложение работает только на этом телефоне.
  void setGuest(bool v) {
    guest = v;
    _prefs.setBool('guest', v);
    notifyListeners();
  }

  void setReminderMinutes(int v) {
    reminderMinutes = v;
    _prefs.setInt('reminderMinutes', v);
    notifyListeners();
  }

  void setNotifications(bool v) {
    notifications = v;
    _prefs.setBool('notifications', v);
    notifyListeners();
  }

  void _saveEntries({bool local = true}) {
    _prefs.setString('entries', jsonEncode(_entries.map((e) => e.toJson()).toList()));
    notifyListeners();
    if (local) onLocalChange?.call();
  }

  void _deleteFile(String path) {
    try {
      final f = File(path);
      if (f.existsSync()) f.deleteSync();
    } catch (_) {}
  }
}
