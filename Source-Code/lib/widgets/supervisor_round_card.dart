import 'package:material_ui/material_ui.dart';

import '../models/enums.dart';
import '../services/supervisor_dashboard_service.dart';
import '../services/timestamp_formatter.dart';
import '../theme/app_theme.dart';
import '../theme/app_tokens.dart';
import 'status_badge.dart';

/// Supervisor overview card for a single assigned patrol round showing
/// progress, late/missed checkpoints, incident counts, and due time.
class SupervisorRoundCard extends StatelessWidget {
  const SupervisorRoundCard({
    super.key,
    required this.overview,
    required this.syncFreshness,
    this.onTap,
  });

  final SupervisorRoundOverview overview;
  final DataFreshness syncFreshness;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final palette = context.statusColors;
    final round = overview.round;

    final (statusTone, statusIcon) = switch (round.status) {
      PatrolRoundStatus.submittedMissed => (
          StatusTone.warning,
          Icons.warning_amber_rounded,
        ),
      PatrolRoundStatus.inProgress when overview.isOverdue => (
          StatusTone.critical,
          Icons.error_outline_rounded,
        ),
      PatrolRoundStatus.inProgress => (
          StatusTone.info,
          Icons.directions_walk_rounded,
        ),
      PatrolRoundStatus.assigned => (StatusTone.info, Icons.assignment_rounded),
      PatrolRoundStatus.submitted ||
      PatrolRoundStatus.reviewed ||
      PatrolRoundStatus.closed =>
        (StatusTone.scanned, Icons.verified_rounded),
      PatrolRoundStatus.cancelled => (
          StatusTone.neutral,
          Icons.cancel_outlined,
        ),
    };

    final borderColor = overview.isOverdue
        ? palette.criticalBorder
        : overview.isLateOrMissed
            ? palette.warningBorder
            : scheme.outlineVariant;

    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTokens.radiusLg),
        side: BorderSide(color: borderColor, width: AppTokens.borderWidth),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppTokens.radiusLg),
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
                          round.code,
                          style: AppTheme.tabular(theme.textTheme.titleMedium!),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${overview.siteName} Â· ${overview.guardName} (${overview.guardCode})',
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
                    label: overview.isOverdue ? 'Overdue' : round.status.label,
                    tone: statusTone,
                    icon: statusIcon,
                    compact: true,
                  ),
                ],
              ),
              const SizedBox(height: AppTokens.spaceMd),
              Row(
                children: [
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(AppTokens.radiusPill),
                      child: LinearProgressIndicator(
                        value: overview.progressFraction,
                        minHeight: 10,
                        backgroundColor: scheme.surfaceContainerHigh,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          overview.isOverdue
                              ? palette.criticalBorder
                              : overview.missedCount > 0
                                  ? palette.warningBorder
                                  : scheme.primary,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: AppTokens.spaceMd),
                  Text(
                    '${overview.scannedCount}/${overview.totalCount} scanned',
                    style: AppTheme.tabular(
                      theme.textTheme.labelMedium!.copyWith(
                        color: scheme.onSurface,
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
                  StatusBadge(
                    label:
                        'Due ${TimestampFormatter.formatTime24(round.dueAt)} (${TimestampFormatter.formatDueStatus(round.dueAt)})',
                    tone: overview.isOverdue
                        ? StatusTone.critical
                        : StatusTone.neutral,
                    icon: Icons.schedule_rounded,
                    compact: true,
                  ),
                  if (overview.missedCount > 0)
                    StatusBadge(
                      label: '${overview.missedCount} missed/late',
                      tone: overview.isOverdue
                          ? StatusTone.critical
                          : StatusTone.warning,
                      icon: Icons.flag_rounded,
                      compact: true,
                    ),
                  StatusBadge(
                    label: '${overview.incidentCount} incident${overview.incidentCount == 1 ? '' : 's'}',
                    tone: overview.incidentCount > 0
                        ? StatusTone.critical
                        : StatusTone.neutral,
                    icon: Icons.report_problem_outlined,
                    compact: true,
                  ),
                  if (syncFreshness == DataFreshness.stale)
                    const StatusBadge(
                      label: 'Stale',
                      tone: StatusTone.warning,
                      icon: Icons.sync_problem_rounded,
                      compact: true,
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
