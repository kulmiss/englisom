import 'package:material_ui/material_ui.dart';

/// All EngliSom colors (from UI-UX-STANDARDS.md, section 1).
/// Use only these colors in the app.
@immutable
class AppColors extends ThemeExtension<AppColors> {
  const AppColors({
    required this.bg,
    required this.surface,
    required this.border,
    required this.track,
    required this.ink,
    required this.muted,
    required this.primary,
    required this.primaryDeep,
    required this.onPrimary,
    required this.primarySoft,
    required this.gold,
    required this.goldDeep,
    required this.onGold,
    required this.goldText,
    required this.success,
    required this.successDeep,
    required this.successSoft,
    required this.red,
    required this.redDeep,
    required this.redSoft,
    required this.navy,
    required this.shadow,
  });

  final Color bg;
  final Color surface;
  final Color border;
  final Color track;
  final Color ink;
  final Color muted;
  final Color primary;
  final Color primaryDeep;
  final Color onPrimary;
  final Color primarySoft;
  final Color gold;
  final Color goldDeep;
  final Color onGold;
  final Color goldText;
  final Color success;
  final Color successDeep;
  final Color successSoft;
  final Color red;
  final Color redDeep;
  final Color redSoft;
  final Color navy;
  final BoxShadow shadow;

  static const light = AppColors(
    bg: Color(0xFFF6F5FB),
    surface: Color(0xFFFFFFFF),
    border: Color(0xFFE6E4F0),
    track: Color(0xFFECEBF4),
    ink: Color(0xFF14142B),
    muted: Color(0xFF62627C),
    primary: Color(0xFF5B4CF0),
    primaryDeep: Color(0xFF4335C9),
    onPrimary: Color(0xFFFFFFFF),
    primarySoft: Color(0xFFEEEBFF),
    gold: Color(0xFFF2B544),
    goldDeep: Color(0xFFC98A1A),
    onGold: Color(0xFF2B1A00),
    goldText: Color(0xFF8A5300),
    success: Color(0xFF0E8A5C),
    successDeep: Color(0xFF0A6845),
    successSoft: Color(0xFFE1F5EC),
    red: Color(0xFFD93A4A),
    redDeep: Color(0xFFAE2633),
    redSoft: Color(0xFFFDE7EA),
    navy: Color(0xFF17153A),
    shadow: BoxShadow(
      color: Color(0x1A14142B),
      offset: Offset(0, 10),
      blurRadius: 24,
    ),
  );

  static const dark = AppColors(
    bg: Color(0xFF0D0D1A),
    surface: Color(0xFF18182B),
    border: Color(0xFF2C2C48),
    track: Color(0xFF2C2C48),
    ink: Color(0xFFF3F2FF),
    muted: Color(0xFFA5A4C0),
    primary: Color(0xFF8B7EFF),
    primaryDeep: Color(0xFF5A4ED0),
    onPrimary: Color(0xFF0D0B26),
    primarySoft: Color(0xFF25214D),
    gold: Color(0xFFF2B544),
    goldDeep: Color(0xFFC98A1A),
    onGold: Color(0xFF2B1A00),
    goldText: Color(0xFFF5C46A),
    success: Color(0xFF34D399),
    successDeep: Color(0xFF1F9C6E),
    successSoft: Color(0xFF123828),
    red: Color(0xFFFF6B7A),
    redDeep: Color(0xFFC94452),
    redSoft: Color(0xFF3A1E2A),
    navy: Color(0xFF17153A),
    shadow: BoxShadow(
      color: Color(0x80000000),
      offset: Offset(0, 12),
      blurRadius: 32,
    ),
  );

  @override
  AppColors copyWith() => this;

  @override
  AppColors lerp(ThemeExtension<AppColors>? other, double t) =>
      (other is AppColors && t >= 0.5) ? other : this;
}

extension AppColorsX on BuildContext {
  AppColors get colors => Theme.of(this).extension<AppColors>()!;
}
