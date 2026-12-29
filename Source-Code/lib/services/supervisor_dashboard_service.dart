import '../models/alert.dart';
import '../models/checkpoint.dart';
import '../models/enums.dart';
import '../models/guard.dart';
import '../models/incident.dart';
import '../models/patrol_round.dart';
import '../models/scan_event.dart';
import '../models/site.dart';

class SupervisorRoundOverview {
  const SupervisorRoundOverview({
    required this.round,
    required this.siteName,
    required this.guardName,
    required this.guardCode,
    required this.scannedCount,
    required this.skippedCount,
    required this.missedCount,
    required this.totalCount,
    required this.incidentCount,
    required this.isOverdue,
    required this.isLateOrMissed,
  });

  final PatrolRound round;
  final String siteName;
  final String guardName;
  final String guardCode;
  final int scannedCount;
  final int skippedCount;
  final int missedCount;
  final int totalCount;
  final int incidentCount;
  final bool isOverdue;
  final bool isLateOrMissed;

  double get progressFraction =>
      totalCount == 0 ? 0 : (scannedCount + skippedCount) / totalCount;
}

class SupervisorSummaryMetrics {
  const SupervisorSummaryMetrics({
    required this.assignedRoundsCount,
    required this.lateOrMissedRoundsCount,
    required this.missedCheckpointsTotal,
    required this.openIncidentCount,
    required this.criticalOrHighIncidentCount,
    required this.unreadAlertCount,
  });

  final int assignedRoundsCount;
  final int lateOrMissedRoundsCount;
  final int missedCheckpointsTotal;
  final int openIncidentCount;
  final int criticalOrHighIncidentCount;
  final int unreadAlertCount;
}

/// Computes Supervisor dashboard overviews, missed/late flags, incident counts,
/// and sync freshness status.
class SupervisorDashboardService {
  const SupervisorDashboardService();

  static const Duration staleThreshold = Duration(minutes: 15);

  DataFreshness computeSyncFreshness({
    required DateTime lastSyncedAt,
    DateTime? now,
  }) {
    final age = (now ?? DateTime.now()).difference(lastSyncedAt);
    return age > staleThreshold ? DataFreshness.stale : DataFreshness.current;
  }

  List<SupervisorRoundOverview> buildOverviews({
    required List<PatrolRound> rounds,
    required List<Site> sites,
    required List<Guard> guards,
    required List<Checkpoint> checkpoints,
    required List<ScanEvent> scanEvents,
    required List<Incident> incidents,
    DateTime? now,
  }) {
    final current = now ?? DateTime.now();
    final siteMap = {for (final s in sites) s.id: s};
    final guardMap = {for (final g in guards) g.id: g};

    return rounds.map((round) {
      final siteCheckpoints = checkpoints
          .where((cp) => cp.siteId == round.siteId && cp.isActive)
          .toList();
      final totalCount = siteCheckpoints.length;

      final latestByCheckpoint = <String, ScanEvent>{};
      for (final event in scanEvents) {
        if (event.roundId != round.id || event.status == ScanStatus.invalidTag) {
          continue;
        }
        final existing = latestByCheckpoint[event.checkpointId];
        if (existing == null || event.occurredAt.isAfter(existing.occurredAt)) {
          latestByCheckpoint[event.checkpointId] = event;
        }
      }

      var scannedCount = 0;
      var skippedCount = 0;
      for (final cp in siteCheckpoints) {
        final ev = latestByCheckpoint[cp.id];
        if (ev?.status == ScanStatus.scanned) {
          scannedCount++;
        } else if (ev?.status == ScanStatus.skipped) {
          skippedCount++;
        }
      }

      final unhandledCount = (totalCount - scannedCount - skippedCount).clamp(0, totalCount);
      final isOverdue = !round.isLockedForGuard && current.isAfter(round.dueAt);
      final missedCount = (round.isLockedForGuard || isOverdue)
          ? unhandledCount + skippedCount
          : skippedCount;
      final isLateOrMissed = isOverdue ||
          missedCount > 0 ||
          round.status == PatrolRoundStatus.submittedMissed;

      final incidentCount = incidents
          .where((inc) => inc.roundId == round.id && inc.status != IncidentStatus.closed)
          .length;

      final site = siteMap[round.siteId];
      final guard = guardMap[round.assignedGuardId];

      return SupervisorRoundOverview(
        round: round,
        siteName: site?.name ?? 'Unknown Site',
        guardName: guard?.fullName ?? 'Unassigned',
        guardCode: guard?.code ?? '—',
        scannedCount: scannedCount,
        skippedCount: skippedCount,
        missedCount: missedCount,
        totalCount: totalCount,
        incidentCount: incidentCount,
        isOverdue: isOverdue,
        isLateOrMissed: isLateOrMissed,
      );
    }).toList();
  }

  SupervisorSummaryMetrics buildSummary({
    required List<SupervisorRoundOverview> overviews,
    required List<Incident> incidents,
    required List<Alert> alerts,
  }) {
    final openIncidents =
        incidents.where((inc) => inc.status != IncidentStatus.closed).toList();
    final criticalOrHigh = openIncidents
        .where((inc) =>
            inc.severity == IncidentSeverity.high ||
            inc.severity == IncidentSeverity.critical)
        .length;

    return SupervisorSummaryMetrics(
      assignedRoundsCount: overviews.length,
      lateOrMissedRoundsCount:
          overviews.where((o) => o.isLateOrMissed).length,
      missedCheckpointsTotal:
          overviews.fold<int>(0, (sum, o) => sum + o.missedCount),
      openIncidentCount: openIncidents.length,
      criticalOrHighIncidentCount: criticalOrHigh,
      unreadAlertCount:
          alerts.where((a) => a.status == AlertStatus.unread).length,
    );
  }
}
