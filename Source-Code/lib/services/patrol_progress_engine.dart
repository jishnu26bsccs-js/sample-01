import '../models/checkpoint.dart';
import '../models/enums.dart';
import '../models/expected_checkpoint_window.dart';
import '../models/patrol_round.dart';
import '../models/scan_event.dart';

class CheckpointEvaluation {
  const CheckpointEvaluation({
    required this.checkpoint,
    required this.classification,
    required this.isOutOfOrder,
    required this.repeatScanCount,
    this.window,
    this.latestEvent,
  });

  final Checkpoint checkpoint;
  final ExpectedCheckpointWindow? window;
  final ScanEvent? latestEvent;
  final CheckpointClassification classification;
  final bool isOutOfOrder;
  final int repeatScanCount;
}

class PatrolProgressReport {
  const PatrolProgressReport({
    required this.roundId,
    required this.evaluations,
    required this.requiredTotal,
    required this.requiredCompleted,
    required this.onTimeCount,
    required this.lateCount,
    required this.missedCount,
    required this.approvedExceptionCount,
    required this.outOfOrderCount,
  });

  final String roundId;
  final List<CheckpointEvaluation> evaluations;
  final int requiredTotal;
  final int requiredCompleted;
  final int onTimeCount;
  final int lateCount;
  final int missedCount;
  final int approvedExceptionCount;
  final int outOfOrderCount;

  /// Completion fraction based strictly on required (mandatory) checkpoints.
  double get requiredCompletionFraction =>
      requiredTotal == 0 ? 1.0 : requiredCompleted / requiredTotal;
}

/// Calculates patrol completion strictly from required checkpoints and
/// classifies every checkpoint as on-time, late, missed, approved exception,
/// or pending while tracking out-of-order and repeated scans per round.
class PatrolProgressEngine {
  const PatrolProgressEngine();

  PatrolProgressReport evaluate({
    required PatrolRound round,
    required List<Checkpoint> checkpoints,
    required List<ExpectedCheckpointWindow> expectedWindows,
    required List<ScanEvent> scanEvents,
    DateTime? now,
  }) {
    final currentUtc = (now ?? DateTime.now()).toUtc();
    final orderedCheckpoints = checkpoints
        .where((cp) => cp.siteId == round.siteId && cp.isActive)
        .toList()
      ..sort((a, b) => a.sequenceOrder.compareTo(b.sequenceOrder));

    final windowByCheckpoint = <String, ExpectedCheckpointWindow>{
      for (final w in expectedWindows)
        if (w.roundId == round.id) w.checkpointId: w,
    };

    final eventsByCheckpoint = <String, List<ScanEvent>>{};
    for (final ev in scanEvents) {
      if (ev.roundId != round.id || ev.status == ScanStatus.invalidTag) {
        continue;
      }
      eventsByCheckpoint.putIfAbsent(ev.checkpointId, () => []).add(ev);
    }

    var requiredTotal = 0;
    var requiredCompleted = 0;
    var onTimeCount = 0;
    var lateCount = 0;
    var missedCount = 0;
    var approvedExceptionCount = 0;
    var outOfOrderCount = 0;

    final evaluations = <CheckpointEvaluation>[];

    for (final cp in orderedCheckpoints) {
      final window = windowByCheckpoint[cp.id];
      final cpEvents =
          List<ScanEvent>.from(eventsByCheckpoint[cp.id] ?? const <ScanEvent>[]);
      cpEvents.sort((a, b) => a.occurredAt.compareTo(b.occurredAt));
      final latest = cpEvents.isEmpty ? null : cpEvents.last;
      final isRequired = window?.isMandatory ?? cp.isMandatory;
      final isCancelled =
          window?.isCancelled == true || round.status == PatrolRoundStatus.cancelled;

      if (isRequired && !isCancelled) {
        requiredTotal++;
      }

      final deadlineUtc = window?.deadlineWithGraceUtc ?? round.dueWithGraceUtc;
      CheckpointClassification classification;

      if (window?.isApprovedException == true) {
        classification = CheckpointClassification.approvedException;
        approvedExceptionCount++;
        if (isRequired && !isCancelled) requiredCompleted++;
      } else if (latest != null && latest.status == ScanStatus.scanned) {
        if (latest.occurredAt.isAfter(deadlineUtc)) {
          classification = CheckpointClassification.late;
          lateCount++;
        } else {
          classification = CheckpointClassification.onTime;
          onTimeCount++;
        }
        if (isRequired && !isCancelled) requiredCompleted++;
      } else if (latest != null && latest.status == ScanStatus.skipped) {
        classification = CheckpointClassification.missed;
        missedCount++;
      } else if (!isCancelled &&
          (round.isLockedForGuard || currentUtc.isAfter(deadlineUtc))) {
        classification = CheckpointClassification.missed;
        missedCount++;
      } else {
        classification = CheckpointClassification.pending;
      }

      final isOutOfOrder = cpEvents.any((e) => e.isOutOfOrder);
      if (isOutOfOrder) outOfOrderCount++;

      evaluations.add(
        CheckpointEvaluation(
          checkpoint: cp,
          window: window,
          latestEvent: latest,
          classification: classification,
          isOutOfOrder: isOutOfOrder,
          repeatScanCount: cpEvents.length > 1 ? cpEvents.length - 1 : 0,
        ),
      );
    }

    return PatrolProgressReport(
      roundId: round.id,
      evaluations: evaluations,
      requiredTotal: requiredTotal,
      requiredCompleted: requiredCompleted,
      onTimeCount: onTimeCount,
      lateCount: lateCount,
      missedCount: missedCount,
      approvedExceptionCount: approvedExceptionCount,
      outOfOrderCount: outOfOrderCount,
    );
  }
}
