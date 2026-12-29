import 'package:material_ui/material_ui.dart';

import '../models/enums.dart';
import '../theme/app_tokens.dart';

/// Prominent offline-first status banner showing where patrol data is saved.
class OfflineStatusBar extends StatelessWidget {
  const OfflineStatusBar({
    super.key,
    required this.status,
    required this.pendingCount,
    this.onTap,
  });

  final ConnectivityStatus status;
  final int pendingCount;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.statusColors;
    final (fg, bg, border, icon, title, subtitle) = switch (status) {
      ConnectivityStatus.offline => (
          palette.warningFg,
          palette.warningBg,
          palette.warningBorder,
          Icons.cloud_off_rounded,
          'OFFLINE MODE',
          pendingCount > 0
              ? 'Saving locally Â· $pendingCount item${pendingCount == 1 ? '' : 's'} queued'
              : 'All scans and incidents save safely on this device',
        ),
      ConnectivityStatus.syncPending => (
          palette.infoFg,
          palette.infoBg,
          palette.infoBorder,
          Icons.sync_rounded,
          'SYNC PENDING',
          '$pendingCount local item${pendingCount == 1 ? '' : 's'} waiting to upload',
        ),
      ConnectivityStatus.online => (
          palette.scannedFg,
          palette.scannedBg,
          palette.scannedBorder,
          Icons.cloud_done_rounded,
          'ONLINE & SAVED',
          'Device is synced and ready for patrol',
        ),
    };

    return Semantics(
      button: onTap != null,
      label: '$title. $subtitle',
      child: Material(
        color: bg,
        borderRadius: BorderRadius.circular(AppTokens.radiusMd),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppTokens.radiusMd),
          child: Container(
            constraints:
                const BoxConstraints(minHeight: AppTokens.minTouchTarget),
            padding: const EdgeInsets.symmetric(
              horizontal: AppTokens.spaceMd,
              vertical: AppTokens.spaceSm,
            ),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppTokens.radiusMd),
              border: Border.all(color: border, width: AppTokens.borderWidth),
            ),
            child: Row(
              children: [
                Icon(icon, color: fg, size: 22),
                const SizedBox(width: AppTokens.spaceMd),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        title,
                        style: Theme.of(context).textTheme.labelMedium?.copyWith(
                              color: fg,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.4,
                            ),
                      ),
                      Text(
                        subtitle,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color: fg,
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                            ),
                      ),
                    ],
                  ),
                ),
                if (onTap != null)
                  Icon(Icons.chevron_right_rounded, color: fg, size: 22),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
