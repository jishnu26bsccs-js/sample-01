import 'package:material_ui/material_ui.dart';

import 'models/enums.dart';
import 'screens/alerts_screen.dart';
import 'screens/checkpoint_editor_screen.dart';
import 'screens/guard_dashboard_screen.dart';
import 'screens/history_screen.dart';
import 'screens/incidents_screen.dart';
import 'screens/scan_checkpoint_screen.dart';
import 'screens/schedule_editor_screen.dart';
import 'screens/settings_screen.dart';
import 'screens/supervisor_dashboard_screen.dart';
import 'services/demo_seed_service.dart';
import 'state/guard_dashboard_controller.dart';
import 'state/patrol_operations_controller.dart';
import 'state/supervisor_controller.dart';
import 'theme/app_theme.dart';

/// Root app shell with role-appropriate Material 3 navigation for:
/// **Patrol**, **Incidents**, **History**, and **Settings**.
///
/// Guards land on the Guard Dashboard (with quick Scan QR/NFC screen).
/// Supervisors land on Supervisor Operations (with direct links to Checkpoint
/// Editor, Shift Schedule Editor, and Missed Checkpoint Alerts).
class PatrolGuardApp extends StatefulWidget {
  const PatrolGuardApp({super.key});

  @override
  State<PatrolGuardApp> createState() => _PatrolGuardAppState();
}

class _PatrolGuardAppState extends State<PatrolGuardApp> {
  late final DemoDataset _seed = DemoSeedService.build();
  late final GuardDashboardController _guardController =
      GuardDashboardController(seed: _seed);
  late final SupervisorController _supervisorController =
      SupervisorController(seed: _seed);
  late final PatrolOperationsController _opsController =
      PatrolOperationsController(seed: _seed);

  int _selectedIndex = 0;

  @override
  void dispose() {
    _guardController.dispose();
    _supervisorController.dispose();
    _opsController.dispose();
    super.dispose();
  }

  void _pushScreen(BuildContext navContext, Widget screen) {
    Navigator.of(navContext).push(
      MaterialPageRoute<void>(builder: (_) => screen),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([_guardController, _opsController]),
      builder: (context, _) {
        final isDark = _guardController.themeMode == ThemeMode.dark;
        final currentUser = _opsController.currentUser;
        final isSupervisor = currentUser.role == GuardRole.supervisor;

        return MaterialApp(
          title: 'PatrolGuard',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          themeMode: _guardController.themeMode,
          home: Builder(
            builder: (homeContext) {
              final openCheckpoints = () => _pushScreen(
                    homeContext,
                    CheckpointEditorScreen(
                      controller: _supervisorController,
                      currentUser: currentUser,
                      isDarkMode: isDark,
                      onToggleTheme: _guardController.toggleThemeMode,
                      onSwitchRole: _opsController.toggleDemoRole,
                    ),
                  );
              final openSchedules = () => _pushScreen(
                    homeContext,
                    ScheduleEditorScreen(
                      controller: _supervisorController,
                      currentUser: currentUser,
                      isDarkMode: isDark,
                      onToggleTheme: _guardController.toggleThemeMode,
                      onSwitchRole: _opsController.toggleDemoRole,
                    ),
                  );
              final openAlerts = () => _pushScreen(
                    homeContext,
                    AlertsScreen(controller: _opsController),
                  );
              final openScanner = () => _pushScreen(
                    homeContext,
                    ScanCheckpointScreen(controller: _opsController),
                  );

              final patrolTab = isSupervisor
                  ? SupervisorDashboardScreen(
                      controller: _supervisorController,
                      currentUser: currentUser,
                      isDarkMode: isDark,
                      onToggleTheme: _guardController.toggleThemeMode,
                      onSwitchRole: _opsController.toggleDemoRole,
                      onOpenCheckpoints: openCheckpoints,
                      onOpenSchedules: openSchedules,
                    )
                  : GuardDashboardScreen(controller: _guardController);

              final pages = [
                patrolTab,
                IncidentsScreen(
                  controller: _opsController,
                  isDarkMode: isDark,
                  onToggleTheme: _guardController.toggleThemeMode,
                  onSwitchRole: _opsController.toggleDemoRole,
                ),
                HistoryScreen(
                  controller: _opsController,
                  isDarkMode: isDark,
                  onToggleTheme: _guardController.toggleThemeMode,
                  onSwitchRole: _opsController.toggleDemoRole,
                ),
                SettingsScreen(
                  controller: _opsController,
                  isDarkMode: isDark,
                  onToggleTheme: _guardController.toggleThemeMode,
                  onOpenCheckpoints: openCheckpoints,
                  onOpenSchedules: openSchedules,
                  onOpenAlerts: openAlerts,
                ),
              ];

              return Scaffold(
                body: IndexedStack(
                  index: _selectedIndex,
                  children: pages,
                ),
                floatingActionButton: !isSupervisor && _selectedIndex == 0
                    ? FloatingActionButton.extended(
                        onPressed: openScanner,
                        icon: const Icon(Icons.qr_code_scanner_rounded),
                        label: const Text('QR / NFC Scan'),
                      )
                    : null,
                bottomNavigationBar: NavigationBar(
                  selectedIndex: _selectedIndex,
                  onDestinationSelected: (index) =>
                      setState(() => _selectedIndex = index),
                  destinations: [
                    NavigationDestination(
                      icon: Icon(
                        isSupervisor
                            ? Icons.dashboard_outlined
                            : Icons.shield_outlined,
                      ),
                      selectedIcon: Icon(
                        isSupervisor
                            ? Icons.dashboard_rounded
                            : Icons.shield_rounded,
                      ),
                      label: 'Patrol',
                    ),
                    const NavigationDestination(
                      icon: Icon(Icons.report_problem_outlined),
                      selectedIcon: Icon(Icons.report_problem_rounded),
                      label: 'Incidents',
                    ),
                    const NavigationDestination(
                      icon: Icon(Icons.history_outlined),
                      selectedIcon: Icon(Icons.history_rounded),
                      label: 'History',
                    ),
                    const NavigationDestination(
                      icon: Icon(Icons.settings_outlined),
                      selectedIcon: Icon(Icons.settings_rounded),
                      label: 'Settings',
                    ),
                  ],
                ),
              );
            },
          ),
        );
      },
    );
  }
}
