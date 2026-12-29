import '../models/alert.dart';
import '../models/checkpoint.dart';
import '../models/enums.dart';
import '../models/expected_checkpoint_window.dart';
import '../models/guard.dart';
import '../models/patrol_round.dart';
import '../models/scan_event.dart';
import 'id_service.dart';
import 'patrol_progress_engine.dart';
import 'permission_service.dart';

/// Evaluates checkpoint deadlines with configurable grace periods and emits
/// **at most one alert per missed checkpoint per round** (deduplicated via
/// deterministic `dedupeKey`).
///
/// Delivery transparency: generated alerts use
/// [AlertDeliveryChannel.localReminder] for on-device reminders; remote
/// real-time push requires a backend/relay service (not used in prototype).
class MissedCheckpointAlertService {
  const MissedCheckpointAlertService({
    this.idService = const IdService(),
    this.progressEngine = const PatrolProgressEngine(),
  });

  final IdService idService;
  final PatrolProgressEngine progressEngine;

  static String missedDedupeKey(String roundId, String checkpointId) =>
      'missed:$roundId:$checkpointId';

  List<Alert> evaluateNewMissedAlerts({
    required List<PatrolRound> rounds,
    required List<Checkpoint> checkpoints,
    required List<ExpectedCheckpointWindow> expectedWindows,
    required List<ScanEvent> scanEvents,
    required List<Alert> existingAlerts,
    required int startingSequence,
    int? overrideGraceMinutes,
    DateTime? now,
  }) {
    final currentUtc = (now ?? DateTime.now()).toUtc();
    final existingKeys = <String>{
      for (final alert in existingAlerts)
        if (alert.dedupeKey != null) alert.dedupeKey!,
    };

    final created = <Alert>[];
    var seq = startingSequence;

    for (final round in rounds) {
      if (round.status == PatrolRoundStatus.cancelled) continue;

      final adjustedWindows = overrideGraceMinutes == null
          ? expectedWindows
          : expectedWindows
              .map((w) => w.roundId == round.id
                  ? w.copyWith(graceMinutes: overrideGraceMinutes)
                  : w)
              .toList();

      final report = progressEngine.evaluate(
        round: round,
        checkpoints: checkpoints,
        expectedWindows: adjustedWindows,
        scanEvents: scanEvents,
        now: currentUtc,
      );

      for (final eval in report.evaluations) {
        if (eval.classification != CheckpointClassification.missed) continue;
        final key = missedDedupeKey(round.id, eval.checkpoint.id);
        if (existingKeys.contains(key)) continue;

        existingKeys.add(key);
        created.add(
          Alert(
            id: idService.generateId(),
            code: idService.generateCode('ALT', seq++, date: currentUtc),
            type: AlertType.missedCheckpoint,
            severity: eval.checkpoint.isMandatory
                ? AlertSeverity.warning
                : AlertSeverity.info,
            siteId: round.siteId,
            roundId: round.id,
            checkpointId: eval.checkpoint.id,
            targetGuardId: round.assignedByGuardId,
            message:
                '${eval.checkpoint.code} (${eval.checkpoint.name}) missed on ${round.code} '
                'past grace period (${eval.window?.graceMinutes ?? round.gracePeriodMinutes} min).',
            status: AlertStatus.unread,
            dedupeKey: key,
            deliveryChannel: AlertDeliveryChannel.localReminder,
            createdAt: currentUtc,
            updatedAt: currentUtc,
          ),
        );
      }
    }

    return created;
  }

  Alert acknowledgeAlert({
    required Alert alert,
    required Guard actor,
    DateTime? now,
  }) {
    if (!PermissionService.canReviewMissedCheckpoints(actor)) {
      throw StateError(
        PermissionService.denialMessage(
          action: 'acknowledge missed checkpoint alerts',
          requiredRole: GuardRole.supervisor,
          user: actor,
        ),
      );
    }
    final ts = (now ?? DateTime.now()).toUtc();
    return alert.copyWith(
      status: AlertStatus.acknowledged,
      acknowledgedByGuardId: actor.id,
      acknowledgedAt: ts,
      updatedAt: ts,
    );
  }

  Alert resolveAlert({
    required Alert alert,
    required Guard actor,
    required ReviewDisposition disposition,
    required String reviewNote,
    DateTime? now,
  }) {
    if (!PermissionService.canReviewMissedCheckpoints(actor)) {
      throw StateError(
        PermissionService.denialMessage(
          action: 'resolve missed checkpoint alerts',
          requiredRole: GuardRole.supervisor,
          user: actor,
        ),
      );
    }
    if (reviewNote.trim().length < 4) {
      throw ArgumentError('Add a brief review note before resolving.');
    }
    final ts = (now ?? DateTime.now()).toUtc();
    return alert.copyWith(
      status: AlertStatus.resolved,
      disposition: disposition,
      acknowledgedByGuardId: alert.acknowledgedByGuardId ?? actor.id,
      acknowledgedAt: alert.acknowledgedAt ?? ts,
      resolvedByGuardId: actor.id,
      resolvedAt: ts,
      reviewNote: reviewNote.trim(),
      updatedAt: ts,
    );
  }
}
