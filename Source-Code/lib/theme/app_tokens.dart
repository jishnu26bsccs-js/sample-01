import 'package:material_ui/material_ui.dart';

/// Spacing, radius, and accessibility sizing tokens for field-ready controls.
abstract final class AppTokens {
  static const double spaceXs = 4;
  static const double spaceSm = 8;
  static const double spaceMd = 12;
  static const double spaceLg = 16;
  static const double spaceXl = 24;
  static const double spaceXxl = 32;

  static const double radiusSm = 8;
  static const double radiusMd = 12;
  static const double radiusLg = 16;
  static const double radiusPill = 999;

  /// Minimum interactive target size for accessible / gloved use.
  static const double minTouchTarget = 48;

  /// Standard secondary action button height.
  static const double secondaryButtonHeight = 56;

  /// Prominent primary field action button height (e.g. Scan Checkpoint).
  static const double primaryButtonHeight = 64;

  static const double borderWidth = 1.5;
  static const double focusedBorderWidth = 2.5;
}

/// Semantic high-contrast status colors for both light and low-light dark modes.
/// Always pair these colors with a clear icon and text label.
@immutable
class StatusPalette extends ThemeExtension<StatusPalette> {
  const StatusPalette({
    required this.scannedFg,
    required this.scannedBg,
    required this.scannedBorder,
    required this.infoFg,
    required this.infoBg,
    required this.infoBorder,
    required this.warningFg,
    required this.warningBg,
    required this.warningBorder,
    required this.criticalFg,
    required this.criticalBg,
    required this.criticalBorder,
    required this.neutralFg,
    required this.neutralBg,
    required this.neutralBorder,
  });

  final Color scannedFg;
  final Color scannedBg;
  final Color scannedBorder;

  final Color infoFg;
  final Color infoBg;
  final Color infoBorder;

  final Color warningFg;
  final Color warningBg;
  final Color warningBorder;

  final Color criticalFg;
  final Color criticalBg;
  final Color criticalBorder;

  final Color neutralFg;
  final Color neutralBg;
  final Color neutralBorder;

  /// High-contrast daylight palette (WCAG AA/AAA oriented).
  static const StatusPalette light = StatusPalette(
    scannedFg: Color(0xFF064E3B),
    scannedBg: Color(0xFFD1FAE5),
    scannedBorder: Color(0xFF047857),
    infoFg: Color(0xFF0C4A6E),
    infoBg: Color(0xFFE0F2FE),
    infoBorder: Color(0xFF0369A1),
    warningFg: Color(0xFF78350F),
    warningBg: Color(0xFFFEF3C7),
    warningBorder: Color(0xFFB45309),
    criticalFg: Color(0xFF7F1D1D),
    criticalBg: Color(0xFFFEE2E2),
    criticalBorder: Color(0xFFB91C1C),
    neutralFg: Color(0xFF1F2937),
    neutralBg: Color(0xFFF3F4F6),
    neutralBorder: Color(0xFF4B5563),
  );

  /// Low-light night-shift palette (reduces glare while preserving sharp contrast).
  static const StatusPalette dark = StatusPalette(
    scannedFg: Color(0xFF6EE7B7),
    scannedBg: Color(0xFF062C22),
    scannedBorder: Color(0xFF10B981),
    infoFg: Color(0xFF7DD3FC),
    infoBg: Color(0xFF082538),
    infoBorder: Color(0xFF38BDF8),
    warningFg: Color(0xFFFCD34D),
    warningBg: Color(0xFF332104),
    warningBorder: Color(0xFFF59E0B),
    criticalFg: Color(0xFFFCA5A5),
    criticalBg: Color(0xFF3A0E12),
    criticalBorder: Color(0xFFEF4444),
    neutralFg: Color(0xFFE5E7EB),
    neutralBg: Color(0xFF1F2937),
    neutralBorder: Color(0xFF9CA3AF),
  );

  @override
  StatusPalette copyWith({
    Color? scannedFg,
    Color? scannedBg,
    Color? scannedBorder,
    Color? infoFg,
    Color? infoBg,
    Color? infoBorder,
    Color? warningFg,
    Color? warningBg,
    Color? warningBorder,
    Color? criticalFg,
    Color? criticalBg,
    Color? criticalBorder,
    Color? neutralFg,
    Color? neutralBg,
    Color? neutralBorder,
  }) {
    return StatusPalette(
      scannedFg: scannedFg ?? this.scannedFg,
      scannedBg: scannedBg ?? this.scannedBg,
      scannedBorder: scannedBorder ?? this.scannedBorder,
      infoFg: infoFg ?? this.infoFg,
      infoBg: infoBg ?? this.infoBg,
      infoBorder: infoBorder ?? this.infoBorder,
      warningFg: warningFg ?? this.warningFg,
      warningBg: warningBg ?? this.warningBg,
      warningBorder: warningBorder ?? this.warningBorder,
      criticalFg: criticalFg ?? this.criticalFg,
      criticalBg: criticalBg ?? this.criticalBg,
      criticalBorder: criticalBorder ?? this.criticalBorder,
      neutralFg: neutralFg ?? this.neutralFg,
      neutralBg: neutralBg ?? this.neutralBg,
      neutralBorder: neutralBorder ?? this.neutralBorder,
    );
  }

  @override
  StatusPalette lerp(ThemeExtension<StatusPalette>? other, double t) {
    if (other is! StatusPalette) return this;
    return StatusPalette(
      scannedFg: Color.lerp(scannedFg, other.scannedFg, t)!,
      scannedBg: Color.lerp(scannedBg, other.scannedBg, t)!,
      scannedBorder: Color.lerp(scannedBorder, other.scannedBorder, t)!,
      infoFg: Color.lerp(infoFg, other.infoFg, t)!,
      infoBg: Color.lerp(infoBg, other.infoBg, t)!,
      infoBorder: Color.lerp(infoBorder, other.infoBorder, t)!,
      warningFg: Color.lerp(warningFg, other.warningFg, t)!,
      warningBg: Color.lerp(warningBg, other.warningBg, t)!,
      warningBorder: Color.lerp(warningBorder, other.warningBorder, t)!,
      criticalFg: Color.lerp(criticalFg, other.criticalFg, t)!,
      criticalBg: Color.lerp(criticalBg, other.criticalBg, t)!,
      criticalBorder: Color.lerp(criticalBorder, other.criticalBorder, t)!,
      neutralFg: Color.lerp(neutralFg, other.neutralFg, t)!,
      neutralBg: Color.lerp(neutralBg, other.neutralBg, t)!,
      neutralBorder: Color.lerp(neutralBorder, other.neutralBorder, t)!,
    );
  }
}

extension StatusPaletteContext on BuildContext {
  StatusPalette get statusColors =>
      Theme.of(this).extension<StatusPalette>() ?? StatusPalette.light;
}
