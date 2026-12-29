import 'package:material_ui/material_ui.dart';

import '../models/checkpoint.dart';
import '../models/enums.dart';
import '../state/guard_dashboard_controller.dart';
import '../theme/app_tokens.dart';
import '../widgets/accessible_action_button.dart';
import '../widgets/checkpoint_timeline_card.dart';
import '../widgets/manual_exception_sheet.dart';
import '../widgets/offline_status_bar.dart';
import '../widgets/quick_incident_sheet.dart';
import '../widgets/round_progress_card.dart';
import '../widgets/status_badge.dart';
import '../widgets/upcoming_checkpoint_card.dart';

/// High-contrast, low-light-ready Guard Dashboard displaying the assigned round,
/// upcoming checkpoint, due time, completed scans, offline status, prominent
/// Scan button, incident reporting shortcut, and safe manual exception flow.
class GuardDashboardScreen extends StatelessWidget {
  const GuardDashboardScreen({
    super.key,
    required this.controller,
  });

  final GuardDashboardController controller;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final theme = Theme.of(context);
        final scheme = theme.colorScheme;
        final palette = context.statusColors;
        final snapshot = controller.snapshot;
        final isDark = controller.themeMode == ThemeMode.dark;
        final targetCheckpoint =
            snapshot.upcomingCheckpoint ?? controller.checkpoints.first;

        return Scaffold(
          appBar: AppBar(
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'PatrolGuard',
                  style: theme.textTheme.titleLarge,
                ),
                Text(
                  '${controller.activeGuard.fullName} Â· ${controller.activeGuard.code} (Demo Mode)',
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
                onPressed: controller.toggleThemeMode,
                tooltip: isDark
                    ? 'Switch to high-contrast light mode'
                    : 'Switch to low-light dark mode',
                icon: Icon(
                  isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
                ),
              ),
              const SizedBox(width: AppTokens.spaceXs),
            ],
          ),
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.all(AppTokens.spaceLg),
              children: [
                OfflineStatusBar(
                  status: controller.connectivityStatus,
                  pendingCount: controller.pendingSyncCount,
                  onTap: () => _showOfflineDetails(context),
                ),
                const SizedBox(height: AppTokens.spaceLg),
                RoundProgressCard(
                  round: controller.round,
                  site: controller.site,
                  snapshot: snapshot,
                ),
                const SizedBox(height: AppTokens.spaceLg),
                UpcomingCheckpointCard(
                  checkpoint: snapshot.upcomingCheckpoint,
                  totalCheckpoints: snapshot.totalCount,
                ),
                const SizedBox(height: AppTokens.spaceLg),
                // Prominent primary Scan Checkpoint CTA (64dp high-contrast button)
                Semantics(
                  button: true,
                  label:
                      'Scan checkpoint ${targetCheckpoint.name}, ${targetCheckpoint.code}',
                  child: FilledButton.icon(
                    onPressed: snapshot.upcomingCheckpoint == null
                        ? null
                        : () => _openScanSheet(context, targetCheckpoint),
                    icon: const Icon(Icons.qr_code_scanner_rounded, size: 28),
                    label: Text(
                      snapshot.upcomingCheckpoint == null
                          ? 'ALL CHECKPOINTS HANDLED'
                          : 'SCAN CHECKPOINT',
                    ),
                  ),
                ),
                const SizedBox(height: AppTokens.spaceMd),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final incidentButton = AccessibleActionButton(
                      label: 'Report Incident',
                      subtitle: 'Hazard, fault, or entry',
                      icon: Icons.report_problem_rounded,
                      badgeText: '${controller.openIncidentCount}',
                      foregroundColor: palette.criticalFg,
                      backgroundColor: palette.criticalBg,
                      borderColor: palette.criticalBorder,
                      onPressed: () => _openIncidentSheet(
                        context,
                        snapshot.upcomingCheckpoint?.id,
                      ),
                    );
                    final exceptionButton = AccessibleActionButton(
                      label: 'Manual Exception',
                      subtitle: 'Safe fallback + reason',
                      icon: Icons.verified_user_outlined,
                      foregroundColor: palette.warningFg,
                      backgroundColor: palette.warningBg,
                      borderColor: palette.warningBorder,
                      onPressed: () =>
                          _openManualExceptionSheet(context, targetCheckpoint),
                    );

                    if (constraints.maxWidth < 460) {
                      return Column(
                        children: [
                          incidentButton,
                          const SizedBox(height: AppTokens.spaceMd),
                          exceptionButton,
                        ],
                      );
                    }
                    return Row(
                      children: [
                        Expanded(child: incidentButton),
                        const SizedBox(width: AppTokens.spaceMd),
                        Expanded(child: exceptionButton),
                      ],
                    );
                  },
                ),
                if (controller.unreadAlertCount > 0) ...[
                  const SizedBox(height: AppTokens.spaceLg),
                  _SupervisorNoteBanner(
                    message: controller.alerts.last.message,
                    count: controller.unreadAlertCount,
                  ),
                ],
                const SizedBox(height: AppTokens.spaceLg),
                CheckpointTimelineCard(
                  snapshot: snapshot,
                  onCheckpointTap: (checkpoint) =>
                      _openManualExceptionSheet(context, checkpoint),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _openScanSheet(
    BuildContext context,
    Checkpoint checkpoint,
  ) async {
    final theme = Theme.of(context);
    final method = await showModalBottomSheet<ScanMethod>(
      context: context,
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppTokens.spaceLg,
              0,
              AppTokens.spaceLg,
              AppTokens.spaceLg,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Scan ${checkpoint.code}',
                  style: theme.textTheme.titleLarge,
                ),
                const SizedBox(height: 4),
                Text(
                  checkpoint.name,
                  style: theme.textTheme.bodyLarge?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: AppTokens.spaceLg),
                FilledButton.icon(
                  onPressed: () =>
                      Navigator.of(sheetContext).pop(ScanMethod.qr),
                  icon: const Icon(Icons.qr_code_2_rounded, size: 24),
                  label: const Text('Scan QR Code (Demo)'),
                ),
                const SizedBox(height: AppTokens.spaceMd),
                AccessibleActionButton(
                  label: 'Tap NFC Tag (Demo)',
                  subtitle: 'Android hardware adapter wired in M3',
                  icon: Icons.nfc_rounded,
                  onPressed: () =>
                      Navigator.of(sheetContext).pop(ScanMethod.nfc),
                ),
                const SizedBox(height: AppTokens.spaceMd),
                AccessibleActionButton(
                  label: 'Tag Unreadable? Use Manual Exception',
                  subtitle: 'Logs reason & timestamp for Supervisor review',
                  icon: Icons.verified_user_outlined,
                  onPressed: () {
                    Navigator.of(sheetContext).pop();
                    _openManualExceptionSheet(context, checkpoint);
                  },
                ),
              ],
            ),
          ),
        );
      },
    );

    if (method == null || !context.mounted) return;
    final event = controller.recordCheckpointScan(
      checkpoint: checkpoint,
      method: method,
    );
    if (event != null && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '${checkpoint.code} recorded via ${method.label} (saved locally).',
          ),
        ),
      );
    }
  }

  Future<void> _openManualExceptionSheet(
    BuildContext context,
    Checkpoint checkpoint,
  ) async {
    final result = await showModalBottomSheet<ManualExceptionSubmission>(
      context: context,
      isScrollControlled: true,
      builder: (_) => ManualExceptionSheet(
        checkpoints: controller.checkpoints,
        initialCheckpoint: checkpoint,
        validator: controller.validateManualException,
      ),
    );
    if (result == null || !context.mounted) return;

    final saved = controller.submitManualException(
      checkpoint: result.checkpoint,
      skipCheckpoint: result.skipCheckpoint,
      reason: result.reason,
      note: result.note,
      supervisorReviewAcknowledged: result.supervisorReviewAcknowledged,
    );
    if (saved != null && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            result.skipCheckpoint
                ? '${result.checkpoint.code} flagged as skipped for Supervisor review.'
                : '${result.checkpoint.code} manually verified and flagged for review.',
          ),
        ),
      );
    }
  }

  Future<void> _openIncidentSheet(
    BuildContext context,
    String? suggestedCheckpointId,
  ) async {
    final result = await showModalBottomSheet<QuickIncidentSubmission>(
      context: context,
      isScrollControlled: true,
      builder: (_) => QuickIncidentSheet(
        checkpoints: controller.checkpoints,
        suggestedCheckpointId: suggestedCheckpointId,
      ),
    );
    if (result == null || !context.mounted) return;

    final incident = controller.reportIncident(
      category: result.category,
      severity: result.severity,
      description: result.description,
      checkpointId: result.checkpointId,
    );
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Saved ${incident.code} (${incident.severity.label}) locally.',
        ),
      ),
    );
  }

  void _showOfflineDetails(BuildContext context) {
    final theme = Theme.of(context);
    showModalBottomSheet<void>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppTokens.spaceLg,
            0,
            AppTokens.spaceLg,
            AppTokens.spaceLg,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Offline-First Storage', style: theme.textTheme.titleLarge),
              const SizedBox(height: AppTokens.spaceSm),
              Text(
                'Checkpoints, manual exceptions, and incidents are written '
                'locally first so night shifts and dead-zone areas never lose '
                'records. No paid cloud service is used in this prototype.',
                style: theme.textTheme.bodyMedium,
              ),
              const SizedBox(height: AppTokens.spaceLg),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: () => Navigator.of(sheetContext).pop(),
                  child: const Text('Close'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SupervisorNoteBanner extends StatelessWidget {
  const _SupervisorNoteBanner({
    required this.message,
    required this.count,
  });

  final String message;
  final int count;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = context.statusColors;

    return Card(
      color: palette.infoBg,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTokens.radiusLg),
        side: BorderSide(
          color: palette.infoBorder,
          width: AppTokens.borderWidth,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppTokens.spaceMd),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.info_outline_rounded, color: palette.infoFg, size: 22),
            const SizedBox(width: AppTokens.spaceSm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Supervisor Note',
                          style: theme.textTheme.titleMedium?.copyWith(
                            color: palette.infoFg,
                            fontSize: 15,
                          ),
                        ),
                      ),
                      StatusBadge(
                        label: '$count unread',
                        tone: StatusTone.info,
                        compact: true,
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    message,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: palette.infoFg,
                      fontWeight: FontWeight.w500,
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
}
