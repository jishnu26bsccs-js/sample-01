import 'package:material_ui/material_ui.dart';

import '../models/checkpoint.dart';
import '../theme/app_theme.dart';
import '../theme/app_tokens.dart';
import 'status_badge.dart';

/// Highlights the next scheduled checkpoint in the guard's patrol route.
class UpcomingCheckpointCard extends StatelessWidget {
  const UpcomingCheckpointCard({
    super.key,
    required this.checkpoint,
    required this.totalCheckpoints,
  });

  final Checkpoint? checkpoint;
  final int totalCheckpoints;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final palette = context.statusColors;

    final cp = checkpoint;
    if (cp == null) {
      return Card(
        color: palette.scannedBg,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTokens.radiusLg),
          side: BorderSide(
            color: palette.scannedBorder,
            width: AppTokens.borderWidth,
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(AppTokens.spaceLg),
          child: Row(
            children: [
              Icon(
                Icons.task_alt_rounded,
                size: 36,
                color: palette.scannedFg,
              ),
              const SizedBox(width: AppTokens.spaceMd),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'All checkpoints handled',
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: palette.scannedFg,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Review any skipped exceptions and submit your round.',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: palette.scannedFg,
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

    return Card(
      color: scheme.primaryContainer.withValues(alpha: 0.45),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTokens.radiusLg),
        side: BorderSide(
          color: scheme.primary,
          width: AppTokens.focusedBorderWidth,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppTokens.spaceLg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                StatusBadge(
                  label: 'Next Â· #${cp.sequenceOrder} of $totalCheckpoints',
                  tone: StatusTone.info,
                  icon: Icons.my_location_rounded,
                  compact: true,
                ),
                const Spacer(),
                if (cp.isMandatory)
                  const StatusBadge(
                    label: 'Required',
                    tone: StatusTone.warning,
                    compact: true,
                  ),
              ],
            ),
            const SizedBox(height: AppTokens.spaceMd),
            Text(
              cp.name,
              style: theme.textTheme.headlineSmall?.copyWith(
                fontSize: 22,
              ),
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                Icon(
                  Icons.place_outlined,
                  size: 18,
                  color: scheme.onSurfaceVariant,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    cp.locationHint ?? 'Follow posted site route marker',
                    style: theme.textTheme.bodyLarge?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppTokens.spaceMd),
            Wrap(
              spacing: AppTokens.spaceSm,
              runSpacing: AppTokens.spaceSm,
              children: [
                _TagChip(
                  icon: Icons.tag_rounded,
                  label: cp.code,
                  tabular: true,
                ),
                if (cp.qrPayload != null)
                  const _TagChip(
                    icon: Icons.qr_code_2_rounded,
                    label: 'QR Ready',
                  ),
                if (cp.nfcTagUid != null)
                  const _TagChip(
                    icon: Icons.nfc_rounded,
                    label: 'NFC Ready',
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _TagChip extends StatelessWidget {
  const _TagChip({
    required this.icon,
    required this.label,
    this.tabular = false,
  });

  final IconData icon;
  final String label;
  final bool tabular;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final baseStyle = theme.textTheme.labelMedium!.copyWith(
      color: scheme.onSurface,
      fontSize: 13,
    );

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(AppTokens.radiusSm),
        border: Border.all(color: scheme.outline, width: 1.2),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: scheme.onSurface),
          const SizedBox(width: 5),
          Text(
            label,
            style: tabular ? AppTheme.tabular(baseStyle) : baseStyle,
          ),
        ],
      ),
    );
  }
}
