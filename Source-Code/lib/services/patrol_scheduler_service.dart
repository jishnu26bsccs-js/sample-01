import '../models/checkpoint.dart';
import '../models/enums.dart';
import '../models/expected_checkpoint_window.dart';
import '../models/guard.dart';
import '../models/patrol_round.dart';
import '../models/shift_schedule.dart';
import 'id_service.dart';
import 'permission_service.dart';

class GeneratedRoundBundle {
  const GeneratedRoundBundle({
    required this.round,
    required this.expectedWindows,
  });

  final PatrolRound round;
  final List<ExpectedCheckpointWindow> expectedWindows;
}

/// Generates individual [PatrolRound] instances and expected checkpoint windows
/// from recurring [ShiftSchedule] plans, handling overnight shifts, grace
/// periods, cancellations, and supervisor-approved exceptions.
class PatrolSchedulerService {
  const PatrolSchedulerService({this.idService = const IdService()});

  final IdService idService;

  /// Generates all round instances for [schedule] starting on [serviceDate].
  /// Automatically rolls past midnight when [ShiftSchedule.isOvernight] is true.
  List<GeneratedRoundBundle> generateRoundsForDate({
    required ShiftSchedule schedule,
    required List<Checkpoint> siteCheckpoints,
    required DateTime serviceDate,
    required String supervisorGuardId,
    int gracePeriodMinutes = 10,
    int startingSequence = 1,
  }) {
    if (!schedule.isActive) return const [];
    if (!schedule.daysOfWeek.contains(serviceDate.weekday)) {
      return const [];
    }

    final activeCheckpoints = siteCheckpoints
        .where((cp) => cp.siteId == schedule.siteId && cp.isActive)
        .toList()
      ..sort((a, b) => a.sequenceOrder.compareTo(b.sequenceOrder));
    if (activeCheckpoints.isEmpty) return const [];

    final shiftStartLocal = DateTime(
      serviceDate.year,
      serviceDate.month,
      serviceDate.day,
      schedule.startMinutes ~/ 60,
      schedule.startMinutes % 60,
    );
    final shiftEndDay = schedule.isOvernight
        ? shiftStartLocal.add(const Duration(days: 1))
        : shiftStartLocal;
    final shiftEndLocal = DateTime(
      shiftEndDay.year,
      shiftEndDay.month,
      shiftEndDay.day,
      schedule.endMinutes ~/ 60,
      schedule.endMinutes % 60,
    );

    final interval = Duration(minutes: schedule.roundIntervalMinutes);
    final bundles = <GeneratedRoundBundle>[];
    var cursor = shiftStartLocal;
    var seq = startingSequence;
    final nowUtc = DateTime.now().toUtc();

    while (cursor.isBefore(shiftEndLocal)) {
      final candidateEnd = cursor.add(interval);
      final roundEndLocal =
          candidateEnd.isAfter(shiftEndLocal) ? shiftEndLocal : candidateEnd;
      final roundStartUtc = cursor.toUtc();
      final roundEndUtc = roundEndLocal.toUtc();

      final roundId = idService.generateId();
      final round = PatrolRound(
        id: roundId,
        code: idService.generateCode('RND', seq, date: roundStartUtc),
        siteId: schedule.siteId,
        assignedGuardId: schedule.assignedGuardId,
        assignedByGuardId: supervisorGuardId,
        scheduleId: schedule.id,
        dueAt: roundEndUtc,
        gracePeriodMinutes: gracePeriodMinutes,
        status: PatrolRoundStatus.assigned,
        createdAt: nowUtc,
        updatedAt: nowUtc,
      );

      final roundSpanSeconds =
          roundEndUtc.difference(roundStartUtc).inSeconds.clamp(60, 86400);
      final perCheckpointSeconds =
          (roundSpanSeconds / activeCheckpoints.length).floor().clamp(60, 86400);

      final windows = <ExpectedCheckpointWindow>[];
      for (var i = 0; i < activeCheckpoints.length; i++) {
        final cp = activeCheckpoints[i];
        final winStart =
            roundStartUtc.add(Duration(seconds: perCheckpointSeconds * i));
        final rawWinEnd = (i == activeCheckpoints.length - 1)
            ? roundEndUtc
            : roundStartUtc.add(Duration(seconds: perCheckpointSeconds * (i + 1)));

        windows.add(
          ExpectedCheckpointWindow(
            id: idService.generateId(),
            roundId: roundId,
            checkpointId: cp.id,
            sequenceOrder: cp.sequenceOrder,
            expectedStartUtc: winStart,
            expectedEndUtc: rawWinEnd,
            graceMinutes: gracePeriodMinutes,
            isMandatory: cp.isMandatory,
            createdAt: nowUtc,
            updatedAt: nowUtc,
          ),
        );
      }

      bundles.add(GeneratedRoundBundle(round: round, expectedWindows: windows));
      cursor = roundEndLocal;
      seq++;
    }

    return bundles;
  }

  /// Cancels a round with audit metadata (Supervisor-only).
  PatrolRound cancelRound({
    required PatrolRound round,
    required Guard actor,
    required String reason,
    DateTime? now,
  }) {
    if (!PermissionService.canAssignPatrols(actor)) {
      throw StateError(
        PermissionService.denialMessage(
          action: 'cancel patrol rounds',
          requiredRole: GuardRole.supervisor,
          user: actor,
        ),
      );
    }
    if (reason.trim().length < 5) {
      throw ArgumentError('Cancellation reason must be at least 5 characters.');
    }
    final ts = (now ?? DateTime.now()).toUtc();
    return round.copyWith(
      status: PatrolRoundStatus.cancelled,
      cancelledAt: ts,
      cancelledByGuardId: actor.id,
      cancellationReason: reason.trim(),
      updatedAt: ts,
    );
  }

  /// Marks an expected checkpoint window as a Supervisor-approved exception so
  /// it does not trigger a missed-checkpoint alert or fail round completion.
  ExpectedCheckpointWindow approveCheckpointException({
    required ExpectedCheckpointWindow window,
    required Guard actor,
    required String note,
    DateTime? now,
  }) {
    if (!PermissionService.canReviewMissedCheckpoints(actor)) {
      throw StateError(
        PermissionService.denialMessage(
          action: 'approve checkpoint exceptions',
          requiredRole: GuardRole.supervisor,
          user: actor,
        ),
      );
    }
    if (note.trim().length < 5) {
      throw ArgumentError('Exception approval note must be at least 5 characters.');
    }
    return window.copyWith(
      isApprovedException: true,
      exceptionNote: note.trim(),
      approvedByGuardId: actor.id,
      updatedAt: (now ?? DateTime.now()).toUtc(),
    );
  }
}
