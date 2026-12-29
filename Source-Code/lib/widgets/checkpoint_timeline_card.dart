import 'package:material_ui/material_ui.dart';

import '../models/checkpoint.dart';
import '../models/enums.dart';
import '../services/guard_dashboard_service.dart';
import '../services/timestamp_formatter.dart';
import '../theme/app_theme.dart';
import '../theme/app_tokens.dart';
import 'status_badge.dart';

/// Compact, high-contrast route checklist showing each checkpoint's status
/// and readable 24-hour scan timestamp.
class CheckpointTimelineCard extends StatelessWidget {
  const CheckpointTimelineCard({
    super.key,
    required this.snapshot,
    this.onCheckpointTap,
  });

  final GuardRoundSnapshot snapshot;
  final ValueChanged<Checkpoint>? onCheckpointTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppTokens.spaceLg,
              AppTokens.spaceLg,
              AppTokens.spaceLg,
              AppTokens.spaceSm,
            ),
            child: Row(
              children: [
                Text(
                  'ROUTE CHECKPOINTS',
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                    letterSpacing: 0.6,
                  ),
                ),
                const Spacer(),
                Text(
                  '${snapshot.scannedCount}/${snapshot.totalCount} scanned',
                  style: AppTheme.tabular(
                    theme.textTheme.labelMedium!.copyWith(
                      color: scheme.onSurface,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const Divider(),
          for (var i = 0; i < snapshot.items.length; i++) ...[
            _CheckpointRow(
              item: snapshot.items[i],
              isUpcoming:
                  snapshot.upcomingCheckpoint?.id ==
                  snapshot.items[i].checkpoint.id,
              onTap: onCheckpointTap != null
                  ? () => onCheckpointTap!(snapshot.items[i].checkpoint)
                  : null,
            ),
            if (i < snapshot.items.length - 1) const Divider(),
          ],
        ],
      ),
    );
  }
}

class _CheckpointRow extends StatelessWidget {
  const _CheckpointRow({
    required this.item,
    required this.isUpcoming,
    this.onTap,
  });

  final CheckpointProgress item;
  final bool isUpcoming;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final palette = context.statusColors;

    final event = item.latestEvent;
    final (badgeLabel, tone, icon) = switch (event?.status) {
      ScanStatus.scanned when event?.method == ScanMethod.manual => (
          'Manual',
          StatusTone.warning,
          Icons.edit_note_rounded,
        ),
      ScanStatus.scanned => (
          'Scanned',
          StatusTone.scanned,
          Icons.check_circle_rounded,
        ),
      ScanStatus.skipped => (
          'Skipped',
          StatusTone.critical,
          Icons.flag_rounded,
        ),
      _ when isUpcoming => (
          'Next',
          StatusTone.info,
          Icons.my_location_rounded,
        ),
      _ => (
          'Pending',
          StatusTone.neutral,
          Icons.radio_button_unchecked_rounded,
        ),
    };

    final metaLine = event != null
        ? '${TimestampFormatter.formatTime24(event.occurredAt)} Â· ${event.method.label}'
        : item.checkpoint.code;

    return InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 60),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppTokens.spaceLg,
            vertical: AppTokens.spaceMd,
          ),
          child: Row(
            children: [
              CircleAvatar(
                radius: 17,
                backgroundColor: isUpcoming
                    ? scheme.primaryContainer
                    : item.isScanned
                        ? palette.scannedBg
                        : scheme.surfaceContainerHigh,
                foregroundColor: isUpcoming
                    ? scheme.onPrimaryContainer
                    : item.isScanned
                        ? palette.scannedFg
                        : scheme.onSurface,
                child: Text(
                  '${item.checkpoint.sequenceOrder}',
                  style: AppTheme.tabular(
                    theme.textTheme.labelMedium!.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: AppTokens.spaceMd),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.checkpoint.name,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      metaLine,
                      style: AppTheme.tabular(
                        theme.textTheme.bodyMedium!.copyWith(
                          color: scheme.onSurfaceVariant,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppTokens.spaceSm),
              StatusBadge(
                label: badgeLabel,
                tone: tone,
                icon: icon,
                compact: true,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
