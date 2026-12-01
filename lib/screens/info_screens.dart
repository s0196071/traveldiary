import 'package:flutter/material.dart';

import '../services/notification_service.dart';
import '../store.dart';
import '../theme.dart';
import '../widgets/common.dart';

/// «Уведомления»: включение напоминаний о планах и выбор времени.
class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  String _fmt(int minutes) =>
      '${(minutes ~/ 60).toString().padLeft(2, '0')}:${(minutes % 60).toString().padLeft(2, '0')}';

  Widget _pill(BuildContext c, Widget child, {VoidCallback? onTap}) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          height: u(c, 92),
          margin: EdgeInsets.only(bottom: u(c, 15)),
          padding: EdgeInsets.only(left: u(c, 40), right: u(c, 24)),
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.all(Radius.circular(999)),
          ),
          child: child,
        ),
      );

  Future<void> _pickTime(BuildContext context) async {
    final store = AppStore.instance;
    final t = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: store.reminderMinutes ~/ 60, minute: store.reminderMinutes % 60),
      helpText: 'Время напоминания',
      builder: (ctx, child) => MediaQuery(
        data: MediaQuery.of(ctx).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
    if (t != null) store.setReminderMinutes(t.hour * 60 + t.minute);
  }

  @override
  Widget build(BuildContext context) {
    final store = AppStore.instance;
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            const PageHeader(title: 'Уведомления', back: true),
            Expanded(
              child: ListenableBuilder(
                listenable: store,
                builder: (context, _) => ListView(
                  padding: EdgeInsets.symmetric(horizontal: u(context, 48)),
                  children: [
                    _pill(
                      context,
                      Row(
                        children: [
                          Expanded(
                            child: Text('Напоминания о поездках', style: ts(context, 24)),
                          ),
                          Switch(
                            value: store.notifications,
                            activeColor: Colors.white,
                            activeTrackColor: AppColors.green,
                            onChanged: (v) {
                              store.setNotifications(v);
                              if (v) NotificationService.instance.requestPermission();
                            },
                          ),
                        ],
                      ),
                    ),
                    Opacity(
                      opacity: store.notifications ? 1 : 0.5,
                      child: _pill(
                        context,
                        Row(
                          children: [
                            Expanded(child: Text('Время напоминания', style: ts(context, 24))),
                            Text(_fmt(store.reminderMinutes),
                                style: ts(context, 26, color: AppColors.green)),
                            SizedBox(width: u(context, 16)),
                          ],
                        ),
                        onTap: store.notifications ? () => _pickTime(context) : null,
                      ),
                    ),
                    _pill(
                      context,
                      Row(
                        children: [
                          Expanded(child: Text('Пробное уведомление', style: ts(context, 24))),
                          Icon(Icons.notifications_active_outlined,
                              color: AppColors.green, size: u(context, 40)),
                          SizedBox(width: u(context, 16)),
                        ],
                      ),
                      onTap: () async {
                        final err = await NotificationService.instance.showTest();
                        if (context.mounted && err != null) {
                          showSnack(context, 'Не получилось: $err');
                        }
                      },
                    ),
                    Padding(
                      padding: EdgeInsets.symmetric(horizontal: u(context, 20)),
                      child: Text(
                        'Напоминание придёт за день до начала плана поездки в выбранное время.',
                        style: ts(context, 19, color: AppColors.gray, weight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// «Язык» — сейчас доступен русский.
class LanguageScreen extends StatelessWidget {
  const LanguageScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            const PageHeader(title: 'Язык', back: true),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: u(context, 48)),
              child: Container(
                height: u(context, 92),
                padding: EdgeInsets.symmetric(horizontal: u(context, 40)),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.all(Radius.circular(999)),
                ),
                child: Row(
                  children: [
                    Expanded(child: Text('Русский', style: ts(context, 24))),
                    Icon(Icons.check_rounded, color: AppColors.green, size: u(context, 44)),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
