import '../models/alert.dart';
import '../models/checkpoint.dart';
import '../models/enums.dart';
import '../models/incident.dart';
import '../models/patrol_round.dart';
import '../models/scan_event.dart';
import 'id_service.dart';

class CheckpointProgress {
  const CheckpointProgress({
    required this.checkpoint,
    this.latestEvent,
  });

  final Checkpoint checkpoint;
  final ScanEvent? latestEvent;

  bool get isScanned => latestEvent?.status == ScanStatus.scanned;
  bool get isSkipped => latestEvent?.status == ScanStatus.skipped;
  bool get isCompleted => isScanned || isSkipped;
}

class GuardRoundSnapshot {
  const GuardRoundSnapshot({
    required this.items,
    required this.scannedCount,
    required this.skippedCount,
    required this.totalCount,
    this.upcomingCheckpoint,
  });

  final List<CheckpointProgress> items;
  final int scannedCount;
  final int skippedCount;
  final int totalCount;
  final Checkpoint? upcomingCheckpoint;

  int get remainingCount =>
      (totalCount - scannedCount - skippedCount).clamp(0, totalCount);

  double get progressFraction =>
      totalCount == 0 ? 0 : (scannedCount + skippedCount) / totalCount;
}

/// Pure business logic for computing patrol progress, creating immutable
/// scan/exception records, and validating safe manual exceptions.
class GuardDashboardService {
  const GuardDashboardService({this.idService = const IdService()});

  final IdService idService;

  static const int minExceptionNoteLength = 6;

  GuardRoundSnapshot buildSnapshot({
    required List<Checkpoint> checkpoints,
    required List<ScanEvent> scanEvents,
    required String roundId,
  }) {
    final ordered = checkpoints.where((cp) => cp.isActive).toList()
      ..sort((a, b) => a.sequenceOrder.compareTo(b.sequenceOrder));

    final latestByCheckpoint = <String, ScanEvent>{};
    for (final event in scanEvents) {
      if (event.roundId != roundId || event.status == ScanStatus.invalidTag) {
        continue;
      }
      final existing = latestByCheckpoint[event.checkpointId];
      if (existing == null || event.occurredAt.isAfter(existing.occurredAt)) {
        latestByCheckpoint[event.checkpointId] = event;
      }
    }

    var scannedCount = 0;
    var skippedCount = 0;
    Checkpoint? upcoming;
    final items = <CheckpointProgress>[];

    for (final checkpoint in ordered) {
      if (!checkpoint.isActive) continue;
      final latest = latestByCheckpoint[checkpoint.id];
      if (latest?.status == ScanStatus.scanned) {
        scannedCount++;
      } else if (latest?.status == ScanStatus.skipped) {
        skippedCount++;
      } else {
        upcoming ??= checkpoint;
      }
      items.add(CheckpointProgress(checkpoint: checkpoint, latestEvent: latest));
    }

    return GuardRoundSnapshot(
      items: items,
      scannedCount: scannedCount,
      skippedCount: skippedCount,
      totalCount: items.length,
      upcomingCheckpoint: upcoming,
    );
  }

  /// Returns an error message if a manual exception is unsafe/incomplete,
  /// or `null` when valid.
  String? validateManualException({
    required ManualExceptionReason? reason,
    required String note,
    required bool supervisorReviewAcknowledged,
  }) {
    if (reason == null) {
      return 'Select a reason for the manual exception.';
    }
    if (note.trim().length < minExceptionNoteLength) {
      return 'Enter at least $minExceptionNoteLength characters explaining what happened.';
    }
    if (!supervisorReviewAcknowledged) {
      return 'Confirm that this exception will be logged for Supervisor review.';
    }
    return null;
  }

  ScanEvent createScanEvent({
    required PatrolRound round,
    required Checkpoint checkpoint,
    required String guardId,
    required ScanMethod method,
    required ScanStatus status,
    String? rawTagValue,
    String? note,
    DateTime? now,
  }) {
    final ts = (now ?? DateTime.now()).toUtc();
    return ScanEvent(
      id: idService.generateId(),
      roundId: round.id,
      siteId: round.siteId,
      checkpointId: checkpoint.id,
      guardId: guardId,
      method: method,
      status: status,
      rawTagValue: rawTagValue,
      note: note?.trim().isEmpty ?? true ? null : note!.trim(),
      occurredAt: ts,
      createdAt: ts,
    );
  }

  Alert createExceptionAlert({
    required PatrolRound round,
    required Checkpoint checkpoint,
    required int sequence,
    required bool skipped,
    required ManualExceptionReason reason,
    DateTime? now,
  }) {
    final ts = (now ?? DateTime.now()).toUtc();
    return Alert(
      id: idService.generateId(),
      code: idService.generateCode('ALT', sequence, date: ts),
      type: AlertType.missedCheckpoint,
      severity: skipped ? AlertSeverity.warning : AlertSeverity.info,
      siteId: round.siteId,
      roundId: round.id,
      checkpointId: checkpoint.id,
      targetGuardId: round.assignedByGuardId,
      message: skipped
          ? '${checkpoint.code} (${checkpoint.name}) skipped: ${reason.label}.'
          : '${checkpoint.code} (${checkpoint.name}) verified manually: ${reason.label}.',
      status: AlertStatus.unread,
      createdAt: ts,
      updatedAt: ts,
    );
  }

  Incident createIncident({
    required PatrolRound round,
    required String guardId,
    required int sequence,
    required IncidentCategory category,
    required IncidentSeverity severity,
    required String description,
    String? checkpointId,
    DateTime? now,
  }) {
    final ts = (now ?? DateTime.now()).toUtc();
    return Incident(
      id: idService.generateId(),
      code: idService.generateCode('INC', sequence, date: ts),
      roundId: round.id,
      siteId: round.siteId,
      checkpointId: checkpointId,
      reportedByGuardId: guardId,
      category: category,
      severity: severity,
      description: description.trim(),
      status: IncidentStatus.open,
      occurredAt: ts,
      createdAt: ts,
      updatedAt: ts,
    );
  }

  Alert? maybeCreateIncidentAlert({
    required Incident incident,
    required PatrolRound round,
    required int sequence,
    DateTime? now,
  }) {
    if (incident.severity != IncidentSeverity.high &&
        incident.severity != IncidentSeverity.critical) {
      return null;
    }
    final ts = (now ?? DateTime.now()).toUtc();
    return Alert(
      id: idService.generateId(),
      code: idService.generateCode('ALT', sequence, date: ts),
      type: AlertType.criticalIncident,
      severity: incident.severity == IncidentSeverity.critical
          ? AlertSeverity.critical
          : AlertSeverity.warning,
      siteId: incident.siteId,
      roundId: round.id,
      checkpointId: incident.checkpointId,
      incidentId: incident.id,
      targetGuardId: round.assignedByGuardId,
      message:
          '${incident.severity.label} ${incident.category.label}: ${incident.description}',
      status: AlertStatus.unread,
      createdAt: ts,
      updatedAt: ts,
    );
  }
}
