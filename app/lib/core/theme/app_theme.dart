import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';
import 'app_text.dart';

/// Builds the light and dark themes from [AppColors].
class AppTheme {
  AppTheme._();

  static ThemeData light() => _build(AppColors.light, Brightness.light);
  static ThemeData dark() => _build(AppColors.dark, Brightness.dark);

  static ThemeData _build(AppColors c, Brightness b) {
    final scheme = ColorScheme(
      brightness: b,
      primary: c.primary,
      onPrimary: c.onPrimary,
      secondary: c.gold,
      onSecondary: c.onGold,
      error: c.red,
      onError: c.onPrimary,
      surface: c.surface,
      onSurface: c.ink,
    );
    return ThemeData(
      useMaterial3: true,
      brightness: b,
      colorScheme: scheme,
      scaffoldBackgroundColor: c.bg,
      fontFamily: AppText.family,
      splashFactory: NoSplash.splashFactory,
      extensions: [c],
      textTheme: TextTheme(
        displaySmall: AppText.display.copyWith(color: c.ink),
        titleLarge: AppText.title.copyWith(color: c.ink),
        titleMedium: AppText.heading.copyWith(color: c.ink),
        bodyMedium: AppText.body.copyWith(color: c.ink),
        labelLarge: AppText.label.copyWith(color: c.ink),
        labelSmall: AppText.caption.copyWith(color: c.muted),
      ),
      dividerColor: c.border,
      appBarTheme: AppBarTheme(
        backgroundColor: c.bg,
        foregroundColor: c.ink,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        titleTextStyle: AppText.heading.copyWith(color: c.ink),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(color: c.primary),
    );
  }
}
