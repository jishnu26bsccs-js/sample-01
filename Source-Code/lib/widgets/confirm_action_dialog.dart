import 'package:material_ui/material_ui.dart';

import '../theme/app_tokens.dart';

/// Reusable high-contrast confirmation dialog for consequential actions
/// (cancelling rounds, resolving alerts, removing evidence, disabling nodes,
/// or resetting local demo data).
Future<bool> showConfirmActionDialog({
  required BuildContext context,
  required String title,
  required String message,
  required String confirmLabel,
  String cancelLabel = 'Cancel',
  bool destructive = false,
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (dialogContext) {
      final theme = Theme.of(dialogContext);
      final palette = dialogContext.statusColors;
      return AlertDialog(
        title: Row(
          children: [
            Icon(
              destructive
                  ? Icons.warning_amber_rounded
                  : Icons.help_outline_rounded,
              color: destructive ? palette.criticalFg : theme.colorScheme.primary,
            ),
            const SizedBox(width: AppTokens.spaceSm),
            Expanded(child: Text(title)),
          ],
        ),
        content: Text(message, style: theme.textTheme.bodyLarge),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(cancelLabel),
          ),
          FilledButton(
            style: destructive
                ? FilledButton.styleFrom(
                    minimumSize: const Size(120, AppTokens.minTouchTarget),
                    backgroundColor: palette.criticalBorder,
                    foregroundColor: Colors.white,
                  )
                : FilledButton.styleFrom(
                    minimumSize: const Size(120, AppTokens.minTouchTarget),
                  ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(confirmLabel),
          ),
        ],
      );
    },
  );
  return result ?? false;
}
