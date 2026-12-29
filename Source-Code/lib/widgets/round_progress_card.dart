import 'package:material_ui/material_ui.dart';

import '../models/enums.dart';
import '../models/patrol_round.dart';
import '../models/site.dart';
import '../services/guard_dashboard_service.dart';
import '../services/timestamp_formatter.dart';
import '../theme/app_theme.dart';
import '../theme/app_tokens.dart';
import 'status_badge.dart';

/// Displays the assigned patrol round, readable due time, urgency badge,
/// and tabular completed-scans counter with progress bar.
class RoundProgressCard extends StatelessWidget {
  const RoundProgressCard({
    super.key,
    required this.round,
    required this.site,
    required this.snapshot,
  });

  final PatrolRound round;
  final Site site;
  final GuardRoundSnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final palette = context.statusColors;

    final overdue = TimestampFormatter.isOverdue(round.dueAt);
    final dueSoon = TimestampFormatter.isDueSoon(round.dueAt);

    final (roundTone, roundIcon) = switch (round.status) {
      PatrolRoundStatus.assigned => (StatusTone.info, Icons.assignment_rounded),
      PatrolRoundStatus.inProgress => (
          StatusTone.info,
          Icons.directions_walk_rounded,
        ),
      PatrolRoundStatus.submitted ||
      PatrolRoundStatus.reviewed ||
      PatrolRoundStatus.closed =>
        (StatusTone.scanned, Icons.verified_rounded),
      PatrolRoundStatus.submittedMissed => (
          StatusTone.warning,
          Icons.warning_amber_rounded,
        ),
      PatrolRoundStatus.cancelled => (
          StatusTone.neutral,
          Icons.cancel_outlined,
        ),
    };

    final dueColor = overdue
        ? palette.criticalFg
        : dueSoon
            ? palette.warningFg
            : scheme.onSurface;
    final dueBg = overdue
        ? palette.criticalBg
        : dueSoon
            ? palette.warningBg
            : scheme.surfaceContainer;
    final dueBorder = overdue
        ? palette.criticalBorder
        : dueSoon
            ? palette.warningBorder
            : scheme.outlineVariant;

    final completedTotal = snapshot.scannedCount + snapshot.skippedCount;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppTokens.spaceLg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'ASSIGNED ROUND',
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: scheme.onSurfaceVariant,
                          letterSpacing: 0.6,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        round.code,
                        style: AppTheme.tabular(theme.textTheme.titleLarge!),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        site.name,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: scheme.onSurfaceVariant,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppTokens.spaceSm),
                StatusBadge(
                  label: round.status.label,
                  tone: roundTone,
                  icon: roundIcon,
                  compact: true,
                ),
              ],
            ),
            const SizedBox(height: AppTokens.spaceLg),
            Row(
              children: [
                Expanded(
                  child: _MetricBlock(
                    label: 'COMPLETED SCANS',
                    value: '${snapshot.scannedCount} / ${snapshot.totalCount}',
                    detail: snapshot.skippedCount > 0
                        ? '${snapshot.skippedCount} exception Â· ${snapshot.remainingCount} left'
                        : '${snapshot.remainingCount} remaining',
                    bg: scheme.surfaceContainer,
                    border: scheme.outlineVariant,
                    fg: scheme.onSurface,
                  ),
                ),
                const SizedBox(width: AppTokens.spaceMd),
                Expanded(
                  child: _MetricBlock(
                    label: 'DUE TIME',
                    value: TimestampFormatter.formatTime24(round.dueAt),
                    detail: TimestampFormatter.formatDueStatus(round.dueAt),
                    bg: dueBg,
                    border: dueBorder,
                    fg: dueColor,
                    icon: overdue
                        ? Icons.error_outline_rounded
                        : Icons.schedule_rounded,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppTokens.spaceMd),
            Semantics(
              label:
                  'Patrol progress: $completedTotal of ${snapshot.totalCount} checkpoints handled.',
              child: ClipRRect(
                borderRadius: BorderRadius.circular(AppTokens.radiusPill),
                child: LinearProgressIndicator(
                  value: snapshot.progressFraction,
                  minHeight: 12,
                  backgroundColor: scheme.surfaceContainerHigh,
                  valueColor: AlwaysStoppedAnimation<Color>(
                    snapshot.remainingCount == 0
                        ? palette.scannedBorder
                        : scheme.primary,
                  ),
                ),
              ),
            ),
            const SizedBox(height: AppTokens.spaceSm),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  round.startedAt != null
                      ? 'Started ${TimestampFormatter.formatDateTime(round.startedAt!)}'
                      : 'Not started yet',
                  style: AppTheme.tabular(
                    theme.textTheme.bodyMedium!.copyWith(
                      color: scheme.onSurfaceVariant,
                      fontSize: 13.5,
                    ),
                  ),
                ),
                Text(
                  '${(snapshot.progressFraction * 100).round()}%',
                  style: AppTheme.tabular(
                    theme.textTheme.labelMedium!.copyWith(
                      color: scheme.onSurface,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _MetricBlock extends StatelessWidget {
  const _MetricBlock({
    required this.label,
    required this.value,
    required this.detail,
    required this.bg,
    required this.border,
    required this.fg,
    this.icon,
  });

  final String label;
  final String value;
  final String detail;
  final Color bg;
  final Color border;
  final Color fg;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(AppTokens.spaceMd),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppTokens.radiusMd),
        border: Border.all(color: border, width: AppTokens.borderWidth),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (icon != null) ...[
                Icon(icon, size: 15, color: fg),
                const SizedBox(width: 4),
              ],
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: fg.withValues(alpha: 0.9),
                    fontSize: 11.5,
                    letterSpacing: 0.4,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: AppTheme.tabular(
              theme.textTheme.headlineSmall!.copyWith(
                color: fg,
                fontSize: 23,
              ),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            detail,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTheme.tabular(
              theme.textTheme.bodyMedium!.copyWith(
                color: fg.withValues(alpha: 0.9),
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
