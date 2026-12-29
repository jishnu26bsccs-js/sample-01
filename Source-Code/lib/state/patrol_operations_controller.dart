import 'package:material_ui/material_ui.dart';

import '../models/alert.dart';
import '../models/checkpoint.dart';
import '../models/enums.dart';
import '../models/expected_checkpoint_window.dart';
import '../models/guard.dart';
import '../models/incident.dart';
import '../models/patrol_round.dart';
import '../models/scan_event.dart';
import '../models/shift_schedule.dart';
import '../models/site.dart';
import '../services/demo_seed_service.dart';
import '../services/evidence_storage_service.dart';
import '../services/id_service.dart';
import '../services/missed_checkpoint_alert_service.dart';
import '../services/patrol_progress_engine.dart';
import '../services/patrol_scheduler_service.dart';
import '../services/permission_service.dart';
import '../services/scan_validation_service.dart';

/// Shared state layer coordinating scheduling, QR/NFC scan validation,
/// patrol progress classification, incidents with private evidence, missed-
/// checkpoint deduplicated alerts, offline queue count, and role switching.
class PatrolOperationsController extends ChangeNotifier {
  PatrolOperationsController({
    DemoDataset? seed,
    this.schedulerService = const PatrolSchedulerService(),
    this.scanValidationService = const ScanValidationService(),
    this.progressEngine = const PatrolProgressEngine(),
    this.alertService = const MissedCheckpointAlertService(),
    this.evidenceService = const EvidenceStorageService(),
    this.idService = const IdService(),
  }) {
    _loadSeed(seed ?? DemoSeedService.build());
  }

  final PatrolSchedulerService schedulerService;
  final ScanValidationService scanValidationService;
  final PatrolProgressEngine progressEngine;
  final MissedCheckpointAlertService alertService;
  final EvidenceStorageService evidenceService;
  final IdService idService;

  late List<Guard> _guards;
  late List<Site> _sites;
  late List<Checkpoint> _checkpoints;
  late List<ShiftSchedule> _schedules;
  late List<PatrolRound> _rounds;
  late List<ExpectedCheckpointWindow> _expectedWindows;
  late List<ScanEvent> _scanEvents;
  late List<Incident> _incidents;
  late List<Alert> _alerts;

  late Guard _currentUser;
  int _gracePeriodMinutes = 10;
  int _queuedMutations = 3;
  bool _isOffline = true;
  ScanValidationOutcome? _lastScanOutcome;

  void _loadSeed(DemoDataset data) {
    _guards = List.of(data.guards);
    _sites = List.of(data.sites);
    _checkpoints = List.of(data.checkpoints);
    _schedules = List.of(data.shiftSchedules);
    _rounds = List.of(data.rounds);
    _scanEvents = List.of(data.scanEvents);
    _incidents = List.of(data.incidents);
    _alerts = List.of(data.alerts);
    _currentUser = data.activeGuard;
    _lastScanOutcome = null;
    _queuedMutations = 3;

    // Seed expected checkpoint windows aligned with the active demo rounds.
    _expectedWindows = [];
    for (final round in _rounds) {
      final siteCps = _checkpoints
          .where((cp) => cp.siteId == round.siteId && cp.isActive)
          .toList()
        ..sort((a, b) => a.sequenceOrder.compareTo(b.sequenceOrder));
      for (var i = 0; i < siteCps.length; i++) {
        final cp = siteCps[i];
        final start = (round.startedAt ?? round.createdAt)
            .add(Duration(minutes: i * 8));
        final end = start.add(const Duration(minutes: 12));
        _expectedWindows.add(
          ExpectedCheckpointWindow(
            id: idService.generateId(),
            roundId: round.id,
            checkpointId: cp.id,
            sequenceOrder: cp.sequenceOrder,
            expectedStartUtc: start,
            expectedEndUtc: end,
            graceMinutes: _gracePeriodMinutes,
            isMandatory: cp.isMandatory,
            createdAt: round.createdAt,
            updatedAt: round.updatedAt,
          ),
        );
      }
    }
  }

  Guard get currentUser => _currentUser;
  bool get isSupervisor => _currentUser.role == GuardRole.supervisor;
  bool get isOffline => _isOffline;
  int get gracePeriodMinutes => _gracePeriodMinutes;
  int get queuedMutations => _queuedMutations;
  ScanValidationOutcome? get lastScanOutcome => _lastScanOutcome;

  List<Guard> get guards => List.unmodifiable(_guards);
  List<Site> get sites => List.unmodifiable(_sites);
  List<Checkpoint> get checkpoints => List.unmodifiable(_checkpoints);
  List<ShiftSchedule> get schedules => List.unmodifiable(_schedules);
  List<PatrolRound> get rounds => List.unmodifiable(_rounds);
  List<ExpectedCheckpointWindow> get expectedWindows =>
      List.unmodifiable(_expectedWindows);
  List<ScanEvent> get scanEvents => List.unmodifiable(_scanEvents);
  List<Incident> get incidents => List.unmodifiable(_incidents);
  List<Alert> get alerts => List.unmodifiable(_alerts);

  PatrolRound get activeGuardRound => _rounds.firstWhere(
        (r) => r.status == PatrolRoundStatus.inProgress,
        orElse: () => _rounds.first,
      );

  List<Checkpoint> checkpointsForSite(String siteId) =>
      _checkpoints.where((c) => c.siteId == siteId && c.isActive).toList()
        ..sort((a, b) => a.sequenceOrder.compareTo(b.sequenceOrder));

  String siteName(String siteId) {
    for (final s in _sites) {
      if (s.id == siteId) return s.name;
    }
    return 'Unknown Site';
  }

  String checkpointLabel(String? checkpointId) {
    if (checkpointId == null) return 'General site area';
    for (final c in _checkpoints) {
      if (c.id == checkpointId) return '${c.code} Â· ${c.name}';
    }
    return 'Unknown Checkpoint';
  }

  void setCurrentUser(Guard user) {
    _currentUser = user;
    notifyListeners();
  }

  void toggleDemoRole() {
    final nextRole = _currentUser.role == GuardRole.guard
        ? GuardRole.supervisor
        : GuardRole.guard;
    for (final g in _guards) {
      if (g.role == nextRole) {
        _currentUser = g;
        notifyListeners();
        return;
      }
    }
  }

  void setOfflineMode(bool offline) {
    _isOffline = offline;
    notifyListeners();
  }

  void setGracePeriodMinutes(int minutes) {
    _gracePeriodMinutes = minutes.clamp(0, 60);
    _expectedWindows = _expectedWindows
        .map((w) => w.copyWith(graceMinutes: _gracePeriodMinutes))
        .toList();
    notifyListeners();
  }

  PatrolProgressReport progressForRound(PatrolRound round) {
    return progressEngine.evaluate(
      round: round,
      checkpoints: _checkpoints,
      expectedWindows: _expectedWindows,
      scanEvents: _scanEvents,
    );
  }

  ScanValidationOutcome submitScan({
    required String rawIdentifier,
    required ScanMethod method,
    required PatrolRound round,
    DateTime? simulatedDeviceTime,
    String? note,
  }) {
    final outcome = scanValidationService.validateAndBuildEvent(
      scannedIdentifier: rawIdentifier,
      method: method,
      round: round,
      guardId: _currentUser.id,
      allCheckpoints: _checkpoints,
      roundWindows: _expectedWindows,
      existingRoundEvents: _scanEvents,
      isOffline: _isOffline,
      deviceTimestamp: simulatedDeviceTime,
      referenceClock: DateTime.now(),
      note: note,
    );
    _lastScanOutcome = outcome;
    if (outcome.accepted && outcome.event != null) {
      _scanEvents.add(outcome.event!);
      _queuedMutations++;
    }
    notifyListeners();
    return outcome;
  }

  /// Generates round instances + expected windows from the first active schedule
  /// for demo verification of overnight shifts and grace periods.
  int generateRoundsFromSchedule(ShiftSchedule schedule, DateTime date) {
    final supervisor = _guards.firstWhere(
      (g) => g.role == GuardRole.supervisor,
      orElse: () => _currentUser,
    );
    final bundles = schedulerService.generateRoundsForDate(
      schedule: schedule,
      siteCheckpoints: _checkpoints,
      serviceDate: date,
      supervisorGuardId: supervisor.id,
      gracePeriodMinutes: _gracePeriodMinutes,
      startingSequence: _rounds.length + 1,
    );
    for (final bundle in bundles) {
      _rounds.add(bundle.round);
      _expectedWindows.addAll(bundle.expectedWindows);
      _queuedMutations++;
    }
    notifyListeners();
    return bundles.length;
  }

  String? cancelRound(PatrolRound round, String reason) {
    try {
      final updated = schedulerService.cancelRound(
        round: round,
        actor: _currentUser,
        reason: reason,
      );
      final idx = _rounds.indexWhere((r) => r.id == round.id);
      if (idx != -1) _rounds[idx] = updated;
      _queuedMutations++;
      notifyListeners();
      return null;
    } catch (err) {
      return err.toString();
    }
  }

  Incident addIncident({
    required IncidentCategory category,
    required IncidentSeverity severity,
    required String description,
    required DateTime occurredAt,
    String? checkpointId,
    EvidenceDraft? evidence,
  }) {
    final now = DateTime.now().toUtc();
    final round = activeGuardRound;
    final code = idService.generateCode('INC', _incidents.length + 1, date: now);
    final incident = Incident(
      id: idService.generateId(),
      code: code,
      roundId: round.id,
      siteId: round.siteId,
      checkpointId: checkpointId,
      reportedByGuardId: _currentUser.id,
      category: category,
      severity: severity,
      description: description.trim(),
      photoPaths: evidence == null ? const [] : [evidence.privateStoragePath],
      status: IncidentStatus.open,
      occurredAt: occurredAt.toUtc(),
      createdAt: now,
      updatedAt: now,
    );
    _incidents.insert(0, incident);
    _queuedMutations++;
    notifyListeners();
    return incident;
  }

  /// Evaluates deadlines using the configured grace period and creates at most
  /// ONE local reminder alert per missed checkpoint per round.
  int evaluateMissedCheckpointAlerts() {
    final newAlerts = alertService.evaluateNewMissedAlerts(
      rounds: _rounds,
      checkpoints: _checkpoints,
      expectedWindows: _expectedWindows,
      scanEvents: _scanEvents,
      existingAlerts: _alerts,
      startingSequence: _alerts.length + 1,
      overrideGraceMinutes: _gracePeriodMinutes,
    );
    if (newAlerts.isNotEmpty) {
      _alerts.insertAll(0, newAlerts);
      _queuedMutations += newAlerts.length;
      notifyListeners();
    }
    return newAlerts.length;
  }

  String? acknowledgeAlert(Alert alert) {
    if (!PermissionService.canReviewMissedCheckpoints(_currentUser)) {
      return PermissionService.denialMessage(
        action: 'acknowledge missed checkpoint alerts',
        requiredRole: GuardRole.supervisor,
        user: _currentUser,
      );
    }
    final updated = alertService.acknowledgeAlert(
      alert: alert,
      actor: _currentUser,
    );
    final idx = _alerts.indexWhere((a) => a.id == alert.id);
    if (idx != -1) _alerts[idx] = updated;
    _queuedMutations++;
    notifyListeners();
    return null;
  }

  String? resolveAlert({
    required Alert alert,
    required ReviewDisposition disposition,
    required String reviewNote,
  }) {
    try {
      final updated = alertService.resolveAlert(
        alert: alert,
        actor: _currentUser,
        disposition: disposition,
        reviewNote: reviewNote,
      );
      final idx = _alerts.indexWhere((a) => a.id == alert.id);
      if (idx != -1) _alerts[idx] = updated;
      _queuedMutations++;
      notifyListeners();
      return null;
    } catch (err) {
      return err.toString();
    }
  }

  void resetDemoData() {
    _loadSeed(DemoSeedService.build());
    notifyListeners();
  }
}
