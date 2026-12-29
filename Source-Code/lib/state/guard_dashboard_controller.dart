import 'package:material_ui/material_ui.dart';

import '../models/alert.dart';
import '../models/checkpoint.dart';
import '../models/enums.dart';
import '../models/guard.dart';
import '../models/incident.dart';
import '../models/patrol_round.dart';
import '../models/scan_event.dart';
import '../models/site.dart';
import '../services/demo_seed_service.dart';
import '../services/guard_dashboard_service.dart';

/// Holds offline-first Guard dashboard state and coordinates theme mode,
/// checkpoint scans, safe manual exceptions, and incident shortcuts.
class GuardDashboardController extends ChangeNotifier {
  GuardDashboardController({
    GuardDashboardService? service,
    DemoDataset? seed,
  }) : _service = service ?? const GuardDashboardService() {
    final data = seed ?? DemoSeedService.build();
    activeGuard = data.activeGuard;
    supervisor = data.supervisor;
    site = data.site;
    checkpoints = data.checkpoints
        .where((cp) => cp.siteId == data.round.siteId)
        .toList();
    round = data.round;
    _scanEvents = data.scanEvents
        .where((ev) => ev.roundId == data.round.id)
        .toList();
    _incidents = data.incidents
        .where((inc) => inc.roundId == data.round.id)
        .toList();
    _alerts = data.alerts
        .where((alert) => alert.targetGuardId == data.activeGuard.id)
        .toList();
  }

  final GuardDashboardService _service;

  late final Guard activeGuard;
  late final Guard supervisor;
  late final Site site;
  late final List<Checkpoint> checkpoints;
  late PatrolRound round;

  late List<ScanEvent> _scanEvents;
  late List<Incident> _incidents;
  late List<Alert> _alerts;

  /// Defaults to dark mode for low-light night-shift readiness; guards can
  /// switch to high-contrast light mode anytime with one tap.
  ThemeMode _themeMode = ThemeMode.dark;

  /// Defaults to offline to clearly surface local-save behavior.
  ConnectivityStatus _connectivityStatus = ConnectivityStatus.offline;

  int _pendingSyncCount = 3;

  ThemeMode get themeMode => _themeMode;
  ConnectivityStatus get connectivityStatus => _connectivityStatus;
  int get pendingSyncCount => _pendingSyncCount;

  List<ScanEvent> get scanEvents => List.unmodifiable(_scanEvents);
  List<Incident> get incidents => List.unmodifiable(_incidents);
  List<Alert> get alerts => List.unmodifiable(_alerts);

  GuardRoundSnapshot get snapshot => _service.buildSnapshot(
        checkpoints: checkpoints,
        scanEvents: _scanEvents,
        roundId: round.id,
      );

  int get openIncidentCount =>
      _incidents.where((item) => item.status != IncidentStatus.closed).length;

  int get unreadAlertCount =>
      _alerts.where((item) => item.status == AlertStatus.unread).length;

  void toggleThemeMode() {
    _themeMode =
        _themeMode == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark;
    notifyListeners();
  }

  void setConnectivityStatus(ConnectivityStatus status) {
    _connectivityStatus = status;
    if (status == ConnectivityStatus.online) {
      _pendingSyncCount = 0;
    }
    notifyListeners();
  }

  ScanEvent? recordCheckpointScan({
    required Checkpoint checkpoint,
    required ScanMethod method,
    String? rawTagValue,
    String? note,
  }) {
    if (round.isLockedForGuard) return null;

    if (round.status == PatrolRoundStatus.assigned) {
      final now = DateTime.now().toUtc();
      round = round.copyWith(
        status: PatrolRoundStatus.inProgress,
        startedAt: round.startedAt ?? now,
        updatedAt: now,
      );
    }

    final event = _service.createScanEvent(
      round: round,
      checkpoint: checkpoint,
      guardId: activeGuard.id,
      method: method,
      status: ScanStatus.scanned,
      rawTagValue: rawTagValue ?? checkpoint.qrPayload ?? checkpoint.code,
      note: note,
    );

    _scanEvents.add(event);
    _pendingSyncCount++;
    notifyListeners();
    return event;
  }

  String? validateManualException({
    required ManualExceptionReason? reason,
    required String note,
    required bool supervisorReviewAcknowledged,
  }) {
    return _service.validateManualException(
      reason: reason,
      note: note,
      supervisorReviewAcknowledged: supervisorReviewAcknowledged,
    );
  }

  ScanEvent? submitManualException({
    required Checkpoint checkpoint,
    required bool skipCheckpoint,
    required ManualExceptionReason reason,
    required String note,
    required bool supervisorReviewAcknowledged,
  }) {
    if (round.isLockedForGuard) return null;

    final error = validateManualException(
      reason: reason,
      note: note,
      supervisorReviewAcknowledged: supervisorReviewAcknowledged,
    );
    if (error != null) return null;

    final status = skipCheckpoint ? ScanStatus.skipped : ScanStatus.scanned;
    final formattedNote = '${reason.label}: ${note.trim()}';

    final event = _service.createScanEvent(
      round: round,
      checkpoint: checkpoint,
      guardId: activeGuard.id,
      method: ScanMethod.manual,
      status: status,
      rawTagValue: 'MANUAL:${checkpoint.code}',
      note: formattedNote,
    );
    _scanEvents.add(event);

    final alert = _service.createExceptionAlert(
      round: round,
      checkpoint: checkpoint,
      sequence: _alerts.length + 1,
      skipped: skipCheckpoint,
      reason: reason,
    );
    _alerts.add(alert);

    _pendingSyncCount += 2;
    notifyListeners();
    return event;
  }

  Incident reportIncident({
    required IncidentCategory category,
    required IncidentSeverity severity,
    required String description,
    String? checkpointId,
  }) {
    final incident = _service.createIncident(
      round: round,
      guardId: activeGuard.id,
      sequence: _incidents.length + 1,
      category: category,
      severity: severity,
      description: description,
      checkpointId: checkpointId,
    );
    _incidents.add(incident);

    final alert = _service.maybeCreateIncidentAlert(
      incident: incident,
      round: round,
      sequence: _alerts.length + 1,
    );
    if (alert != null) {
      _alerts.add(alert);
      _pendingSyncCount++;
    }

    _pendingSyncCount++;
    notifyListeners();
    return incident;
  }
}
