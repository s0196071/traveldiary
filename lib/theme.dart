import 'dart:math' as math;
import 'package:flutter/material.dart';

import 'palette.dart';

class AppColors {
  // Цвета стиля берутся из выбранной палитры (Настройки → Оформление).
  static Color get bg => ThemeStore.instance.current.bg;
  static Color get green => ThemeStore.instance.current.accent;
  static Color get greenLight => ThemeStore.instance.current.accentLight;
  static const text = Color(0xFF1F1F1F);
  static const gray = Color(0xFF8A8A8A);
}

class AppConfig {
  /// Общий множитель размера текста (1.0 = как в макете).
  static const double textBoost = 1.0;

  /// Требовать хотя бы одно фото при сохранении (в макете: «от 1 до 10»).
  static const bool requirePhoto = true;

  static const int maxPhotos = 10;
}

/// Макет сделан на ширине 723 px. Все размеры в коде заданы в пикселях макета
/// и пропорционально масштабируются под ширину экрана.
double u(BuildContext c, double px) {
  final w = math.min(MediaQuery.sizeOf(c).width, 520.0);
  return px * w / 723.0;
}

double fs(BuildContext c, double px) => u(c, px) * AppConfig.textBoost;

TextStyle ts(
  BuildContext c,
  double px, {
  Color color = AppColors.text,
  FontWeight weight = FontWeight.w700,
  double? height,
}) =>
    TextStyle(fontSize: fs(c, px), fontWeight: weight, color: color, height: height);

/// Отступ нижней плавающей навигации от низа экрана.
double navBottom(BuildContext c) =>
    math.max(u(c, 30), MediaQuery.viewPaddingOf(c).bottom);

/// Высота навигации + отступ (сколько места занимает снизу).
double navTotal(BuildContext c) => navBottom(c) + u(c, 128);

ThemeData buildTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: AppColors.green,
    primary: AppColors.green,
    surface: Colors.white,
  );
  return ThemeData(
    useMaterial3: true,
    fontFamily: 'Inter',
    colorScheme: scheme,
    scaffoldBackgroundColor: AppColors.bg,
    textSelectionTheme: TextSelectionThemeData(
      cursorColor: AppColors.green,
      selectionHandleColor: AppColors.green,
    ),
    datePickerTheme: DatePickerThemeData(
      backgroundColor: Colors.white,
      headerBackgroundColor: AppColors.green,
      headerForegroundColor: Colors.white,
      rangeSelectionBackgroundColor: AppColors.greenLight,
    ),
    snackBarTheme: const SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: AppColors.text,
    ),
  );
}
