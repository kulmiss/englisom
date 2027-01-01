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
    bg: Color(0xFFF4F7FB),
    surface: Color(0xFFFFFFFF),
    border: Color(0xFFE0E7F0),
    track: Color(0xFFE8EDF4),
    ink: Color(0xFF14202E),
    muted: Color(0xFF586678),
    primary: Color(0xFF1B66D1),
    primaryDeep: Color(0xFF124A9C),
    onPrimary: Color(0xFFFFFFFF),
    primarySoft: Color(0xFFE4EFFD),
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
    navy: Color(0xFF0F2A52),
    shadow: BoxShadow(
      color: Color(0x1A14202E),
      offset: Offset(0, 10),
      blurRadius: 24,
    ),
  );

  static const dark = AppColors(
    bg: Color(0xFF0B111B),
    surface: Color(0xFF151E2C),
    border: Color(0xFF28364A),
    track: Color(0xFF28364A),
    ink: Color(0xFFF1F5FB),
    muted: Color(0xFFA0AEC2),
    primary: Color(0xFF62AEFF),
    primaryDeep: Color(0xFF2F73BF),
    onPrimary: Color(0xFF06182E),
    primarySoft: Color(0xFF16304F),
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
    navy: Color(0xFF0F2A52),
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
