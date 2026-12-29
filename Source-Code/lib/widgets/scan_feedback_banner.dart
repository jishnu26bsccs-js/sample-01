import 'package:material_ui/material_ui.dart';

import '../models/enums.dart';
import '../services/scan_validation_service.dart';
import '../theme/app_theme.dart';
import '../theme/app_tokens.dart';
import 'status_badge.dart';

/// Accessible scan feedback banner reporting exact validation outcome,
/// timestamps (UTC & local display), sync state, duplicate rejection, or
/// suspicious clock-anomaly warnings.
class ScanFeedbackBanner extends StatelessWidget {
  const ScanFeedbackBanner({
    super.key,
    required this.outcome,
  });

  final ScanValidationOutcome outcome;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = context.statusColors;
    final event = outcome.event;

    final hasWarning = event != null &&
        (event.clockAnomalyFlag ||
            event.isOutOfOrder ||
            event.classification == CheckpointClassification.late);

    final (fg, bg, border, icon, label) = !outcome.accepted
        ? (
            palette.criticalFg,
            palette.criticalBg,
            palette.criticalBorder,
            Icons.block_rounded,
            outcome.rejectionReason == ScanRejectionReason.duplicateScan
                ? 'DUPLICATE BLOCKED'
                : 'SCAN REJECTED',
          )
        : hasWarning
            ? (
                palette.warningFg,
                palette.warningBg,
                palette.warningBorder,
                Icons.warning_amber_rounded,
                event.clockAnomalyFlag
                    ? 'ACCEPTED Â· CLOCK FLAGGED'
                    : event.classification.label.toUpperCase(),
              )
            : (
                palette.scannedFg,
                palette.scannedBg,
                palette.scannedBorder,
                Icons.check_circle_rounded,
                'ACCEPTED Â· ON-TIME',
              );

    return Semantics(
      liveRegion: true,
      label: '$label. ${outcome.message}',
      child: Card(
        color: bg,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTokens.radiusMd),
          side: BorderSide(color: border, width: AppTokens.focusedBorderWidth),
        ),
        child: Padding(
          padding: const EdgeInsets.all(AppTokens.spaceLg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(icon, color: fg, size: 24),
                  const SizedBox(width: AppTokens.spaceSm),
                  Expanded(
                    child: Text(
                      label,
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: fg,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppTokens.spaceXs),
              Text(
                outcome.message,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: fg,
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (event != null) ...[
                const SizedBox(height: AppTokens.spaceSm),
                Wrap(
                  spacing: AppTokens.spaceSm,
                  runSpacing: AppTokens.spaceSm,
                  children: [
                    StatusBadge(
                      label: event.localDisplayTime ?? 'â€”',
                      tone: StatusTone.neutral,
                      icon: Icons.schedule_rounded,
                      compact: true,
                    ),
                    StatusBadge(
                      label: event.syncState.label,
                      tone: event.clockAnomalyFlag
                          ? StatusTone.warning
                          : StatusTone.info,
                      icon: Icons.sync_rounded,
                      compact: true,
                    ),
                    if (event.isOutOfOrder)
                      const StatusBadge(
                        label: 'Out-of-Order',
                        tone: StatusTone.warning,
                        compact: true,
                      ),
                  ],
                ),
                const SizedBox(height: AppTokens.spaceXs),
                Text(
                  'Event ID: ${event.id}\nUTC: ${event.occurredAt.toIso8601String()}',
                  style: AppTheme.tabular(
                    theme.textTheme.bodyMedium!.copyWith(
                      color: fg.withValues(alpha: 0.9),
                      fontSize: 12,
                    ),
                  ),
                ),
                if (event.clockAnomalyReason != null) ...[
                  const SizedBox(height: AppTokens.spaceXs),
                  Text(
                    'Review Flag: ${event.clockAnomalyReason}',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: palette.criticalFg,
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                    ),
                  ),
                ],
              ],
            ],
          ),
        ),
      ),
    );
  }
}
