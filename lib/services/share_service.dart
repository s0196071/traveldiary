import 'dart:convert';
import 'dart:io';
import 'dart:math';


import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart' show Color;
import 'package:path/path.dart' as p;
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../config.dart';
import '../l10n.dart';
import '../models.dart';
import '../theme.dart';
import 'auth_service.dart';
import 'sync_service.dart';

/// Чем закончилась попытка поделиться.
enum ShareResult {
  /// Отправлена ссылка на запись.
  link,

  /// Пользователь не вошёл в аккаунт: ссылку создать нельзя, отправлен текст с фото.
  guest,

  /// Ссылку создать не удалось (нет интернета и т. п.): отправлен текст с фото.
  fallback,
}

/// «Поделиться»: создаёт ссылку на запись и открывает системное окно выбора
/// приложения (мессенджеры, почта…). Страницу по ссылке показывает облачная
/// функция Yandex Cloud — получателю приложение не нужно.
///
/// Снимок записи лежит в Firestore: shares/{код}. Фото берутся из хранилища
/// (приложение перед этим синхронизируется, чтобы все фото были в облаке).
class ShareService {
  static const _alphabet = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';

  static String link(String code) =>
      '${BackendConfig.photoFunctionUrl}?s=$code${LocaleStore.instance.isEnglish ? '&l=en' : ''}';

  static Future<ShareResult> share(Entry e) async {
    if (AuthService.user == null) {
      await _shareText(e);
      return ShareResult.guest;
    }
    try {
      final code = await _publish(e);
      final b = StringBuffer(e.title);
      final sub = [
        if (e.place != null) e.place!.label,
        if (e.dateLabel != null) e.dateLabel!,
      ].join(' · ');
      if (sub.isNotEmpty) b.write('\n$sub');
      b.write('\n${link(code)}');
      await Share.share(b.toString(), subject: e.title);
      return ShareResult.link;
    } catch (err) {
      debugPrint('Share link error: $err');
      await _shareText(e);
      return ShareResult.fallback;
    }
  }

  /// Создаёт (или обновляет) снимок записи на сервере и возвращает код ссылки.
  static Future<String> _publish(Entry e) async {
    final user = AuthService.user!;
    // Фото записи должны быть в облаке до того, как откроется ссылка.
    final ok = await SyncService.instance.sync();
    if (!ok) throw Exception(SyncService.instance.lastError ?? 'нет связи');

    final prefs = await SharedPreferences.getInstance();
    final codes = Map<String, String>.from(
        jsonDecode(prefs.getString('shareCodes') ?? '{}') as Map);
    final code = codes[e.id] ?? _newCode();

    final data = e.toJson()
      ..remove('photos')
      ..remove('favorite')
      ..remove('archived')
      ..remove('deleted')
      ..['photoNames'] = e.photos.map(p.basename).toList()
      ..['ownerUid'] = user.uid
      ..['entryId'] = e.id
      // Страница получателя в цветах стиля, который выбран в приложении.
      ..['bg'] = _hex(AppColors.bg)
      ..['accent'] = _hex(AppColors.green)
      ..['accentLight'] = _hex(AppColors.greenLight)
      ..['sharedAt'] = DateTime.now().millisecondsSinceEpoch;
    await FirebaseFirestore.instance
        .collection('shares')
        .doc(code)
        .set(data)
        .timeout(const Duration(seconds: 20));

    codes[e.id] = code;
    await prefs.setString('shareCodes', jsonEncode(codes));
    return code;
  }

  static String _hex(Color c) =>
      '#${(c.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}';

  static String _newCode() {
    final r = Random.secure();
    return List.generate(10, (_) => _alphabet[r.nextInt(_alphabet.length)]).join();
  }

  // ───────── запасной вариант: текст и фото ─────────

  static String text(Entry e) {
    final b = StringBuffer(e.title);
    final place = e.place?.label;
    if (place != null) b.writeln('\n📍 $place');
    if (e.dateLabel != null) b.writeln('📅 ${e.dateLabel}');
    if (e.budget != null) b.writeln('💰 ${fmtMoney(e.budget!)}');
    if (e.people != null) b.writeln('👥 ${fmtPeople(e.people!)}');
    if (e.type != null) b.writeln('🧳 ${tr(e.type!)}');
    if (e.lodging != null) b.writeln('🛏 ${tr(e.lodging!)}');
    if (e.transport != null) b.writeln('🚗 ${tr(e.transport!)}');
    if (e.description.trim().isNotEmpty) b.writeln('\n${e.description.trim()}');
    b.write('\n${tr('Дневник путешественника')}');
    return b.toString().trim();
  }

  static Future<void> _shareText(Entry e) async {
    final files = [
      for (final path in e.photos)
        if (File(path).existsSync()) XFile(path),
    ];
    await Share.shareXFiles(files, text: text(e), subject: e.title);
  }
}
