import 'package:material_ui/material_ui.dart';

import '../theme/app_tokens.dart';

enum StatusTone { scanned, info, warning, critical, neutral }

/// High-contrast icon + text status pill. Never relies on color alone.
class StatusBadge extends StatelessWidget {
  const StatusBadge({
    super.key,
    required this.label,
    required this.tone,
    this.icon,
    this.compact = false,
  });

  final String label;
  final StatusTone tone;
  final IconData? icon;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final palette = context.statusColors;
    final (fg, bg, border) = switch (tone) {
      StatusTone.scanned => (
          palette.scannedFg,
          palette.scannedBg,
          palette.scannedBorder,
        ),
      StatusTone.info => (
          palette.infoFg,
          palette.infoBg,
          palette.infoBorder,
        ),
      StatusTone.warning => (
          palette.warningFg,
          palette.warningBg,
          palette.warningBorder,
        ),
      StatusTone.critical => (
          palette.criticalFg,
          palette.criticalBg,
          palette.criticalBorder,
        ),
      StatusTone.neutral => (
          palette.neutralFg,
          palette.neutralBg,
          palette.neutralBorder,
        ),
    };

    return Semantics(
      label: 'Status: $label',
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: compact ? AppTokens.spaceSm : AppTokens.spaceMd,
          vertical: compact ? AppTokens.spaceXs : 6,
        ),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(AppTokens.radiusSm),
          border: Border.all(color: border, width: AppTokens.borderWidth),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: compact ? 15 : 17, color: fg),
              const SizedBox(width: 6),
            ],
            Text(
              label.toUpperCase(),
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: fg,
                    fontSize: compact ? 12 : 13,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.4,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}
