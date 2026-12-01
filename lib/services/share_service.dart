import 'dart:io';

import 'package:share_plus/share_plus.dart';

import '../models.dart';

/// «Поделиться»: открывает системное окно выбора приложения (мессенджеры, почта…)
/// и отправляет текст записи вместе с фотографиями.
class ShareService {
  static String text(Entry e) {
    final b = StringBuffer(e.title);
    final place = e.place?.label;
    if (place != null) b.writeln('\n📍 $place');
    if (e.dateLabel != null) b.writeln('📅 ${e.dateLabel}');
    if (e.budget != null) b.writeln('💰 ${fmtMoney(e.budget!)}');
    if (e.people != null) b.writeln('👥 ${fmtPeople(e.people!)}');
    if (e.type != null) b.writeln('🧳 ${e.type}');
    if (e.lodging != null) b.writeln('🛏 ${e.lodging}');
    if (e.transport != null) b.writeln('🚗 ${e.transport}');
    if (e.description.trim().isNotEmpty) b.writeln('\n${e.description.trim()}');
    b.write('\nДневник путешественника');
    return b.toString().trim();
  }

  static Future<void> share(Entry e) async {
    final files = [
      for (final path in e.photos)
        if (File(path).existsSync()) XFile(path),
    ];
    await Share.shareXFiles(files, text: text(e), subject: e.title);
  }
}
