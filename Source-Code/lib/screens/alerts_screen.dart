import 'package:material_ui/material_ui.dart';

import '../models/alert.dart';
import '../models/enums.dart';
import '../services/permission_service.dart';
import '../state/patrol_operations_controller.dart';
import '../theme/app_tokens.dart';
import '../widgets/confirm_action_dialog.dart';
import '../widgets/empty_state_view.dart';
import '../widgets/status_badge.dart';

/// Displays deduplicated missed-checkpoint alerts (one alert per missed
/// checkpoint per round), distinguishes **Local Reminder** vs **Remote Real-Time**
/// delivery, and enforces Supervisor permissions for acknowledge/resolve actions.
class AlertsScreen extends StatelessWidget {
  const AlertsScreen({
    super.key,
    required this.controller,
  });

  final PatrolOperationsController controller;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final theme = Theme.of(context);
        final canManage =
            PermissionService.canReviewMissedCheckpoints(controller.currentUser);
        final alerts = controller.alerts;

        return Scaffold(
          appBar: AppBar(
            title: const Text('Missed Checkpoint Alerts'),
          ),
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.all(AppTokens.spaceLg),
              children: [
                Card(
                  color: context.statusColors.infoBg,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppTokens.radiusMd),
                    side: BorderSide(color: context.statusColors.infoBorder),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(AppTokens.spaceMd),
                    child: Text(
                      'Local Reminders only: alerts generated in this prototype '
                      'are stored locally on device (grace period: '
                      '${controller.gracePeriodMinutes} min). Real-time remote '
                      'delivery requires a backend push service.',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: context.statusColors.infoFg,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: AppTokens.spaceMd),
                FilledButton.icon(
                  onPressed: () {
                    final added = controller.evaluateMissedCheckpointAlerts();
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          added == 0
                              ? 'No new missed checkpoints (duplicates prevented).'
                              : 'Issued $added new deduplicated missed-checkpoint alert(s).',
                        ),
                      ),
                    );
                  },
                  icon: const Icon(Icons.notifications_active_outlined),
                  label: const Text('EVALUATE MISSED DEADLINES'),
                ),
                const SizedBox(height: AppTokens.spaceLg),
                if (alerts.isEmpty)
                  const EmptyStateView(
                    icon: Icons.notifications_none_rounded,
                    title: 'No alerts',
                    message: 'No missed checkpoints or critical incidents flagged.',
                  )
                else
                  for (final alert in alerts) ...[
                    _AlertCard(
                      alert: alert,
                      canManage: canManage,
                      onAcknowledge: () {
                        final err = controller.acknowledgeAlert(alert);
                        if (err != null && context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text(err)),
                          );
                        }
                      },
                      onResolve: () => _resolveAlert(context, alert),
                    ),
                    const SizedBox(height: AppTokens.spaceMd),
                  ],
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _resolveAlert(BuildContext context, Alert alert) async {
    final confirmed = await showConfirmActionDialog(
      context: context,
      title: 'Resolve Alert ${alert.code}?',
      message:
          'Marking this alert resolved records your Supervisor ID and timestamp in the audit trail.',
      confirmLabel: 'Resolve Alert',
    );
    if (!confirmed || !context.mounted) return;

    final err = controller.resolveAlert(
      alert: alert,
      disposition: ReviewDisposition.verified,
      reviewNote: 'Reviewed and resolved from Supervisor Alerts.',
    );
    if (err != null && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err)));
    }
  }
}

class _AlertCard extends StatelessWidget {
  const _AlertCard({
    required this.alert,
    required this.canManage,
    required this.onAcknowledge,
    required this.onResolve,
  });

  final Alert alert;
  final bool canManage;
  final VoidCallback onAcknowledge;
  final VoidCallback onResolve;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tone = switch (alert.severity) {
      AlertSeverity.critical => StatusTone.critical,
      AlertSeverity.warning => StatusTone.warning,
      AlertSeverity.info => StatusTone.info,
    };

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppTokens.spaceLg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: AppTokens.spaceSm,
              runSpacing: AppTokens.spaceSm,
              children: [
                StatusBadge(label: alert.type.label, tone: tone, compact: true),
                StatusBadge(
                  label: alert.deliveryChannel.label,
                  tone: StatusTone.neutral,
                  icon: alert.deliveryChannel ==
                          AlertDeliveryChannel.localReminder
                      ? Icons.phone_android_rounded
                      : Icons.cloud_sync_rounded,
                  compact: true,
                ),
                StatusBadge(
                  label: alert.status.label,
                  tone: alert.status == AlertStatus.resolved
                      ? StatusTone.scanned
                      : StatusTone.info,
                  compact: true,
                ),
              ],
            ),
            const SizedBox(height: AppTokens.spaceSm),
            Text(alert.message, style: theme.textTheme.bodyLarge),
            if (canManage && alert.status != AlertStatus.resolved) ...[
              const SizedBox(height: AppTokens.spaceMd),
              Row(
                children: [
                  if (alert.status == AlertStatus.unread) ...[
                    Expanded(
                      child: OutlinedButton(
                        onPressed: onAcknowledge,
                        child: const Text('Acknowledge'),
                      ),
                    ),
                    const SizedBox(width: AppTokens.spaceSm),
                  ],
                  Expanded(
                    child: OutlinedButton(
                      onPressed: onResolve,
                      child: const Text('Resolve'),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
