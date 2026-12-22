import 'package:flutter/material.dart';

import '../l10n.dart';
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
      helpText: tr('Время напоминания'),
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
            PageHeader(title: tr('Уведомления'), back: true),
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
                            child: Text(tr('Напоминания о поездках'), style: ts(context, 24)),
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
                            Expanded(child: Text(tr('Время напоминания'), style: ts(context, 24))),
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
                          Expanded(child: Text(tr('Пробное уведомление'), style: ts(context, 24))),
                          Icon(Icons.notifications_active_outlined,
                              color: AppColors.green, size: u(context, 40)),
                          SizedBox(width: u(context, 16)),
                        ],
                      ),
                      onTap: () async {
                        final err = await NotificationService.instance.showTest();
                        if (context.mounted && err != null) {
                          showSnack(context, trf('Не получилось: {error}', {'error': err}));
                        }
                      },
                    ),
                    Padding(
                      padding: EdgeInsets.symmetric(horizontal: u(context, 20)),
                      child: Text(
                        tr('Напоминание придёт за день до начала плана поездки в выбранное время.'),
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

/// «Язык» — русский и английский.
class LanguageScreen extends StatelessWidget {
  const LanguageScreen({super.key});

  Widget _languageRow(BuildContext c, String label, String code, bool selected) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => LocaleStore.instance.setLanguage(code),
      child: Container(
        height: u(c, 92),
        padding: EdgeInsets.symmetric(horizontal: u(c, 40)),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.all(Radius.circular(999)),
        ),
        child: Row(
          children: [
            Expanded(child: Text(label, style: ts(c, 24))),
            if (selected)
              Icon(Icons.check_rounded, color: AppColors.green, size: u(c, 44)),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            PageHeader(title: tr('Язык'), back: true),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: u(context, 48)),
              child: ListenableBuilder(
                listenable: LocaleStore.instance,
                builder: (context, _) => Column(
                  children: [
                    _languageRow(context, 'Русский', 'ru',
                        LocaleStore.instance.locale.languageCode == 'ru'),
                    SizedBox(height: u(context, 15)),
                    _languageRow(context, 'English', 'en',
                        LocaleStore.instance.locale.languageCode == 'en'),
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
