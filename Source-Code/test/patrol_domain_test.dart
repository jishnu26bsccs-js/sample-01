import 'package:flutter_test/flutter_test.dart';
import 'package:patrol_guard/models/enums.dart';
import 'package:patrol_guard/services/demo_seed_service.dart';
import 'package:patrol_guard/services/missed_checkpoint_alert_service.dart';
import 'package:patrol_guard/services/patrol_progress_engine.dart';
import 'package:patrol_guard/services/patrol_scheduler_service.dart';
import 'package:patrol_guard/services/scan_validation_service.dart';

void main() {
  test('Overnight shift scheduler generates expected checkpoint windows', () {
    final seed = DemoSeedService.build();
    const scheduler = PatrolSchedulerService();
    final overnightSchedule = seed.shiftSchedules.firstWhere((s) => s.isOvernight);

    final bundles = scheduler.generateRoundsForDate(
      schedule: overnightSchedule,
      siteCheckpoints: seed.checkpoints,
      serviceDate: DateTime(2026, 12, 24), // Thursday
      supervisorGuardId: seed.supervisor.id,
      gracePeriodMinutes: 15,
    );

    expect(bundles, isNotEmpty);
    expect(bundles.first.expectedWindows, isNotEmpty);
    expect(bundles.last.round.dueAt.isAfter(bundles.first.round.dueAt), isTrue);
  });

  test('Scan validation rejects unknown codes and duplicates, flags clock jump', () {
    final seed = DemoSeedService.build();
    const validator = ScanValidationService();
    final round = seed.rounds.first;

    final unknown = validator.validateAndBuildEvent(
      scannedIdentifier: 'QR:UNKNOWN',
      method: ScanMethod.qr,
      round: round,
      guardId: seed.activeGuard.id,
      allCheckpoints: seed.checkpoints,
      roundWindows: const [],
      existingRoundEvents: seed.scanEvents,
      isOffline: true,
    );
    expect(unknown.accepted, isFalse);
    expect(unknown.rejectionReason, ScanRejectionReason.unknownCode);

    final duplicate = validator.validateAndBuildEvent(
      scannedIdentifier: seed.checkpoints.first.qrPayload!,
      method: ScanMethod.qr,
      round: round,
      guardId: seed.activeGuard.id,
      allCheckpoints: seed.checkpoints,
      roundWindows: const [],
      existingRoundEvents: seed.scanEvents,
      isOffline: true,
    );
    expect(duplicate.accepted, isFalse);
    expect(duplicate.rejectionReason, ScanRejectionReason.duplicateScan);

    final anomaly = validator.validateAndBuildEvent(
      scannedIdentifier: seed.checkpoints[2].qrPayload!,
      method: ScanMethod.qr,
      round: round,
      guardId: seed.activeGuard.id,
      allCheckpoints: seed.checkpoints,
      roundWindows: const [],
      existingRoundEvents: seed.scanEvents,
      isOffline: true,
      deviceTimestamp: round.startedAt!.subtract(const Duration(minutes: 15)),
      referenceClock: DateTime.now().toUtc(),
    );
    expect(anomaly.accepted, isTrue);
    expect(anomaly.event!.clockAnomalyFlag, isTrue);
    expect(anomaly.event!.syncState, SyncState.flaggedForReview);
  });

  test('Missed checkpoint alerts emit only one local reminder per checkpoint', () {
    final seed = DemoSeedService.build();
    const alertService = MissedCheckpointAlertService();
    const scheduler = PatrolSchedulerService();

    final bundles = scheduler.generateRoundsForDate(
      schedule: seed.shiftSchedules.first,
      siteCheckpoints: seed.checkpoints,
      serviceDate: DateTime(2026, 12, 23),
      supervisorGuardId: seed.supervisor.id,
      gracePeriodMinutes: 5,
    );
    final round = bundles.first.round;
    final windows = bundles.first.expectedWindows;

    final firstPass = alertService.evaluateNewMissedAlerts(
      rounds: [round],
      checkpoints: seed.checkpoints,
      expectedWindows: windows,
      scanEvents: const [],
      existingAlerts: const [],
      startingSequence: 1,
      now: round.dueAt.add(const Duration(hours: 2)),
    );
    expect(firstPass, isNotEmpty);
    expect(
      firstPass.every((a) => a.deliveryChannel == AlertDeliveryChannel.localReminder),
      isTrue,
    );

    final secondPass = alertService.evaluateNewMissedAlerts(
      rounds: [round],
      checkpoints: seed.checkpoints,
      expectedWindows: windows,
      scanEvents: const [],
      existingAlerts: firstPass,
      startingSequence: firstPass.length + 1,
      now: round.dueAt.add(const Duration(hours: 3)),
    );
    expect(secondPass, isEmpty);
  });

  test('Progress engine classifies approved exception separately from missed', () {
    final seed = DemoSeedService.build();
    const scheduler = PatrolSchedulerService();
    const engine = PatrolProgressEngine();

    final bundle = scheduler.generateRoundsForDate(
      schedule: seed.shiftSchedules.first,
      siteCheckpoints: seed.checkpoints,
      serviceDate: DateTime(2026, 12, 23),
      supervisorGuardId: seed.supervisor.id,
    ).first;

    final approved = scheduler.approveCheckpointException(
      window: bundle.expectedWindows.first,
      actor: seed.supervisor,
      note: 'Door obstructed by authorized crane work.',
    );
    final report = engine.evaluate(
      round: bundle.round,
      checkpoints: seed.checkpoints,
      expectedWindows: [approved, ...bundle.expectedWindows.skip(1)],
      scanEvents: const [],
      now: bundle.round.dueAt.add(const Duration(hours: 2)),
    );

    expect(report.approvedExceptionCount, 1);
    expect(report.missedCount, greaterThan(0));
  });
}
