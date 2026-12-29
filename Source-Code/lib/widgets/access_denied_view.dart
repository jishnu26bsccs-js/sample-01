import 'package:material_ui/material_ui.dart';

import '../models/enums.dart';
import '../models/guard.dart';
import '../theme/app_tokens.dart';
import 'status_badge.dart';

/// Explicit permission gate shown when a non-Supervisor tries to open a
/// Supervisor-only dashboard or editor screen.
class AccessDeniedView extends StatelessWidget {
  const AccessDeniedView({
    super.key,
    required this.featureName,
    required this.currentUser,
    required this.requiredRole,
    this.onSwitchRole,
  });

  final String featureName;
  final Guard currentUser;
  final GuardRole requiredRole;
  final VoidCallback? onSwitchRole;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = context.statusColors;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppTokens.spaceXl),
        child: Card(
          color: palette.criticalBg,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppTokens.radiusLg),
            side: BorderSide(
              color: palette.criticalBorder,
              width: AppTokens.borderWidth,
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.all(AppTokens.spaceXl),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.lock_outline_rounded,
                  size: 48,
                  color: palette.criticalFg,
                ),
                const SizedBox(height: AppTokens.spaceMd),
                StatusBadge(
                  label: '${requiredRole.label} Only',
                  tone: StatusTone.critical,
                  icon: Icons.admin_panel_settings_outlined,
                ),
                const SizedBox(height: AppTokens.spaceMd),
                Text(
                  '$featureName Restricted',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleLarge?.copyWith(
                    color: palette.criticalFg,
                  ),
                ),
                const SizedBox(height: AppTokens.spaceSm),
                Text(
                  'Signed in as ${currentUser.fullName} (${currentUser.code}, '
                  '${currentUser.role.label}). Only authorized ${requiredRole.label} '
                  'accounts can view or modify this area.',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: palette.criticalFg,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                if (onSwitchRole != null) ...[
                  const SizedBox(height: AppTokens.spaceLg),
                  FilledButton.icon(
                    onPressed: onSwitchRole,
                    icon: const Icon(Icons.switch_account_rounded),
                    label: Text('SWITCH TO ${requiredRole.label.toUpperCase()} (DEMO)'),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
