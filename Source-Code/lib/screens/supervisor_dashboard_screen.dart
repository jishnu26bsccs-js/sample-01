import 'package:material_ui/material_ui.dart';

import '../models/enums.dart';
import '../models/guard.dart';
import '../services/permission_service.dart';
import '../services/supervisor_dashboard_service.dart';
import '../state/supervisor_controller.dart';
import '../theme/app_theme.dart';
import '../theme/app_tokens.dart';
import '../widgets/access_denied_view.dart';
import '../widgets/accessible_action_button.dart';
import '../widgets/data_freshness_banner.dart';
import '../widgets/supervisor_round_card.dart';

enum _RoundFilter { all, lateOrMissed, inProgress, needsReview }

/// Supervisor-only operations dashboard showing assigned rounds, progress,
/// late/missed checkpoints, incident counts, sync freshness, and quick links
/// to the Checkpoint and Schedule editors.
class SupervisorDashboardScreen extends StatefulWidget {
  const SupervisorDashboardScreen({
    super.key,
    required this.controller,
    required this.currentUser,
    required this.isDarkMode,
    required this.onToggleTheme,
    required this.onSwitchRole,
    required this.onOpenCheckpoints,
    required this.onOpenSchedules,
  });

  final SupervisorController controller;
  final Guard currentUser;
  final bool isDarkMode;
  final VoidCallback onToggleTheme;
  final VoidCallback onSwitchRole;
  final VoidCallback onOpenCheckpoints;
  final VoidCallback onOpenSchedules;

  @override
  State<SupervisorDashboardScreen> createState() =>
      _SupervisorDashboardScreenState();
}

class _SupervisorDashboardScreenState extends State<SupervisorDashboardScreen> {
  _RoundFilter _filter = _RoundFilter.all;

  List<SupervisorRoundOverview> _applyFilter(
    List<SupervisorRoundOverview> items,
  ) {
    return switch (_filter) {
      _RoundFilter.all => items,
      _RoundFilter.lateOrMissed => items.where((o) => o.isLateOrMissed).toList(),
      _RoundFilter.inProgress => items
          .where((o) => o.round.status == PatrolRoundStatus.inProgress)
          .toList(),
      _RoundFilter.needsReview => items
          .where((o) => o.round.status == PatrolRoundStatus.submittedMissed)
          .toList(),
    };
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final theme = Theme.of(context);
        final scheme = theme.colorScheme;
        final palette = context.statusColors;
        final authorized =
            PermissionService.canViewSupervisorDashboard(widget.currentUser);

        return Scaffold(
          appBar: AppBar(
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Supervisor Operations', style: theme.textTheme.titleLarge),
                Text(
                  '${widget.currentUser.fullName} Â· ${widget.currentUser.role.label} (Demo Mode)',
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
                onPressed: widget.onSwitchRole,
                tooltip: 'Switch Demo Role (Guard / Supervisor)',
                icon: const Icon(Icons.switch_account_rounded),
              ),
              IconButton(
                onPressed: widget.onToggleTheme,
                tooltip: widget.isDarkMode
                    ? 'Switch to high-contrast light mode'
                    : 'Switch to low-light dark mode',
                icon: Icon(
                  widget.isDarkMode
                      ? Icons.light_mode_rounded
                      : Icons.dark_mode_rounded,
                ),
              ),
            ],
          ),
          body: !authorized
              ? AccessDeniedView(
                  featureName: 'Supervisor Dashboard',
                  currentUser: widget.currentUser,
                  requiredRole: GuardRole.supervisor,
                  onSwitchRole: widget.onSwitchRole,
                )
              : _buildBody(context, theme, scheme, palette),
        );
      },
    );
  }

  Widget _buildBody(
    BuildContext context,
    ThemeData theme,
    ColorScheme scheme,
    StatusPalette palette,
  ) {
    final summary = widget.controller.summary;
    final syncFreshness = widget.controller.syncFreshness;
    final filteredRounds = _applyFilter(widget.controller.roundOverviews);

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(AppTokens.spaceLg),
        children: [
          DataFreshnessBanner(
            isDemoData: widget.controller.isDemoData,
            syncFreshness: syncFreshness,
            lastSyncedAt: widget.controller.lastSyncedAt,
            onSimulateRefresh: widget.controller.markSyncedNowDemo,
            onSimulateStale: widget.controller.simulateStaleSyncDemo,
          ),
          const SizedBox(height: AppTokens.spaceLg),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: AppTokens.spaceMd,
            crossAxisSpacing: AppTokens.spaceMd,
            childAspectRatio: 1.55,
            children: [
              _SummaryCard(
                label: 'ASSIGNED ROUNDS',
                value: '${summary.assignedRoundsCount}',
                detail: '${summary.lateOrMissedRoundsCount} late or missed',
                fg: scheme.onSurface,
                bg: scheme.surface,
                border: scheme.outlineVariant,
                icon: Icons.assignment_outlined,
              ),
              _SummaryCard(
                label: 'LATE / MISSED',
                value: '${summary.missedCheckpointsTotal}',
                detail: 'checkpoints flagged',
                fg: summary.missedCheckpointsTotal > 0
                    ? palette.warningFg
                    : scheme.onSurface,
                bg: summary.missedCheckpointsTotal > 0
                    ? palette.warningBg
                    : scheme.surface,
                border: summary.missedCheckpointsTotal > 0
                    ? palette.warningBorder
                    : scheme.outlineVariant,
                icon: Icons.flag_outlined,
              ),
              _SummaryCard(
                label: 'OPEN INCIDENTS',
                value: '${summary.openIncidentCount}',
                detail: '${summary.criticalOrHighIncidentCount} high/critical',
                fg: summary.criticalOrHighIncidentCount > 0
                    ? palette.criticalFg
                    : scheme.onSurface,
                bg: summary.criticalOrHighIncidentCount > 0
                    ? palette.criticalBg
                    : scheme.surface,
                border: summary.criticalOrHighIncidentCount > 0
                    ? palette.criticalBorder
                    : scheme.outlineVariant,
                icon: Icons.report_problem_outlined,
              ),
              _SummaryCard(
                label: 'UNREAD ALERTS',
                value: '${summary.unreadAlertCount}',
                detail: 'needs attention',
                fg: summary.unreadAlertCount > 0
                    ? palette.infoFg
                    : scheme.onSurface,
                bg: summary.unreadAlertCount > 0
                    ? palette.infoBg
                    : scheme.surface,
                border: summary.unreadAlertCount > 0
                    ? palette.infoBorder
                    : scheme.outlineVariant,
                icon: Icons.notifications_active_outlined,
              ),
            ],
          ),
          const SizedBox(height: AppTokens.spaceLg),
          LayoutBuilder(
            builder: (context, constraints) {
              final checkpointsBtn = AccessibleActionButton(
                label: 'Checkpoint Editor',
                subtitle: '${widget.controller.checkpoints.length} configured',
                icon: Icons.pin_drop_outlined,
                onPressed: widget.onOpenCheckpoints,
              );
              final schedulesBtn = AccessibleActionButton(
                label: 'Schedule Editor',
                subtitle: '${widget.controller.schedules.length} shift rules',
                icon: Icons.calendar_month_outlined,
                onPressed: widget.onOpenSchedules,
              );
              if (constraints.maxWidth < 460) {
                return Column(
                  children: [
                    checkpointsBtn,
                    const SizedBox(height: AppTokens.spaceMd),
                    schedulesBtn,
                  ],
                );
              }
              return Row(
                children: [
                  Expanded(child: checkpointsBtn),
                  const SizedBox(width: AppTokens.spaceMd),
                  Expanded(child: schedulesBtn),
                ],
              );
            },
          ),
          const SizedBox(height: AppTokens.spaceLg),
          Text(
            'PATROL ROUNDS',
            style: theme.textTheme.labelMedium?.copyWith(
              color: scheme.onSurfaceVariant,
              letterSpacing: 0.6,
            ),
          ),
          const SizedBox(height: AppTokens.spaceSm),
          Wrap(
            spacing: AppTokens.spaceSm,
            runSpacing: AppTokens.spaceSm,
            children: [
              ChoiceChip(
                label: const Text('All'),
                selected: _filter == _RoundFilter.all,
                onSelected: (_) => setState(() => _filter = _RoundFilter.all),
              ),
              ChoiceChip(
                label: const Text('Late / Missed'),
                selected: _filter == _RoundFilter.lateOrMissed,
                onSelected: (_) =>
                    setState(() => _filter = _RoundFilter.lateOrMissed),
              ),
              ChoiceChip(
                label: const Text('In Progress'),
                selected: _filter == _RoundFilter.inProgress,
                onSelected: (_) =>
                    setState(() => _filter = _RoundFilter.inProgress),
              ),
              ChoiceChip(
                label: const Text('Needs Review'),
                selected: _filter == _RoundFilter.needsReview,
                onSelected: (_) =>
                    setState(() => _filter = _RoundFilter.needsReview),
              ),
            ],
          ),
          const SizedBox(height: AppTokens.spaceMd),
          if (filteredRounds.isEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(AppTokens.spaceXl),
                child: Text(
                  'No patrol rounds match this filter.',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyLarge,
                ),
              ),
            )
          else
            for (final overview in filteredRounds) ...[
              SupervisorRoundCard(
                overview: overview,
                syncFreshness: syncFreshness,
              ),
              const SizedBox(height: AppTokens.spaceMd),
            ],
        ],
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
    required this.label,
    required this.value,
    required this.detail,
    required this.fg,
    required this.bg,
    required this.border,
    required this.icon,
  });

  final String label;
  final String value;
  final String detail;
  final Color fg;
  final Color bg;
  final Color border;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      color: bg,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTokens.radiusMd),
        side: BorderSide(color: border, width: AppTokens.borderWidth),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppTokens.spaceMd),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Row(
              children: [
                Icon(icon, size: 17, color: fg),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: fg.withValues(alpha: 0.9),
                      fontSize: 11.5,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              value,
              style: AppTheme.tabular(
                theme.textTheme.headlineSmall!.copyWith(
                  color: fg,
                  fontSize: 28,
                ),
              ),
            ),
            Text(
              detail,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: fg.withValues(alpha: 0.9),
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
