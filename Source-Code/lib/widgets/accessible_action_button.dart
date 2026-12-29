import 'package:material_ui/material_ui.dart';

import '../theme/app_tokens.dart';

/// Large, high-contrast action button built for low-light and gloved field use.
class AccessibleActionButton extends StatelessWidget {
  const AccessibleActionButton({
    super.key,
    required this.label,
    required this.icon,
    required this.onPressed,
    this.subtitle,
    this.badgeText,
    this.foregroundColor,
    this.backgroundColor,
    this.borderColor,
    this.height = AppTokens.secondaryButtonHeight,
  });

  final String label;
  final IconData icon;
  final VoidCallback? onPressed;
  final String? subtitle;
  final String? badgeText;
  final Color? foregroundColor;
  final Color? backgroundColor;
  final Color? borderColor;
  final double height;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final fg = foregroundColor ?? scheme.onSurface;
    final bg = backgroundColor ?? scheme.surface;
    final border = borderColor ?? scheme.outline;

    return Semantics(
      button: true,
      enabled: onPressed != null,
      label: subtitle != null ? '$label. $subtitle' : label,
      child: OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          minimumSize: Size(double.infinity, height),
          foregroundColor: fg,
          backgroundColor: bg,
          side: BorderSide(color: border, width: AppTokens.borderWidth),
          padding: const EdgeInsets.symmetric(
            horizontal: AppTokens.spaceMd,
            vertical: AppTokens.spaceMd,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppTokens.radiusMd),
          ),
        ),
        child: Row(
          children: [
            Icon(icon, size: 24, color: fg),
            const SizedBox(width: AppTokens.spaceSm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.labelLarge?.copyWith(
                          color: fg,
                          fontSize: 15.5,
                        ),
                  ),
                  if (subtitle != null)
                    Text(
                      subtitle!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: fg.withValues(alpha: 0.85),
                            fontSize: 13,
                          ),
                    ),
                ],
              ),
            ),
            if (badgeText != null) ...[
              const SizedBox(width: AppTokens.spaceSm),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: fg.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(AppTokens.radiusPill),
                  border: Border.all(color: border, width: 1),
                ),
                child: Text(
                  badgeText!,
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        color: fg,
                        fontSize: 12,
                      ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
