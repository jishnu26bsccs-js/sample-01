import 'package:material_ui/material_ui.dart';

import '../state/patrol_operations_controller.dart';
import '../theme/app_tokens.dart';
import '../widgets/confirm_action_dialog.dart';
import '../widgets/status_badge.dart';

/// Settings tab controlling accessibility theme, Demo Mode role switcher,
/// configurable grace periods, offline queue state, and security notices.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({
    super.key,
    required this.controller,
    required this.isDarkMode,
    required this.onToggleTheme,
    required this.onOpenCheckpoints,
    required this.onOpenSchedules,
    required this.onOpenAlerts,
  });

  final PatrolOperationsController controller;
  final bool isDarkMode;
  final VoidCallback onToggleTheme;
  final VoidCallback onOpenCheckpoints;
  final VoidCallback onOpenSchedules;
  final VoidCallback onOpenAlerts;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final theme = Theme.of(context);
        final scheme = theme.colorScheme;
        final isSupervisor = controller.isSupervisor;

        return Scaffold(
          appBar: AppBar(
            title: const Text('Settings & Access'),
          ),
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.all(AppTokens.spaceLg),
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(AppTokens.spaceLg),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                'Active Session (Demo Mode)',
                                style: theme.textTheme.titleMedium,
                              ),
                            ),
                            StatusBadge(
                              label: controller.currentUser.role.label,
                              tone: isSupervisor
                                  ? StatusTone.warning
                                  : StatusTone.info,
                              compact: true,
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${controller.currentUser.fullName} Â· ${controller.currentUser.code}\n'
                          'Demo role switching is for prototype review only â€” not production access control.',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: AppTokens.spaceMd),
                        OutlinedButton.icon(
                          onPressed: controller.toggleDemoRole,
                          icon: const Icon(Icons.switch_account_rounded),
                          label: Text(
                            isSupervisor
                                ? 'Switch to Guard View'
                                : 'Switch to Supervisor View',
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: AppTokens.spaceMd),
                Card(
                  child: SwitchListTile(
                    value: isDarkMode,
                    title: const Text('Low-Light Dark Theme'),
                    subtitle: const Text(
                      'Reduces glare during night patrols with high-contrast labels.',
                    ),
                    onChanged: (_) => onToggleTheme(),
                  ),
                ),
                const SizedBox(height: AppTokens.spaceMd),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(AppTokens.spaceLg),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Missed Checkpoint Grace Period',
                          style: theme.textTheme.titleMedium,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Applies to Patrol Scheduler windows & deduplicated missed alerts.',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: AppTokens.spaceSm),
                        Wrap(
                          spacing: AppTokens.spaceSm,
                          children: [5, 10, 15, 20, 30]
                              .map(
                                (min) => ChoiceChip(
                                  label: Text('$min min'),
                                  selected:
                                      controller.gracePeriodMinutes == min,
                                  onSelected: (_) =>
                                      controller.setGracePeriodMinutes(min),
                                ),
                              )
                              .toList(),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: AppTokens.spaceMd),
                Card(
                  child: Column(
                    children: [
                      ListTile(
                        leading: const Icon(Icons.notifications_active_outlined),
                        title: const Text('Missed Checkpoint Alerts'),
                        subtitle: const Text(
                          'Local reminders only Â· deduplicated per round',
                        ),
                        trailing: const Icon(Icons.chevron_right_rounded),
                        onTap: onOpenAlerts,
                      ),
                      const Divider(),
                      ListTile(
                        leading: const Icon(Icons.pin_drop_outlined),
                        title: const Text('Checkpoint Editor'),
                        subtitle: Text(
                          isSupervisor
                              ? 'Supervisor access granted'
                              : 'Restricted to Supervisor role',
                        ),
                        trailing: const Icon(Icons.chevron_right_rounded),
                        onTap: onOpenCheckpoints,
                      ),
                      const Divider(),
                      ListTile(
                        leading: const Icon(Icons.calendar_month_outlined),
                        title: const Text('Shift Schedule Editor'),
                        subtitle: Text(
                          isSupervisor
                              ? 'Supervisor access granted'
                              : 'Restricted to Supervisor role',
                        ),
                        trailing: const Icon(Icons.chevron_right_rounded),
                        onTap: onOpenSchedules,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppTokens.spaceMd),
                OutlinedButton.icon(
                  onPressed: () async {
                    final confirmed = await showConfirmActionDialog(
                      context: context,
                      title: 'Reset Demo Data?',
                      message:
                          'This clears local demo scans, alerts, and incidents added during this session.',
                      confirmLabel: 'Reset Demo',
                      destructive: true,
                    );
                    if (!confirmed || !context.mounted) return;
                    controller.resetDemoData();
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Demo data reset.')),
                    );
                  },
                  icon: const Icon(Icons.restart_alt_rounded),
                  label: const Text('Reset Local Demo Data'),
                ),
                const SizedBox(height: AppTokens.spaceLg),
                Text(
                  'Security Notice: Keep secrets, API keys, and signing credentials '
                  'out of SQLite and Git. Static QR codes are not proof of physical '
                  'presence. Only authorized site or test NFC tags are permitted.',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
