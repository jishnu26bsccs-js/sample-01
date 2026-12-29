import 'package:material_ui/material_ui.dart';

import '../models/alert.dart';
import '../models/checkpoint.dart';
import '../models/enums.dart';
import '../models/guard.dart';
import '../models/incident.dart';
import '../models/patrol_round.dart';
import '../models/scan_event.dart';
import '../models/shift_schedule.dart';
import '../models/site.dart';
import '../services/demo_seed_service.dart';
import '../services/id_service.dart';
import '../services/permission_service.dart';
import '../services/supervisor_dashboard_service.dart';
import '../services/supervisor_validation_service.dart';

/// Holds Supervisor operations state: assigned rounds overview, sync freshness,
/// permission-checked Checkpoint editor, and recurring Shift Schedule editor.
class SupervisorController extends ChangeNotifier {
  SupervisorController({
    required DemoDataset seed,
    SupervisorDashboardService? dashboardService,
    SupervisorValidationService? validationService,
    IdService? idService,
  })  : _dashboardService =
            dashboardService ?? const SupervisorDashboardService(),
        _validationService =
            validationService ?? const SupervisorValidationService(),
        _idService = idService ?? const IdService(),
        guards = List.of(seed.guards),
        sites = List.of(seed.sites),
        _checkpoints = List.of(seed.checkpoints),
        _rounds = List.of(seed.rounds),
        _scanEvents = List.of(seed.scanEvents),
        _incidents = List.of(seed.incidents),
        _alerts = List.of(seed.alerts),
        _schedules = List.of(seed.shiftSchedules),
        _lastSyncedAt = seed.lastSyncedAt;

  final SupervisorDashboardService _dashboardService;
  final SupervisorValidationService _validationService;
  final IdService _idService;

  final List<Guard> guards;
  final List<Site> sites;
  final List<Checkpoint> _checkpoints;
  final List<PatrolRound> _rounds;
  final List<ScanEvent> _scanEvents;
  final List<Incident> _incidents;
  final List<Alert> _alerts;
  final List<ShiftSchedule> _schedules;

  DateTime _lastSyncedAt;

  /// Explicitly marks dataset as Demo Mode prototype data (never hidden).
  final bool isDemoData = true;

  List<Checkpoint> get checkpoints => List.unmodifiable(_checkpoints);
  List<PatrolRound> get rounds => List.unmodifiable(_rounds);
  List<ShiftSchedule> get schedules => List.unmodifiable(_schedules);
  List<Guard> get activeGuardsOnly =>
      guards.where((g) => g.isActive && g.role == GuardRole.guard).toList();
  DateTime get lastSyncedAt => _lastSyncedAt;

  DataFreshness get syncFreshness =>
      _dashboardService.computeSyncFreshness(lastSyncedAt: _lastSyncedAt);

  List<SupervisorRoundOverview> get roundOverviews =>
      _dashboardService.buildOverviews(
        rounds: _rounds,
        sites: sites,
        guards: guards,
        checkpoints: _checkpoints,
        scanEvents: _scanEvents,
        incidents: _incidents,
      );

  SupervisorSummaryMetrics get summary => _dashboardService.buildSummary(
        overviews: roundOverviews,
        incidents: _incidents,
        alerts: _alerts,
      );

  List<Checkpoint> checkpointsForSite(String? siteId) {
    final filtered = siteId == null
        ? _checkpoints
        : _checkpoints.where((cp) => cp.siteId == siteId);
    final list = filtered.toList()
      ..sort((a, b) {
        final siteCompare = a.siteId.compareTo(b.siteId);
        if (siteCompare != 0) return siteCompare;
        return a.sequenceOrder.compareTo(b.sequenceOrder);
      });
    return list;
  }

  List<ShiftSchedule> schedulesForSite(String? siteId) {
    final filtered = siteId == null
        ? _schedules
        : _schedules.where((s) => s.siteId == siteId);
    final list = filtered.toList()
      ..sort((a, b) => a.code.compareTo(b.code));
    return list;
  }

  String siteName(String siteId) {
    for (final s in sites) {
      if (s.id == siteId) return s.name;
    }
    return 'Unknown Site';
  }

  String guardName(String guardId) {
    for (final g in guards) {
      if (g.id == guardId) return '${g.fullName} (${g.code})';
    }
    return 'Unassigned';
  }

  int nextOrderForSite(String siteId) {
    var maxOrder = 0;
    for (final cp in _checkpoints) {
      if (cp.siteId == siteId && cp.sequenceOrder > maxOrder) {
        maxOrder = cp.sequenceOrder;
      }
    }
    return maxOrder + 1;
  }

  /// Demo control to inspect **Current** sync badge.
  void markSyncedNowDemo() {
    _lastSyncedAt = DateTime.now().toUtc();
    notifyListeners();
  }

  /// Demo control to inspect **Stale** sync badge (>15 min old).
  void simulateStaleSyncDemo() {
    _lastSyncedAt = DateTime.now().toUtc().subtract(const Duration(minutes: 42));
    notifyListeners();
  }

  List<String> validateCheckpoint({
    String? editingCheckpointId,
    required String code,
    required String name,
    required String siteId,
    required int? sequenceOrder,
    int? windowStartMinutes,
    int? windowEndMinutes,
    String? qrPayload,
    String? nfcTagUid,
  }) {
    return _validationService.validateCheckpoint(
      editingCheckpointId: editingCheckpointId,
      code: code,
      name: name,
      siteId: siteId,
      sequenceOrder: sequenceOrder,
      windowStartMinutes: windowStartMinutes,
      windowEndMinutes: windowEndMinutes,
      qrPayload: qrPayload,
      nfcTagUid: nfcTagUid,
      existingCheckpoints: _checkpoints,
      validSiteIds: sites.map((s) => s.id).toSet(),
    );
  }

  /// Saves a new or edited checkpoint after verifying Supervisor permissions
  /// and duplicate/time-window rules. Returns error messages if rejected.
  List<String> saveCheckpoint({
    required Guard actor,
    String? editingCheckpointId,
    required String code,
    required String name,
    required String siteId,
    String? locationHint,
    required int? sequenceOrder,
    int? windowStartMinutes,
    int? windowEndMinutes,
    String? qrPayload,
    String? nfcTagUid,
    required bool isMandatory,
  }) {
    if (!PermissionService.canEditCheckpoints(actor)) {
      return [
        PermissionService.denialMessage(
          action: 'edit checkpoints',
          requiredRole: GuardRole.supervisor,
          user: actor,
        ),
      ];
    }

    final errors = validateCheckpoint(
      editingCheckpointId: editingCheckpointId,
      code: code,
      name: name,
      siteId: siteId,
      sequenceOrder: sequenceOrder,
      windowStartMinutes: windowStartMinutes,
      windowEndMinutes: windowEndMinutes,
      qrPayload: qrPayload,
      nfcTagUid: nfcTagUid,
    );
    if (errors.isNotEmpty) return errors;

    final now = DateTime.now().toUtc();
    final trimmedQr = qrPayload?.trim();
    final trimmedNfc = nfcTagUid?.trim();
    final trimmedHint = locationHint?.trim();

    if (editingCheckpointId == null) {
      _checkpoints.add(
        Checkpoint(
          id: _idService.generateId(),
          code: code.trim().toUpperCase(),
          siteId: siteId,
          name: name.trim(),
          locationHint:
              trimmedHint == null || trimmedHint.isEmpty ? null : trimmedHint,
          sequenceOrder: sequenceOrder!,
          windowStartMinutes: windowStartMinutes,
          windowEndMinutes: windowEndMinutes,
          qrPayload: trimmedQr == null || trimmedQr.isEmpty ? null : trimmedQr,
          nfcTagUid:
              trimmedNfc == null || trimmedNfc.isEmpty ? null : trimmedNfc,
          isMandatory: isMandatory,
          createdAt: now,
          updatedAt: now,
        ),
      );
    } else {
      final index = _checkpoints.indexWhere((c) => c.id == editingCheckpointId);
      if (index == -1) return ['Checkpoint not found.'];
      _checkpoints[index] = _checkpoints[index].copyWith(
        code: code.trim().toUpperCase(),
        siteId: siteId,
        name: name.trim(),
        locationHint:
            trimmedHint == null || trimmedHint.isEmpty ? null : trimmedHint,
        sequenceOrder: sequenceOrder,
        windowStartMinutes: windowStartMinutes,
        windowEndMinutes: windowEndMinutes,
        clearTimeWindow: windowStartMinutes == null && windowEndMinutes == null,
        qrPayload: trimmedQr == null || trimmedQr.isEmpty ? null : trimmedQr,
        nfcTagUid: trimmedNfc == null || trimmedNfc.isEmpty ? null : trimmedNfc,
        isMandatory: isMandatory,
        updatedAt: now,
      );
    }

    notifyListeners();
    return const [];
  }

  String? toggleCheckpointActive({
    required Guard actor,
    required String checkpointId,
  }) {
    if (!PermissionService.canEditCheckpoints(actor)) {
      return PermissionService.denialMessage(
        action: 'activate or deactivate checkpoints',
        requiredRole: GuardRole.supervisor,
        user: actor,
      );
    }
    final index = _checkpoints.indexWhere((c) => c.id == checkpointId);
    if (index == -1) return 'Checkpoint not found.';
    _checkpoints[index] = _checkpoints[index].copyWith(
      isActive: !_checkpoints[index].isActive,
      updatedAt: DateTime.now().toUtc(),
    );
    notifyListeners();
    return null;
  }

  List<String> validateShiftSchedule({
    String? editingScheduleId,
    required String code,
    required String name,
    required String siteId,
    required String assignedGuardId,
    required int startMinutes,
    required int endMinutes,
    required List<int> daysOfWeek,
    required int roundIntervalMinutes,
  }) {
    return _validationService.validateShiftSchedule(
      editingScheduleId: editingScheduleId,
      code: code,
      name: name,
      siteId: siteId,
      assignedGuardId: assignedGuardId,
      startMinutes: startMinutes,
      endMinutes: endMinutes,
      daysOfWeek: daysOfWeek,
      roundIntervalMinutes: roundIntervalMinutes,
      existingSchedules: _schedules,
      guards: guards,
      validSiteIds: sites.map((s) => s.id).toSet(),
    );
  }

  /// Saves a new or edited recurring shift schedule after verifying Supervisor
  /// permissions and overlapping-round rules. Returns errors if rejected.
  List<String> saveShiftSchedule({
    required Guard actor,
    String? editingScheduleId,
    required String code,
    required String name,
    required String siteId,
    required String assignedGuardId,
    required int startMinutes,
    required int endMinutes,
    required List<int> daysOfWeek,
    required int roundIntervalMinutes,
  }) {
    if (!PermissionService.canEditSchedules(actor)) {
      return [
        PermissionService.denialMessage(
          action: 'edit recurring shift schedules',
          requiredRole: GuardRole.supervisor,
          user: actor,
        ),
      ];
    }

    final errors = validateShiftSchedule(
      editingScheduleId: editingScheduleId,
      code: code,
      name: name,
      siteId: siteId,
      assignedGuardId: assignedGuardId,
      startMinutes: startMinutes,
      endMinutes: endMinutes,
      daysOfWeek: daysOfWeek,
      roundIntervalMinutes: roundIntervalMinutes,
    );
    if (errors.isNotEmpty) return errors;

    final sortedDays = daysOfWeek.toSet().toList()..sort();
    final now = DateTime.now().toUtc();

    if (editingScheduleId == null) {
      _schedules.add(
        ShiftSchedule(
          id: _idService.generateId(),
          code: code.trim().toUpperCase(),
          siteId: siteId,
          assignedGuardId: assignedGuardId,
          name: name.trim(),
          startMinutes: startMinutes,
          endMinutes: endMinutes,
          daysOfWeek: sortedDays,
          roundIntervalMinutes: roundIntervalMinutes,
          createdAt: now,
          updatedAt: now,
        ),
      );
    } else {
      final index = _schedules.indexWhere((s) => s.id == editingScheduleId);
      if (index == -1) return ['Schedule not found.'];
      _schedules[index] = _schedules[index].copyWith(
        code: code.trim().toUpperCase(),
        siteId: siteId,
        assignedGuardId: assignedGuardId,
        name: name.trim(),
        startMinutes: startMinutes,
        endMinutes: endMinutes,
        daysOfWeek: sortedDays,
        roundIntervalMinutes: roundIntervalMinutes,
        updatedAt: now,
      );
    }

    notifyListeners();
    return const [];
  }

  String? toggleScheduleActive({
    required Guard actor,
    required String scheduleId,
  }) {
    if (!PermissionService.canEditSchedules(actor)) {
      return PermissionService.denialMessage(
        action: 'pause or resume shift schedules',
        requiredRole: GuardRole.supervisor,
        user: actor,
      );
    }
    final index = _schedules.indexWhere((s) => s.id == scheduleId);
    if (index == -1) return 'Schedule not found.';
    _schedules[index] = _schedules[index].copyWith(
      isActive: !_schedules[index].isActive,
      updatedAt: DateTime.now().toUtc(),
    );
    notifyListeners();
    return null;
  }
}
