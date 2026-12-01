import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Цветовой стиль приложения: фон, основной (акцентный) цвет и его светлый оттенок.
class AppPalette {
  final String id;
  final String name;
  final Color bg;
  final Color accent;
  final Color accentLight;
  const AppPalette(this.id, this.name, this.bg, this.accent, this.accentLight);
}

const List<AppPalette> kPalettes = [
  AppPalette('classic', 'Весна', Color(0xFFE5DAE8), Color(0xFF81B05F), Color(0xFFE1EDD6)),
  AppPalette('lavender', 'Лаванда', Color(0xFFE9E5F1), Color(0xFF8C7BB5), Color(0xFFE2DCEE)),
  AppPalette('sea', 'Море', Color(0xFFDCEAF1), Color(0xFF4F9DB8), Color(0xFFD3E8F0)),
  AppPalette('peach', 'Персик', Color(0xFFF6E5DA), Color(0xFFE08A5F), Color(0xFFFBE2D2)),
  AppPalette('graphite', 'Графит', Color(0xFFE6E7EB), Color(0xFF6C7A89), Color(0xFFDCE0E5)),
];

/// Хранит выбранный стиль. После смены перестраивает всё приложение.
class ThemeStore extends ChangeNotifier {
  ThemeStore._();
  static final ThemeStore instance = ThemeStore._();

  AppPalette current = kPalettes.first;

  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final id = prefs.getString('palette');
      current = kPalettes.firstWhere((p) => p.id == id, orElse: () => kPalettes.first);
    } catch (_) {}
  }

  Future<void> select(AppPalette p) async {
    current = p;
    notifyListeners();
    // Заставляем перерисоваться и «константные» виджеты, чтобы новые цвета
    // сразу появились на всех открытых экранах.
    WidgetsBinding.instance.addPostFrameCallback((_) => _rebuildAll());
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('palette', p.id);
    } catch (_) {}
  }

  void _rebuildAll() {
    void visit(Element e) {
      e.markNeedsBuild();
      e.visitChildren(visit);
    }

    WidgetsBinding.instance.rootElement?.visitChildren(visit);
  }
}
