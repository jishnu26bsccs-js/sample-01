import 'package:material_ui/material_ui.dart';

import '../models/enums.dart';
import '../services/timestamp_formatter.dart';
import '../state/patrol_operations_controller.dart';
import '../theme/app_theme.dart';
import '../theme/app_tokens.dart';
import '../widgets/empty_state_view.dart';
import '../widgets/status_badge.dart';

/// Audit History tab displaying required-checkpoint progress classifications
/// (`On-Time`, `Late`, `Missed`, `Approved Exception`), out-of-order flags,
/// and immutable scan events with UTC + local display timestamps and sync state.
class HistoryScreen extends StatelessWidget {
  const HistoryScreen({
    super.key,
    required this.controller,
    required this.isDarkMode,
    required this.onToggleTheme,
    required this.onSwitchRole,
  });

  final PatrolOperationsController controller;
  final bool isDarkMode;
  final VoidCallback onToggleTheme;
  final VoidCallback onSwitchRole;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final theme = Theme.of(context);
        final scheme = theme.colorScheme;
        final events = [...controller.scanEvents]
          ..sort((a, b) => b.occurredAt.compareTo(a.occurredAt));

        return Scaffold(
          appBar: AppBar(
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('History & Audit Log', style: theme.textTheme.titleLarge),
                Text(
                  '${controller.queuedMutations} offline item(s) queued Â· UTC + local',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            actions: [
              IconButton(
                onPressed: onSwitchRole,
                tooltip: 'Switch Demo Role',
                icon: const Icon(Icons.switch_account_rounded),
              ),
              IconButton(
                onPressed: onToggleTheme,
                tooltip: isDarkMode ? 'Light mode' : 'Low-light dark mode',
                icon: Icon(
                  isDarkMode
                      ? Icons.light_mode_rounded
                      : Icons.dark_mode_rounded,
                ),
              ),
            ],
          ),
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.all(AppTokens.spaceLg),
              children: [
                Text(
                  'PATROL PROGRESS ENGINE SUMMARIES',
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                    letterSpacing: 0.6,
                  ),
                ),
                const SizedBox(height: AppTokens.spaceSm),
                for (final round in controller.rounds) ...[
                  Builder(
                    builder: (_) {
                      final report = controller.progressForRound(round);
                      return Card(
                        child: Padding(
                          padding: const EdgeInsets.all(AppTokens.spaceLg),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      '${round.code} Â· ${controller.siteName(round.siteId)}',
                                      style: AppTheme.tabular(
                                        theme.textTheme.titleMedium!,
                                      ),
                                    ),
                                  ),
                                  StatusBadge(
                                    label:
                                        '${report.requiredCompleted}/${report.requiredTotal} req',
                                    tone: report.missedCount > 0
                                        ? StatusTone.warning
                                        : StatusTone.scanned,
                                    compact: true,
                                  ),
                                ],
                              ),
                              const SizedBox(height: AppTokens.spaceSm),
                              Wrap(
                                spacing: AppTokens.spaceSm,
                                runSpacing: AppTokens.spaceSm,
                                children: [
                                  StatusBadge(
                                    label: '${report.onTimeCount} on-time',
                                    tone: StatusTone.scanned,
                                    compact: true,
                                  ),
                                  StatusBadge(
                                    label: '${report.lateCount} late',
                                    tone: report.lateCount > 0
                                        ? StatusTone.warning
                                        : StatusTone.neutral,
                                    compact: true,
                                  ),
                                  StatusBadge(
                                    label: '${report.missedCount} missed',
                                    tone: report.missedCount > 0
                                        ? StatusTone.critical
                                        : StatusTone.neutral,
                                    compact: true,
                                  ),
                                  if (report.approvedExceptionCount > 0)
                                    StatusBadge(
                                      label:
                                          '${report.approvedExceptionCount} exception',
                                      tone: StatusTone.info,
                                      compact: true,
                                    ),
                                  if (report.outOfOrderCount > 0)
                                    StatusBadge(
                                      label:
                                          '${report.outOfOrderCount} out-of-order',
                                      tone: StatusTone.warning,
                                      compact: true,
                                    ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: AppTokens.spaceMd),
                ],
                const SizedBox(height: AppTokens.spaceSm),
                Text(
                  'SCAN EVENT AUDIT TRAIL',
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                    letterSpacing: 0.6,
                  ),
                ),
                const SizedBox(height: AppTokens.spaceSm),
                if (events.isEmpty)
                  const EmptyStateView(
                    icon: Icons.history_rounded,
                    title: 'No scan events yet',
                    message:
                        'Completed QR, NFC, and manual exception events will appear here with UTC and local timestamps.',
                  )
                else
                  for (final ev in events) ...[
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(AppTokens.spaceMd),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    controller.checkpointLabel(ev.checkpointId),
                                    style: theme.textTheme.titleMedium
                                        ?.copyWith(fontSize: 15.5),
                                  ),
                                ),
                                StatusBadge(
                                  label: ev.classification.label,
                                  tone: switch (ev.classification) {
                                    CheckpointClassification.onTime =>
                                      StatusTone.scanned,
                                    CheckpointClassification.late =>
                                      StatusTone.warning,
                                    CheckpointClassification.missed =>
                                      StatusTone.critical,
                                    CheckpointClassification.approvedException =>
                                      StatusTone.info,
                                    CheckpointClassification.pending =>
                                      StatusTone.neutral,
                                  },
                                  compact: true,
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Local: ${ev.localDisplayTime ?? TimestampFormatter.formatDateTime(ev.occurredAt)} Â· ${ev.method.label}',
                              style: AppTheme.tabular(
                                theme.textTheme.bodyMedium!.copyWith(
                                  color: scheme.onSurfaceVariant,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            Text(
                              'UTC: ${ev.occurredAt.toIso8601String()} Â· Event: ${ev.id}',
                              style: AppTheme.tabular(
                                theme.textTheme.bodyMedium!.copyWith(
                                  color: scheme.onSurfaceVariant,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                            const SizedBox(height: AppTokens.spaceXs),
                            Wrap(
                              spacing: AppTokens.spaceSm,
                              runSpacing: AppTokens.spaceSm,
                              children: [
                                StatusBadge(
                                  label: ev.syncState.label,
                                  tone: ev.syncState == SyncState.flaggedForReview
                                      ? StatusTone.critical
                                      : StatusTone.info,
                                  compact: true,
                                ),
                                if (ev.isOutOfOrder)
                                  const StatusBadge(
                                    label: 'Out-of-Order',
                                    tone: StatusTone.warning,
                                    compact: true,
                                  ),
                                if (ev.clockAnomalyFlag)
                                  const StatusBadge(
                                    label: 'Clock Anomaly',
                                    tone: StatusTone.critical,
                                    icon: Icons.schedule_rounded,
                                    compact: true,
                                  ),
                              ],
                            ),
                            if (ev.clockAnomalyReason != null) ...[
                              const SizedBox(height: 4),
                              Text(
                                ev.clockAnomalyReason!,
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: context.statusColors.criticalFg,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: AppTokens.spaceSm),
                  ],
              ],
            ),
          ),
        );
      },
    );
  }
}
