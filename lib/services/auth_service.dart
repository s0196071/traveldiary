import 'package:firebase_auth/firebase_auth.dart';

import '../l10n.dart';

/// Вход и регистрация через Firebase Authentication (e-mail + пароль).
/// Методы возвращают null при успехе или текст ошибки на языке интерфейса.
class AuthService {
  static FirebaseAuth get _auth => FirebaseAuth.instance;

  static User? get user => _auth.currentUser;
  static Stream<User?> get changes => _auth.authStateChanges();

  static Future<String?> signIn(String email, String password) =>
      _run(() => _auth.signInWithEmailAndPassword(email: email, password: password));

  static Future<String?> register(String email, String password) =>
      _run(() => _auth.createUserWithEmailAndPassword(email: email, password: password));

  static Future<String?> resetPassword(String email) =>
      _run(() => _auth.sendPasswordResetEmail(email: email));

  static Future<void> signOut() => _auth.signOut();

  static Future<String?> _run(Future<void> Function() action) async {
    try {
      await action();
      return null;
    } on FirebaseAuthException catch (e) {
      return _message(e.code);
    } catch (_) {
      return tr('Не удалось подключиться. Проверьте интернет и попробуйте ещё раз.');
    }
  }

  static String _message(String code) {
    switch (code) {
      case 'invalid-email':
        return tr('Проверьте адрес электронной почты');
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return tr('Неверная почта или пароль');
      case 'email-already-in-use':
        return tr('Эта почта уже зарегистрирована. Попробуйте войти');
      case 'weak-password':
        return tr('Слишком простой пароль. Нужно не меньше 6 символов');
      case 'user-disabled':
        return tr('Этот аккаунт отключён');
      case 'too-many-requests':
        return tr('Слишком много попыток. Подождите немного и повторите');
      case 'network-request-failed':
        return tr('Нет соединения с интернетом');
      case 'operation-not-allowed':
        return tr('Вход по почте и паролю не включён в Firebase');
      default:
        return trf('Что-то пошло не так ({code})', {'code': code});
    }
  }
}
