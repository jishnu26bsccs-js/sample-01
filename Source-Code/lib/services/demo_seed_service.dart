import '../models/alert.dart';
import '../models/checkpoint.dart';
import '../models/enums.dart';
import '../models/guard.dart';
import '../models/incident.dart';
import '../models/patrol_round.dart';
import '../models/scan_event.dart';
import '../models/shift_schedule.dart';
import '../models/site.dart';

class DemoDataset {
  const DemoDataset({
    required this.activeGuard,
    required this.supervisor,
    required this.guards,
    required this.site,
    required this.sites,
    required this.checkpoints,
    required this.round,
    required this.rounds,
    required this.scanEvents,
    required this.incidents,
    required this.alerts,
    required this.shiftSchedules,
    required this.lastSyncedAt,
  });

  final Guard activeGuard;
  final Guard supervisor;
  final List<Guard> guards;
  final Site site;
  final List<Site> sites;
  final List<Checkpoint> checkpoints;
  final PatrolRound round;
  final List<PatrolRound> rounds;
  final List<ScanEvent> scanEvents;
  final List<Incident> incidents;
  final List<Alert> alerts;
  final List<ShiftSchedule> shiftSchedules;
  final DateTime lastSyncedAt;
}

/// Deterministic offline-first sample data for Demo Mode preview.
/// All identifiers use stable UUID v4 format strings.
abstract final class DemoSeedService {
  static const _siteNorthId = '11111111-1111-4111-8111-111111111101';
  static const _siteWestId = '11111111-1111-4111-8111-111111111102';
  static const _guard1Id = '22222222-2222-4222-8222-222222222201';
  static const _supervisorId = '22222222-2222-4222-8222-222222222202';
  static const _guard2Id = '22222222-2222-4222-8222-222222222203';
  static const _round1Id = '33333333-3333-4333-8333-333333333301';
  static const _round2Id = '33333333-3333-4333-8333-333333333302';
  static const _round3Id = '33333333-3333-4333-8333-333333333303';

  static DemoDataset build({DateTime? now}) {
    final baseTime = (now ?? DateTime.now()).toUtc();
    final shiftStart = baseTime.subtract(const Duration(minutes: 35));
    final dueAt = baseTime.add(const Duration(minutes: 25));

    final siteNorth = Site(
      id: _siteNorthId,
      code: 'SITE-NORTH',
      name: 'North Logistics Yard',
      address: 'Block A–D Perimeter & Loading Bays',
      timezone: 'Asia/Kolkata',
      createdAt: shiftStart.subtract(const Duration(days: 30)),
      updatedAt: shiftStart.subtract(const Duration(days: 2)),
    );

    final siteWest = Site(
      id: _siteWestId,
      code: 'SITE-WEST',
      name: 'West Cold Storage',
      address: 'Annex W & Dock Gates 1–4',
      timezone: 'Asia/Kolkata',
      createdAt: shiftStart.subtract(const Duration(days: 30)),
      updatedAt: shiftStart.subtract(const Duration(days: 2)),
    );

    final activeGuard = Guard(
      id: _guard1Id,
      code: 'GRD-014',
      fullName: 'R. Nair',
      role: GuardRole.guard,
      assignedSiteId: _siteNorthId,
      createdAt: shiftStart.subtract(const Duration(days: 90)),
      updatedAt: shiftStart.subtract(const Duration(days: 5)),
    );

    final guard2 = Guard(
      id: _guard2Id,
      code: 'GRD-021',
      fullName: 'K. Das',
      role: GuardRole.guard,
      assignedSiteId: _siteWestId,
      createdAt: shiftStart.subtract(const Duration(days: 60)),
      updatedAt: shiftStart.subtract(const Duration(days: 5)),
    );

    final supervisor = Guard(
      id: _supervisorId,
      code: 'SUP-003',
      fullName: 'A. Menon',
      role: GuardRole.supervisor,
      assignedSiteId: _siteNorthId,
      createdAt: shiftStart.subtract(const Duration(days: 180)),
      updatedAt: shiftStart.subtract(const Duration(days: 5)),
    );

    final checkpoints = [
      Checkpoint(
        id: '44444444-4444-4444-8444-444444444401',
        code: 'CP-N-01',
        siteId: _siteNorthId,
        name: 'Main Gatehouse',
        locationHint: 'North Entry · Barrier Post 1',
        sequenceOrder: 1,
        windowStartMinutes: 6 * 60,
        windowEndMinutes: 22 * 60,
        qrPayload: 'QR:SITE-NORTH:CP-N-01',
        nfcTagUid: '04:A1:22:B3:01',
        createdAt: shiftStart.subtract(const Duration(days: 30)),
        updatedAt: shiftStart.subtract(const Duration(days: 2)),
      ),
      Checkpoint(
        id: '44444444-4444-4444-8444-444444444402',
        code: 'CP-N-02',
        siteId: _siteNorthId,
        name: 'Loading Bay 3',
        locationHint: 'East Dock · Shutter Door B',
        sequenceOrder: 2,
        windowStartMinutes: 6 * 60,
        windowEndMinutes: 23 * 60,
        qrPayload: 'QR:SITE-NORTH:CP-N-02',
        nfcTagUid: '04:A1:22:B3:02',
        createdAt: shiftStart.subtract(const Duration(days: 30)),
        updatedAt: shiftStart.subtract(const Duration(days: 2)),
      ),
      Checkpoint(
        id: '44444444-4444-4444-8444-444444444403',
        code: 'CP-N-03',
        siteId: _siteNorthId,
        name: 'Generator Room',
        locationHint: 'South Annex · Ground Floor',
        sequenceOrder: 3,
        qrPayload: 'QR:SITE-NORTH:CP-N-03',
        nfcTagUid: '04:A1:22:B3:03',
        createdAt: shiftStart.subtract(const Duration(days: 30)),
        updatedAt: shiftStart.subtract(const Duration(days: 2)),
      ),
      Checkpoint(
        id: '44444444-4444-4444-8444-444444444404',
        code: 'CP-N-04',
        siteId: _siteNorthId,
        name: 'West Fence Corner',
        locationHint: 'Perimeter Walk · Pole W-12',
        sequenceOrder: 4,
        qrPayload: 'QR:SITE-NORTH:CP-N-04',
        nfcTagUid: '04:A1:22:B3:04',
        createdAt: shiftStart.subtract(const Duration(days: 30)),
        updatedAt: shiftStart.subtract(const Duration(days: 2)),
      ),
      Checkpoint(
        id: '44444444-4444-4444-8444-444444444405',
        code: 'CP-N-05',
        siteId: _siteNorthId,
        name: 'Cold Storage Exit',
        locationHint: 'Block C · Fire Door',
        sequenceOrder: 5,
        qrPayload: 'QR:SITE-NORTH:CP-N-05',
        nfcTagUid: '04:A1:22:B3:05',
        createdAt: shiftStart.subtract(const Duration(days: 30)),
        updatedAt: shiftStart.subtract(const Duration(days: 2)),
      ),
      Checkpoint(
        id: '44444444-4444-4444-8444-444444444406',
        code: 'CP-N-06',
        siteId: _siteNorthId,
        name: 'Control Room Desk',
        locationHint: 'Admin Lobby · Ground Floor',
        sequenceOrder: 6,
        qrPayload: 'QR:SITE-NORTH:CP-N-06',
        nfcTagUid: '04:A1:22:B3:06',
        isMandatory: true,
        createdAt: shiftStart.subtract(const Duration(days: 30)),
        updatedAt: shiftStart.subtract(const Duration(days: 2)),
      ),
      Checkpoint(
        id: '44444444-4444-4444-8444-444444444501',
        code: 'CP-W-01',
        siteId: _siteWestId,
        name: 'West Entry Gate',
        locationHint: 'Dock Approach · Post W-1',
        sequenceOrder: 1,
        windowStartMinutes: 20 * 60,
        windowEndMinutes: 6 * 60,
        qrPayload: 'QR:SITE-WEST:CP-W-01',
        nfcTagUid: '04:B2:44:C1:01',
        createdAt: shiftStart.subtract(const Duration(days: 25)),
        updatedAt: shiftStart.subtract(const Duration(days: 2)),
      ),
      Checkpoint(
        id: '44444444-4444-4444-8444-444444444502',
        code: 'CP-W-02',
        siteId: _siteWestId,
        name: 'Chiller Corridor',
        locationHint: 'Bay W-2 · East Seal',
        sequenceOrder: 2,
        qrPayload: 'QR:SITE-WEST:CP-W-02',
        nfcTagUid: '04:B2:44:C1:02',
        createdAt: shiftStart.subtract(const Duration(days: 25)),
        updatedAt: shiftStart.subtract(const Duration(days: 2)),
      ),
    ];

    final round1 = PatrolRound(
      id: _round1Id,
      code: 'RND-20261224-004',
      siteId: _siteNorthId,
      assignedGuardId: _guard1Id,
      assignedByGuardId: _supervisorId,
      dueAt: dueAt,
      startedAt: shiftStart.add(const Duration(minutes: 5)),
      status: PatrolRoundStatus.inProgress,
      createdAt: shiftStart,
      updatedAt: shiftStart.add(const Duration(minutes: 20)),
    );

    final round2 = PatrolRound(
      id: _round2Id,
      code: 'RND-20261224-003',
      siteId: _siteWestId,
      assignedGuardId: _guard2Id,
      assignedByGuardId: _supervisorId,
      dueAt: baseTime.subtract(const Duration(minutes: 20)),
      startedAt: baseTime.subtract(const Duration(minutes: 75)),
      status: PatrolRoundStatus.inProgress,
      createdAt: baseTime.subtract(const Duration(minutes: 90)),
      updatedAt: baseTime.subtract(const Duration(minutes: 30)),
    );

    final round3 = PatrolRound(
      id: _round3Id,
      code: 'RND-20261224-002',
      siteId: _siteNorthId,
      assignedGuardId: _guard1Id,
      assignedByGuardId: _supervisorId,
      dueAt: baseTime.subtract(const Duration(hours: 2)),
      startedAt: baseTime.subtract(const Duration(hours: 3)),
      submittedAt: baseTime.subtract(const Duration(minutes: 105)),
      status: PatrolRoundStatus.submittedMissed,
      closingNote: 'West fence corner blocked by parked trailer.',
      createdAt: baseTime.subtract(const Duration(hours: 3, minutes: 15)),
      updatedAt: baseTime.subtract(const Duration(minutes: 105)),
    );

    final scanEvents = [
      ScanEvent(
        id: '55555555-5555-4555-8555-555555555501',
        roundId: _round1Id,
        siteId: _siteNorthId,
        checkpointId: checkpoints[0].id,
        guardId: _guard1Id,
        method: ScanMethod.qr,
        status: ScanStatus.scanned,
        rawTagValue: checkpoints[0].qrPayload,
        occurredAt: baseTime.subtract(const Duration(minutes: 28)),
        createdAt: baseTime.subtract(const Duration(minutes: 28)),
      ),
      ScanEvent(
        id: '55555555-5555-4555-8555-555555555502',
        roundId: _round1Id,
        siteId: _siteNorthId,
        checkpointId: checkpoints[1].id,
        guardId: _guard1Id,
        method: ScanMethod.nfc,
        status: ScanStatus.scanned,
        rawTagValue: checkpoints[1].nfcTagUid,
        occurredAt: baseTime.subtract(const Duration(minutes: 14)),
        createdAt: baseTime.subtract(const Duration(minutes: 14)),
      ),
      ScanEvent(
        id: '55555555-5555-4555-8555-555555555503',
        roundId: _round2Id,
        siteId: _siteWestId,
        checkpointId: checkpoints[6].id,
        guardId: _guard2Id,
        method: ScanMethod.qr,
        status: ScanStatus.scanned,
        rawTagValue: checkpoints[6].qrPayload,
        occurredAt: baseTime.subtract(const Duration(minutes: 62)),
        createdAt: baseTime.subtract(const Duration(minutes: 62)),
      ),
      ScanEvent(
        id: '55555555-5555-4555-8555-555555555504',
        roundId: _round3Id,
        siteId: _siteNorthId,
        checkpointId: checkpoints[0].id,
        guardId: _guard1Id,
        method: ScanMethod.qr,
        status: ScanStatus.scanned,
        rawTagValue: checkpoints[0].qrPayload,
        occurredAt: baseTime.subtract(const Duration(minutes: 170)),
        createdAt: baseTime.subtract(const Duration(minutes: 170)),
      ),
      ScanEvent(
        id: '55555555-5555-4555-8555-555555555505',
        roundId: _round3Id,
        siteId: _siteNorthId,
        checkpointId: checkpoints[3].id,
        guardId: _guard1Id,
        method: ScanMethod.manual,
        status: ScanStatus.skipped,
        rawTagValue: 'MANUAL:CP-N-04',
        note: 'Area Obstructed: Parked trailer blocking gate access.',
        occurredAt: baseTime.subtract(const Duration(minutes: 130)),
        createdAt: baseTime.subtract(const Duration(minutes: 130)),
      ),
    ];

    final incidents = [
      Incident(
        id: '66666666-6666-4666-8666-666666666601',
        code: 'INC-20261224-002',
        roundId: _round1Id,
        siteId: _siteNorthId,
        checkpointId: checkpoints[1].id,
        reportedByGuardId: _guard1Id,
        category: IncidentCategory.equipmentFault,
        severity: IncidentSeverity.medium,
        description: 'Floodlight above Bay 3 shutter flickering intermittently.',
        status: IncidentStatus.open,
        occurredAt: baseTime.subtract(const Duration(minutes: 12)),
        createdAt: baseTime.subtract(const Duration(minutes: 12)),
        updatedAt: baseTime.subtract(const Duration(minutes: 12)),
      ),
      Incident(
        id: '66666666-6666-4666-8666-666666666602',
        code: 'INC-20261224-001',
        roundId: _round2Id,
        siteId: _siteWestId,
        checkpointId: checkpoints[7].id,
        reportedByGuardId: _guard2Id,
        category: IncidentCategory.unlockedDoor,
        severity: IncidentSeverity.high,
        description: 'Chiller corridor side latch found unbolted during check.',
        status: IncidentStatus.open,
        occurredAt: baseTime.subtract(const Duration(minutes: 45)),
        createdAt: baseTime.subtract(const Duration(minutes: 45)),
        updatedAt: baseTime.subtract(const Duration(minutes: 45)),
      ),
    ];

    final alerts = [
      Alert(
        id: '77777777-7777-4777-8777-777777777701',
        code: 'ALT-20261224-001',
        type: AlertType.assignment,
        severity: AlertSeverity.info,
        siteId: _siteNorthId,
        roundId: _round1Id,
        targetGuardId: _guard1Id,
        message: 'Check Generator Room door seal closely during this round.',
        status: AlertStatus.unread,
        createdAt: shiftStart,
        updatedAt: shiftStart,
      ),
      Alert(
        id: '77777777-7777-4777-8777-777777777702',
        code: 'ALT-20261224-002',
        type: AlertType.missedCheckpoint,
        severity: AlertSeverity.warning,
        siteId: _siteNorthId,
        roundId: _round3Id,
        checkpointId: checkpoints[3].id,
        targetGuardId: _supervisorId,
        message: 'CP-N-04 skipped on RND-20261224-002: Area Obstructed.',
        status: AlertStatus.unread,
        createdAt: baseTime.subtract(const Duration(minutes: 105)),
        updatedAt: baseTime.subtract(const Duration(minutes: 105)),
      ),
      Alert(
        id: '77777777-7777-4777-8777-777777777703',
        code: 'ALT-20261224-003',
        type: AlertType.overdueRound,
        severity: AlertSeverity.critical,
        siteId: _siteWestId,
        roundId: _round2Id,
        targetGuardId: _supervisorId,
        message: 'RND-20261224-003 at West Cold Storage is overdue by 20 min.',
        status: AlertStatus.unread,
        createdAt: baseTime.subtract(const Duration(minutes: 20)),
        updatedAt: baseTime.subtract(const Duration(minutes: 20)),
      ),
    ];

    final shiftSchedules = [
      ShiftSchedule(
        id: '88888888-8888-4888-8888-888888888801',
        code: 'SCH-N-01',
        siteId: _siteNorthId,
        assignedGuardId: _guard1Id,
        name: 'Day Perimeter Shift',
        startMinutes: 8 * 60,
        endMinutes: 16 * 60,
        daysOfWeek: const [1, 2, 3, 4, 5],
        roundIntervalMinutes: 60,
        createdAt: shiftStart.subtract(const Duration(days: 20)),
        updatedAt: shiftStart.subtract(const Duration(days: 2)),
      ),
      ShiftSchedule(
        id: '88888888-8888-4888-8888-888888888802',
        code: 'SCH-W-01',
        siteId: _siteWestId,
        assignedGuardId: _guard2Id,
        name: 'Night Dock Shift',
        startMinutes: 22 * 60,
        endMinutes: 6 * 60,
        daysOfWeek: const [1, 2, 3, 4, 5, 6, 7],
        roundIntervalMinutes: 90,
        createdAt: shiftStart.subtract(const Duration(days: 15)),
        updatedAt: shiftStart.subtract(const Duration(days: 2)),
      ),
    ];

    return DemoDataset(
      activeGuard: activeGuard,
      supervisor: supervisor,
      guards: [activeGuard, guard2, supervisor],
      site: siteNorth,
      sites: [siteNorth, siteWest],
      checkpoints: checkpoints,
      round: round1,
      rounds: [round1, round2, round3],
      scanEvents: scanEvents,
      incidents: incidents,
      alerts: alerts,
      shiftSchedules: shiftSchedules,
      lastSyncedAt: baseTime.subtract(const Duration(minutes: 4)),
    );
  }
}
