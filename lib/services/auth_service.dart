import 'package:firebase_auth/firebase_auth.dart';

/// Вход и регистрация через Firebase Authentication (e-mail + пароль).
/// Методы возвращают null при успехе или текст ошибки на русском.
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
      return 'Не удалось подключиться. Проверьте интернет и попробуйте ещё раз.';
    }
  }

  static String _message(String code) {
    switch (code) {
      case 'invalid-email':
        return 'Проверьте адрес электронной почты';
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return 'Неверная почта или пароль';
      case 'email-already-in-use':
        return 'Эта почта уже зарегистрирована. Попробуйте войти';
      case 'weak-password':
        return 'Слишком простой пароль. Нужно не меньше 6 символов';
      case 'user-disabled':
        return 'Этот аккаунт отключён';
      case 'too-many-requests':
        return 'Слишком много попыток. Подождите немного и повторите';
      case 'network-request-failed':
        return 'Нет соединения с интернетом';
      case 'operation-not-allowed':
        return 'Вход по почте и паролю не включён в Firebase';
      default:
        return 'Что-то пошло не так ($code)';
    }
  }
}
