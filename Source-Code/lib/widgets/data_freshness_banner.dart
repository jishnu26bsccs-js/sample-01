import 'package:material_ui/material_ui.dart';

import '../models/enums.dart';
import '../services/timestamp_formatter.dart';
import '../theme/app_theme.dart';
import '../theme/app_tokens.dart';
import 'status_badge.dart';

/// Clearly distinguishes **Demo Data**, **Current**, and **Stale** sync states
/// alongside the readable 24-hour last synchronisation timestamp.
class DataFreshnessBanner extends StatelessWidget {
  const DataFreshnessBanner({
    super.key,
    required this.isDemoData,
    required this.syncFreshness,
    required this.lastSyncedAt,
    this.onSimulateRefresh,
    this.onSimulateStale,
  });

  final bool isDemoData;
  final DataFreshness syncFreshness;
  final DateTime lastSyncedAt;
  final VoidCallback? onSimulateRefresh;
  final VoidCallback? onSimulateStale;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final palette = context.statusColors;

    final isStale = syncFreshness == DataFreshness.stale;
    final syncBg = isStale ? palette.warningBg : palette.scannedBg;
    final syncFg = isStale ? palette.warningFg : palette.scannedFg;
    final syncBorder = isStale ? palette.warningBorder : palette.scannedBorder;
    final syncIcon = isStale ? Icons.sync_problem_rounded : Icons.sync_rounded;

    final age = TimestampFormatter.formatRelativeAge(lastSyncedAt);
    final exactTime = TimestampFormatter.formatDateTime(lastSyncedAt);

    return Card(
      color: syncBg,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTokens.radiusMd),
        side: BorderSide(color: syncBorder, width: AppTokens.borderWidth),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppTokens.spaceMd),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: AppTokens.spaceSm,
              runSpacing: AppTokens.spaceSm,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                StatusBadge(
                  label: isStale ? 'STALE DATA' : 'CURRENT SYNC',
                  tone: isStale ? StatusTone.warning : StatusTone.scanned,
                  icon: syncIcon,
                  compact: true,
                ),
                if (isDemoData)
                  const StatusBadge(
                    label: 'DEMO DATA',
                    tone: StatusTone.info,
                    icon: Icons.science_outlined,
                    compact: true,
                  ),
              ],
            ),
            const SizedBox(height: AppTokens.spaceSm),
            Text(
              'Last synced: $exactTime ($age)',
              style: AppTheme.tabular(
                theme.textTheme.bodyMedium!.copyWith(
                  color: syncFg,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            if (isDemoData) ...[
              const SizedBox(height: 2),
              Text(
                'Simulated prototype records â€” not live production telemetry.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: syncFg.withValues(alpha: 0.9),
                  fontSize: 13.5,
                ),
              ),
            ],
            if (onSimulateRefresh != null || onSimulateStale != null) ...[
              const SizedBox(height: AppTokens.spaceSm),
              Wrap(
                spacing: AppTokens.spaceSm,
                runSpacing: AppTokens.spaceSm,
                children: [
                  if (onSimulateRefresh != null)
                    TextButton.icon(
                      onPressed: onSimulateRefresh,
                      style: TextButton.styleFrom(
                        foregroundColor: syncFg,
                        backgroundColor: scheme.surface.withValues(alpha: 0.7),
                      ),
                      icon: const Icon(Icons.refresh_rounded, size: 18),
                      label: const Text('Mark Synced'),
                    ),
                  if (onSimulateStale != null && !isStale)
                    TextButton.icon(
                      onPressed: onSimulateStale,
                      style: TextButton.styleFrom(
                        foregroundColor: syncFg,
                        backgroundColor: scheme.surface.withValues(alpha: 0.7),
                      ),
                      icon: const Icon(Icons.history_rounded, size: 18),
                      label: const Text('Preview Stale'),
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
