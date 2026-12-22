import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'firebase_options.dart';
import 'l10n.dart';
import 'screens/auth_screen.dart';
import 'services/auth_service.dart';
import 'palette.dart';
import 'services/notification_service.dart';
import 'services/sync_service.dart';
import 'store.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  var firebaseOk = false;
  try {
    await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
    firebaseOk = true;
  } catch (e) {
    debugPrint('Firebase init error: $e');
  }
  await ThemeStore.instance.load();
  await LocaleStore.instance.load();
  await AppStore.instance.load();
  if (firebaseOk) {
    SyncService.instance.init();
    // Синхронизация при входе и при каждом запуске, если пользователь уже вошёл.
    AuthService.changes.listen((u) {
      if (u != null) SyncService.instance.sync(initial: true);
    });
  }
  // Напоминания о планах: пересчитываем при любом изменении записей и настроек.
  await NotificationService.instance.init();
  AppStore.instance.addListener(NotificationService.instance.schedule);
  NotificationService.instance.schedule();
  runApp(const TravelDiaryApp());
}

class TravelDiaryApp extends StatelessWidget {
  const TravelDiaryApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: ThemeStore.instance,
      builder: (context, _) => ListenableBuilder(
        listenable: LocaleStore.instance,
        builder: (context, _) => MaterialApp(
          title: tr('Дневник путешественника'),
          debugShowCheckedModeBanner: false,
          theme: buildTheme(),
          locale: LocaleStore.instance.locale,
          supportedLocales: const [Locale('ru'), Locale('en')],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: const AuthGate(),
        ),
      ),
    );
  }
}
