import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

import '../l10n.dart';
import '../models.dart';
import '../store.dart';

/// Напоминания о планах поездок: уведомление за день до начала плана
/// в выбранное пользователем время (Настройки → Уведомления).
/// Работает без интернета, всё планируется на самом телефоне.
class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();
  Timer? _debounce;
  bool _ready = false;
  String? _initError;

  static final _details = NotificationDetails(
    android: AndroidNotificationDetails(
      'trip_reminders',
      tr('Напоминания о поездках'),
      channelDescription: tr('Напоминание за день до начала плана поездки'),
      importance: Importance.high,
      priority: Priority.high,
      icon: 'ic_stat_notify',
    ),
  );

  Future<void> init() async {
    try {
      await _plugin.initialize(
        const InitializationSettings(android: AndroidInitializationSettings('ic_stat_notify')),
      );
      _ready = true;
    } catch (e) {
      _initError = '$e';
      debugPrint('Notifications init error: $e');
    }
  }

  /// Запрашивает разрешение на уведомления (Android 13+). true — разрешено.
  Future<bool> requestPermission() async {
    try {
      final android = _plugin
          .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
      return await android?.requestNotificationsPermission() ?? true;
    } catch (e) {
      debugPrint('Notifications permission error: $e');
      return false;
    }
  }

  /// Пробное уведомление (кнопка в настройках).
  /// Возвращает null при успехе, иначе — понятный текст причины.
  Future<String?> showTest() async {
    if (!_ready) {
      return trf('уведомления не запустились: {error}',
          {'error': _initError ?? tr('нет данных')});
    }
    try {
      final android = _plugin
          .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
      final granted = await android?.requestNotificationsPermission();
      final enabled = await android?.areNotificationsEnabled();
      if (granted == false && enabled != true) {
        return tr('Android не разрешил уведомления для приложения');
      }
      await _plugin.show(1, tr('Дневник путешественника'),
          tr('Так будут выглядеть напоминания о поездках'), _details);
      return null;
    } catch (e) {
      return trf('ошибка: {error}', {'error': e});
    }
  }

  /// Пересчитать напоминания (с небольшой задержкой, чтобы не делать это слишком часто).
  void schedule() {
    _debounce?.cancel();
    _debounce = Timer(const Duration(seconds: 1), _reschedule);
  }

  Future<void> _reschedule() async {
    if (!_ready) return;
    try {
      await _plugin.cancelAll();
      final store = AppStore.instance;
      if (!store.notifications) return;

      final hour = store.reminderMinutes ~/ 60;
      final minute = store.reminderMinutes % 60;
      final now = DateTime.now();
      var asked = false;

      for (final e in store.byKind(EntryKind.plan)) {
        if (e.archived || e.start == null) continue;
        final s = e.start!;
        // За день до начала плана, в выбранное время.
        final fire = DateTime(s.year, s.month, s.day - 1, hour, minute);
        if (!fire.isAfter(now)) continue;

        if (!asked) {
          asked = true;
          if (!await requestPermission()) return;
        }
        await _plugin.zonedSchedule(
          e.id.hashCode & 0x7fffffff,
          tr('Скоро поездка!'),
          _body(e),
          // Абсолютный момент времени; часовой пояс телефона учтён в DateTime.
          tz.TZDateTime.from(fire, tz.UTC),
          _details,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        );
      }
    } catch (err) {
      debugPrint('Notifications schedule error: $err');
    }
  }

  String _body(Entry e) {
    final place = e.place?.label;
    final start = trf('«{title}» начинается завтра', {'title': e.title});
    return place == null ? start : '$start · $place';
  }
}
