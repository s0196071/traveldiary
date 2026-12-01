import 'dart:math' as math;

import 'theme_screen.dart';
import 'package:flutter/material.dart';

import '../models.dart';
import '../services/auth_service.dart';
import '../services/photo_service.dart';
import '../services/sync_service.dart';
import '../store.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'info_screens.dart';
import 'map_picker_screen.dart';
import 'saved_screen.dart';

/// Вкладка «Настройки».
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  Widget _view(BuildContext c, String value) => Text(
        value.isEmpty ? 'Не указано' : value,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: ts(c, 23, color: value.isEmpty ? AppColors.gray : AppColors.text),
      );

  Widget _menuRow(BuildContext c, IconData icon, String label, VoidCallback onTap) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        height: u(c, 92),
        margin: EdgeInsets.only(bottom: u(c, 15)),
        padding: EdgeInsets.only(left: u(c, 20), right: u(c, 40)),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.all(Radius.circular(999)),
        ),
        child: Row(
          children: [
            IconCircle(icon, size: 68, iconSize: 38),
            SizedBox(width: u(c, 22)),
            Expanded(child: Text(label, style: ts(c, 25))),
            Icon(Icons.arrow_forward_ios_rounded, color: AppColors.green, size: u(c, 30)),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = AppStore.instance;
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            const PageHeader(title: 'Настройки'),
            Expanded(
              child: ListenableBuilder(
                listenable: store,
                builder: (context, _) {
                  final p = store.profile;
                  return ListView(
                    padding: EdgeInsets.fromLTRB(
                        u(context, 50), 0, u(context, 48), navTotal(context) + u(context, 20)),
                    children: [
                      Container(
                        margin: EdgeInsets.only(bottom: u(context, 15)),
                        padding: EdgeInsets.fromLTRB(
                            u(context, 30), u(context, 20), u(context, 30), u(context, 10)),
                        decoration: cardDeco(context, 56),
                        child: Column(
                          children: [
                            Stack(
                              children: [
                                Center(child: AvatarCircle(path: p.avatar)),
                                Positioned(
                                  right: 0,
                                  top: 0,
                                  child: GestureDetector(
                                    onTap: () => Navigator.of(context, rootNavigator: true).push(
                                      MaterialPageRoute(builder: (_) => const EditProfileScreen()),
                                    ),
                                    child: Container(
                                      width: u(context, 68),
                                      height: u(context, 68),
                                      decoration: BoxDecoration(
                                        color: AppColors.greenLight,
                                        shape: BoxShape.circle,
                                      ),
                                      child: Icon(Icons.edit_note_rounded,
                                          color: AppColors.green, size: u(context, 40)),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            SizedBox(height: u(context, 12)),
                            LabeledPill(label: 'Имя', child: _view(context, p.name)),
                            LabeledPill(label: 'Фамилия', child: _view(context, p.surname)),
                            LabeledPill(label: 'Пол', child: _view(context, p.gender)),
                            LabeledPill(label: 'E-mail', child: _view(context, p.email)),
                            LabeledPill(label: 'Дом', child: _view(context, p.home)),
                          ],
                        ),
                      ),
                      _menuRow(context, Icons.palette_outlined, 'Оформление', () {
                        Navigator.of(context)
                            .push(MaterialPageRoute(builder: (_) => const ThemeScreen()));
                      }),
                      _menuRow(context, Icons.cloud_outlined, 'Архив', () {
                        Navigator.of(context).push(MaterialPageRoute(
                            builder: (_) => const SavedScreen(mode: SavedMode.archive)));
                      }),
                      _menuRow(context, Icons.favorite_border_rounded, 'Избранное', () {
                        Navigator.of(context).push(MaterialPageRoute(
                            builder: (_) => const SavedScreen(mode: SavedMode.favorites)));
                      }),
                      _menuRow(context, Icons.notifications_none_rounded, 'Уведомления', () {
                        Navigator.of(context).push(
                            MaterialPageRoute(builder: (_) => const NotificationsScreen()));
                      }),
                      _menuRow(context, Icons.language_rounded, 'Язык', () {
                        Navigator.of(context)
                            .push(MaterialPageRoute(builder: (_) => const LanguageScreen()));
                      }),
                      if (AuthService.user != null)
                        _menuRow(context, Icons.sync_rounded, 'Синхронизировать', () async {
                          showSnack(context, 'Синхронизация…');
                          final ok = await SyncService.instance.sync();
                          if (!context.mounted) return;
                          showSnack(
                            context,
                            ok
                                ? 'Все записи сохранены на сервере'
                                : 'Ошибка: ${SyncService.instance.lastError ?? 'нет связи'}',
                          );
                        }),
                      if (AuthService.user != null)
                        _menuRow(context, Icons.logout_rounded, 'Выйти из аккаунта', () async {
                          final ok = await showDialog<bool>(
                            context: context,
                            builder: (ctx) => AlertDialog(
                              backgroundColor: Colors.white,
                              surfaceTintColor: Colors.transparent,
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(u(ctx, 40))),
                              title: Text('Выйти из аккаунта?', style: ts(ctx, 28)),
                              content: Text(AuthService.user?.email ?? '',
                                  style: ts(ctx, 22, weight: FontWeight.w500)),
                              actions: [
                                TextButton(
                                  onPressed: () => Navigator.pop(ctx, false),
                                  child: Text('Отмена', style: ts(ctx, 22, color: AppColors.gray)),
                                ),
                                TextButton(
                                  onPressed: () => Navigator.pop(ctx, true),
                                  child: Text('Выйти', style: ts(ctx, 22, color: Colors.red)),
                                ),
                              ],
                            ),
                          );
                          if (ok == true) {
                            if (!context.mounted) return;
                            showSnack(context, 'Сохраняем записи на сервер…');
                            final saved = await SyncService.instance.sync();
                            if (!context.mounted) return;
                            if (!saved) {
                              showSnack(
                                context,
                                'Не удалось сохранить записи на сервер: '
                                '${SyncService.instance.lastError ?? 'нет связи'}. '
                                'Попробуйте позже.',
                              );
                              return;
                            }
                            // Записи уже на сервере: очищаем телефон, чтобы данные
                            // не попали в другой аккаунт, и выходим.
                            await store.clearAll();
                            store.setGuest(false);
                            await AuthService.signOut();
                          }
                        })
                      else
                        _menuRow(context, Icons.login_rounded, 'Войти в аккаунт', () {
                          store.setGuest(false);
                        }),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Экран редактирования профиля («Настройки» + «Сохранить»).
class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  late final TextEditingController _name;
  late final TextEditingController _surname;
  late final TextEditingController _email;
  late String _gender;
  late String _home;
  String? _avatar;

  @override
  void initState() {
    super.initState();
    final p = AppStore.instance.profile;
    _name = TextEditingController(text: p.name);
    _surname = TextEditingController(text: p.surname);
    _email = TextEditingController(text: p.email);
    _gender = p.gender;
    _home = p.home;
    _avatar = p.avatar;
  }

  @override
  void dispose() {
    _name.dispose();
    _surname.dispose();
    _email.dispose();
    super.dispose();
  }

  Future<void> _pickAvatar() async {
    try {
      final path = await PhotoService.pickOne();
      if (path != null && mounted) setState(() => _avatar = path);
    } catch (_) {
      if (mounted) showSnack(context, 'Не удалось получить доступ к галерее');
    }
  }

  Future<void> _pickGender() async {
    final r = await pickOption(context,
        title: 'Пол', options: kGenders, current: _gender.isEmpty ? null : _gender);
    if (r != null && mounted) setState(() => _gender = r.value ?? '');
  }

  Future<void> _pickHome() async {
    final res = await Navigator.of(context)
        .push<Place>(MaterialPageRoute(builder: (_) => const MapPickerScreen()));
    if (res != null && mounted) setState(() => _home = res.label);
  }

  void _save() {
    final email = _email.text.trim();
    if (email.isNotEmpty && !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
      showSnack(context, 'Проверьте адрес электронной почты');
      return;
    }
    AppStore.instance.saveProfile(Profile(
      name: _name.text.trim(),
      surname: _surname.text.trim(),
      gender: _gender,
      email: email,
      home: _home,
      avatar: _avatar,
    ));
    Navigator.of(context).pop();
  }

  Widget _input(TextEditingController ctrl, {TextInputType? type, String? hint}) => TextField(
        controller: ctrl,
        keyboardType: type,
        style: ts(context, 23, color: const Color(0xFF6F6F6F)),
        decoration: InputDecoration(
          isDense: true,
          border: InputBorder.none,
          hintText: hint,
          hintStyle: ts(context, 23, color: AppColors.gray),
        ),
      );

  Widget _text(String value, String hint) => Text(
        value.isEmpty ? hint : value,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: ts(context, 23, color: value.isEmpty ? AppColors.gray : const Color(0xFF6F6F6F)),
      );

  @override
  Widget build(BuildContext context) {
    final c = context;
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            const PageHeader(title: 'Настройки', back: true),
            Expanded(
              child: ListView(
                padding: EdgeInsets.fromLTRB(u(c, 50), 0, u(c, 48), u(c, 20)),
                children: [
                  Container(
                    padding: EdgeInsets.fromLTRB(u(c, 30), u(c, 20), u(c, 30), u(c, 10)),
                    decoration: cardDeco(c, 56),
                    child: Column(
                      children: [
                        GestureDetector(
                          onTap: _pickAvatar,
                          child: SizedBox(
                            width: u(c, 150),
                            height: u(c, 134),
                            child: Stack(
                              clipBehavior: Clip.none,
                              children: [
                                Positioned(
                                  left: u(c, 10),
                                  top: 0,
                                  child: AvatarCircle(path: _avatar),
                                ),
                                Positioned(
                                  right: 0,
                                  bottom: -u(c, 4),
                                  child: Icon(Icons.photo_camera_outlined,
                                      color: AppColors.green, size: u(c, 46)),
                                ),
                              ],
                            ),
                          ),
                        ),
                        SizedBox(height: u(c, 12)),
                        LabeledPill(label: 'Имя', child: _input(_name)),
                        LabeledPill(label: 'Фамилия', child: _input(_surname)),
                        LabeledPill(
                          label: 'Пол',
                          onTap: _pickGender,
                          child: _text(_gender, 'Выберите'),
                        ),
                        LabeledPill(
                          label: 'E-mail',
                          child: _input(_email, type: TextInputType.emailAddress),
                        ),
                        LabeledPill(
                          label: 'Дом',
                          onTap: _pickHome,
                          child: _text(_home, 'Выберите на карте'),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(
                u(c, 50),
                u(c, 10),
                u(c, 50),
                math.max(u(c, 30), MediaQuery.viewPaddingOf(c).bottom),
              ),
              child: BigButton(text: 'Сохранить', onTap: _save),
            ),
          ],
        ),
      ),
    );
  }
}
