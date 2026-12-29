import '../models/checkpoint.dart';
import '../models/enums.dart';
import '../models/expected_checkpoint_window.dart';
import '../models/patrol_round.dart';
import '../models/scan_event.dart';
import 'id_service.dart';
import 'timestamp_formatter.dart';

enum ScanRejectionReason {
  roundLocked,
  unknownCode,
  inactiveCheckpoint,
  wrongSiteOrRound,
  duplicateScan,
}

class ScanValidationOutcome {
  const ScanValidationOutcome.accepted({
    required this.event,
    required this.checkpoint,
    required this.message,
  })  : accepted = true,
        rejectionReason = null;

  const ScanValidationOutcome.rejected({
    required this.rejectionReason,
    required this.message,
    this.checkpoint,
  })  : accepted = false,
        event = null;

  final bool accepted;
  final ScanEvent? event;
  final Checkpoint? checkpoint;
  final ScanRejectionReason? rejectionReason;
  final String message;
}

/// Validates QR / NFC / manual scans against the assigned round, authorized
/// active checkpoints, duplicate rules, time windows, out-of-order rules, and
/// suspicious clock jumps (never silently editing original timestamps).
class ScanValidationService {
  const ScanValidationService({this.idService = const IdService()});

  final IdService idService;

  /// Flags device timestamps more than 5 minutes ahead of reference clock.
  static const Duration futureSkewThreshold = Duration(minutes: 5);

  /// Flags timestamps earlier than the prior event on the same round.
  static const Duration backwardJumpThreshold = Duration(seconds: 30);

  ScanValidationOutcome validateAndBuildEvent({
    required String scannedIdentifier,
    required ScanMethod method,
    required PatrolRound round,
    required String guardId,
    required List<Checkpoint> allCheckpoints,
    required List<ExpectedCheckpointWindow> roundWindows,
    required List<ScanEvent> existingRoundEvents,
    required bool isOffline,
    DateTime? deviceTimestamp,
    DateTime? referenceClock,
    String? note,
  }) {
    if (round.isLockedForGuard) {
      return ScanValidationOutcome.rejected(
        rejectionReason: ScanRejectionReason.roundLocked,
        message: 'Round ${round.code} is ${round.status.label.toLowerCase()} and locked.',
      );
    }

    final normalized = scannedIdentifier.trim().toLowerCase();
    Checkpoint? matched;
    for (final cp in allCheckpoints) {
      final matchesCode = cp.code.trim().toLowerCase() == normalized;
      final matchesQr = cp.qrPayload?.trim().toLowerCase() == normalized;
      final matchesNfc = cp.nfcTagUid?.trim().toLowerCase() == normalized;
      if (matchesCode || matchesQr || matchesNfc) {
        matched = cp;
        break;
      }
    }

    if (matched == null) {
      return ScanValidationOutcome.rejected(
        rejectionReason: ScanRejectionReason.unknownCode,
        message: 'Unrecognized identifier "$scannedIdentifier". Use an authorized site tag.',
      );
    }

    if (!matched.isActive) {
      return ScanValidationOutcome.rejected(
        rejectionReason: ScanRejectionReason.inactiveCheckpoint,
        checkpoint: matched,
        message: 'Checkpoint ${matched.code} (${matched.name}) is inactive.',
      );
    }

    if (matched.siteId != round.siteId) {
      return ScanValidationOutcome.rejected(
        rejectionReason: ScanRejectionReason.wrongSiteOrRound,
        checkpoint: matched,
        message: 'Checkpoint ${matched.code} does not belong to this assigned round.',
      );
    }

    final alreadyScanned = existingRoundEvents.any(
      (e) =>
          e.roundId == round.id &&
          e.checkpointId == matched!.id &&
          e.status == ScanStatus.scanned,
    );
    if (alreadyScanned) {
      return ScanValidationOutcome.rejected(
        rejectionReason: ScanRejectionReason.duplicateScan,
        checkpoint: matched,
        message: 'Duplicate blocked: ${matched.code} was already scanned on ${round.code}.',
      );
    }

    final occurredUtc = (deviceTimestamp ?? DateTime.now()).toUtc();
    final refUtc = (referenceClock ?? occurredUtc).toUtc();

    ExpectedCheckpointWindow? expectedWindow;
    for (final w in roundWindows) {
      if (w.roundId == round.id && w.checkpointId == matched.id) {
        expectedWindow = w;
        break;
      }
    }

    // Time window classification (on-time vs late)
    final deadlineUtc = expectedWindow?.deadlineWithGraceUtc ??
        round.dueWithGraceUtc;
    final classification = occurredUtc.isAfter(deadlineUtc)
        ? CheckpointClassification.late
        : CheckpointClassification.onTime;

    // Out-of-order detection: earlier mandatory checkpoint still unhandled
    final earlierMandatoryPending = allCheckpoints.any((other) {
      if (other.siteId != round.siteId || !other.isActive || !other.isMandatory) {
        return false;
      }
      if (other.sequenceOrder >= matched!.sequenceOrder) return false;
      return !existingRoundEvents.any(
        (ev) =>
            ev.roundId == round.id &&
            ev.checkpointId == other.id &&
            (ev.status == ScanStatus.scanned || ev.status == ScanStatus.skipped),
      );
    });

    // Suspicious clock-change checks (flag ONLY — never rewrite timestamp)
    var clockAnomaly = false;
    final anomalyReasons = <String>[];

    if (occurredUtc.isAfter(refUtc.add(futureSkewThreshold))) {
      clockAnomaly = true;
      anomalyReasons.add('Device clock appears >5 min ahead of reference time.');
    }

    if (round.startedAt != null &&
        occurredUtc.isBefore(round.startedAt!.subtract(backwardJumpThreshold))) {
      clockAnomaly = true;
      anomalyReasons.add('Scan timestamp precedes round start time.');
    }

    for (final prev in existingRoundEvents) {
      if (prev.roundId != round.id) continue;
      if (occurredUtc.isBefore(prev.occurredAt.subtract(backwardJumpThreshold))) {
        clockAnomaly = true;
        anomalyReasons.add('Device clock moved backward relative to prior scan.');
        break;
      }
    }

    final syncState = clockAnomaly
        ? SyncState.flaggedForReview
        : SyncState.localPending;

    final event = ScanEvent(
      id: idService.generateId(),
      roundId: round.id,
      siteId: round.siteId,
      checkpointId: matched.id,
      expectedWindowId: expectedWindow?.id,
      guardId: guardId,
      method: method,
      status: ScanStatus.scanned,
      rawTagValue: scannedIdentifier.trim(),
      note: note?.trim().isEmpty ?? true ? null : note!.trim(),
      occurredAt: occurredUtc,
      localDisplayTime: TimestampFormatter.formatDateTime(occurredUtc),
      syncState: syncState,
      classification: classification,
      isOfflineRecorded: isOffline,
      clockAnomalyFlag: clockAnomaly,
      clockAnomalyReason:
          anomalyReasons.isEmpty ? null : anomalyReasons.join(' '),
      isOutOfOrder: earlierMandatoryPending,
      createdAt: refUtc,
    );

    final flags = <String>[
      classification.label,
      if (earlierMandatoryPending) 'Out-of-Order',
      if (clockAnomaly) 'Clock Flagged',
      if (isOffline) 'Offline Queue',
    ].join(' · ');

    return ScanValidationOutcome.accepted(
      event: event,
      checkpoint: matched,
      message: '${matched.code} accepted ($flags).',
    );
  }
}
