import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../l10n.dart';
import '../services/auth_service.dart';
import '../store.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'shell.dart';

/// Решает, что показывать: вход или само приложение.
class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  // Подписка создаётся один раз. Иначе при каждой перерисовке (сохранили запись,
  // сменили стиль) приложение мигало загрузкой и возвращалось на первую вкладку.
  late final Stream<User?> _auth = AuthService.changes;

  @override
  Widget build(BuildContext context) {
    final store = AppStore.instance;
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) => StreamBuilder<User?>(
        stream: _auth,
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return Scaffold(
              body: Center(child: CircularProgressIndicator(color: AppColors.green)),
            );
          }
          if (snap.data != null || store.guest) return const HomeShell();
          return const AuthScreen();
        },
      ),
    );
  }
}

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _email = TextEditingController();
  final _pass = TextEditingController();
  final _pass2 = TextEditingController();
  bool _register = false;
  bool _busy = false;
  bool _show = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _pass.dispose();
    _pass2.dispose();
    super.dispose();
  }

  bool _validEmail(String v) => RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(v);

  Future<void> _submit() async {
    final email = _email.text.trim();
    final pass = _pass.text;
    String? err;
    if (!_validEmail(email)) {
      err = 'Проверьте адрес электронной почты';
    } else if (pass.length < 6) {
      err = 'Пароль должен быть не короче 6 символов';
    } else if (_register && pass != _pass2.text) {
      err = 'Пароли не совпадают';
    }
    if (err != null) {
      setState(() => _error = err);
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _error = null;
    });
    final res = _register
        ? await AuthService.register(email, pass)
        : await AuthService.signIn(email, pass);
    // При успехе AuthGate сам заменит этот экран на приложение.
    if (!mounted) return;
    setState(() {
      _busy = false;
      _error = res;
    });
  }

  Future<void> _forgot() async {
    final email = _email.text.trim();
    if (!_validEmail(email)) {
      setState(() => _error = 'Введите свою почту выше, и мы пришлём письмо для сброса пароля');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final res = await AuthService.resetPassword(email);
    if (!mounted) return;
    setState(() {
      _busy = false;
      _error = res;
    });
    if (res == null) {
      showSnack(context, trf('Письмо для сброса пароля отправлено на {email}', {'email': email}));
    }
  }

  Widget _field({
    required IconData icon,
    required String hint,
    required TextEditingController ctrl,
    bool obscure = false,
    TextInputType? type,
    Widget? suffix,
  }) {
    final c = context;
    return Container(
      height: u(c, 92),
      margin: EdgeInsets.only(bottom: u(c, 14)),
      padding: EdgeInsets.only(left: u(c, 14), right: u(c, 24)),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.all(Radius.circular(999)),
      ),
      child: Row(
        children: [
          IconCircle(icon, size: 64, iconSize: 34),
          SizedBox(width: u(c, 18)),
          Expanded(
            child: TextField(
              controller: ctrl,
              obscureText: obscure,
              keyboardType: type,
              autocorrect: false,
              enableSuggestions: false,
              style: ts(c, 22),
              onChanged: (_) {
                if (_error != null) setState(() => _error = null);
              },
              decoration: InputDecoration(
                isDense: true,
                border: InputBorder.none,
                hintText: tr(hint),
                hintStyle: ts(c, 22, color: AppColors.gray),
              ),
            ),
          ),
          if (suffix != null) suffix,
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context;
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: EdgeInsets.only(bottom: u(c, 40)),
          children: [
            PageHeader(title: _register ? 'Регистрация' : 'Вход'),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: u(c, 50)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: EdgeInsets.only(left: u(c, 10), bottom: u(c, 28)),
                    child: Text(
                      tr('Войдите, чтобы ваши записи сохранялись на сервере и были доступны на всех устройствах.'),
                      style: ts(c, 21, color: AppColors.gray, weight: FontWeight.w600, height: 1.3),
                    ),
                  ),
                  _field(
                    icon: Icons.mail_outline_rounded,
                    hint: 'E-mail',
                    ctrl: _email,
                    type: TextInputType.emailAddress,
                  ),
                  _field(
                    icon: Icons.lock_outline_rounded,
                    hint: 'Пароль',
                    ctrl: _pass,
                    obscure: !_show,
                    suffix: GestureDetector(
                      onTap: () => setState(() => _show = !_show),
                      child: Icon(
                        _show ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                        color: AppColors.gray,
                        size: u(c, 38),
                      ),
                    ),
                  ),
                  if (_register)
                    _field(
                      icon: Icons.lock_outline_rounded,
                      hint: 'Повторите пароль',
                      ctrl: _pass2,
                      obscure: !_show,
                    ),
                  if (_error != null)
                    Padding(
                      padding: EdgeInsets.fromLTRB(u(c, 20), u(c, 4), u(c, 20), u(c, 10)),
                      child: Text(tr(_error!),
                          style: ts(c, 20, color: Colors.red.shade400, weight: FontWeight.w600)),
                    ),
                  SizedBox(height: u(c, 14)),
                  _busy
                      ? SizedBox(
                          height: u(c, 74),
                          child: Center(
                            child: CircularProgressIndicator(color: AppColors.green),
                          ),
                        )
                      : BigButton(
                          text: _register ? 'Создать аккаунт' : 'Войти',
                          onTap: _submit,
                        ),
                  SizedBox(height: u(c, 26)),
                  Center(
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: _busy
                          ? null
                          : () => setState(() {
                                _register = !_register;
                                _error = null;
                              }),
                      child: Padding(
                        padding: EdgeInsets.all(u(c, 10)),
                        child: Text(
                          _register ? 'Уже есть аккаунт? Войти' : 'Нет аккаунта? Зарегистрироваться',
                          style: ts(c, 22, color: AppColors.green),
                        ),
                      ),
                    ),
                  ),
                  if (!_register)
                    Center(
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: _busy ? null : _forgot,
                        child: Padding(
                          padding: EdgeInsets.all(u(c, 10)),
                          child: Text('Забыли пароль?',
                              style: ts(c, 21, color: AppColors.gray, weight: FontWeight.w600)),
                        ),
                      ),
                    ),
                  Center(
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: _busy ? null : () => AppStore.instance.setGuest(true),
                      child: Padding(
                        padding: EdgeInsets.all(u(c, 10)),
                        child: Text('Продолжить без аккаунта',
                            style: ts(c, 21, color: AppColors.gray, weight: FontWeight.w600)),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
