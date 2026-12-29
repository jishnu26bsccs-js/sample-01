import 'enums.dart';

/// Append-only audit record for a checkpoint scan or manual exception.
/// Preserves original UTC timestamp, local display time, sync state, and
/// any clock/offline anomaly flags without silently modifying timestamps.
class ScanEvent {
  const ScanEvent({
    required this.id,
    required this.roundId,
    required this.siteId,
    required this.checkpointId,
    this.expectedWindowId,
    required this.guardId,
    required this.method,
    required this.status,
    this.rawTagValue,
    this.note,
    this.photoPath,
    required this.occurredAt,
    this.localDisplayTime,
    this.syncState = SyncState.localPending,
    this.classification = CheckpointClassification.onTime,
    this.isOfflineRecorded = true,
    this.clockAnomalyFlag = false,
    this.clockAnomalyReason,
    this.isOutOfOrder = false,
    required this.createdAt,
  });

  /// Stable UUID v4 primary key.
  final String id;
  final String roundId;
  final String siteId;
  final String checkpointId;
  final String? expectedWindowId;
  final String guardId;
  final ScanMethod method;
  final ScanStatus status;
  final String? rawTagValue;
  final String? note;
  final String? photoPath;

  /// Original immutable UTC timestamp recorded at event time.
  final DateTime occurredAt;

  /// Pre-formatted local display time snapshot for consistent audit viewing.
  final String? localDisplayTime;
  final SyncState syncState;
  final CheckpointClassification classification;
  final bool isOfflineRecorded;
  final bool clockAnomalyFlag;
  final String? clockAnomalyReason;
  final bool isOutOfOrder;
  final DateTime createdAt;

  bool get needsSupervisorReview =>
      clockAnomalyFlag ||
      status == ScanStatus.skipped ||
      method == ScanMethod.manual ||
      syncState == SyncState.flaggedForReview;

  Map<String, Object?> toMap() => {
        'id': id,
        'roundId': roundId,
        'siteId': siteId,
        'checkpointId': checkpointId,
        'expectedWindowId': expectedWindowId,
        'guardId': guardId,
        'method': method.name,
        'status': status.name,
        'rawTagValue': rawTagValue,
        'note': note,
        'photoPath': photoPath,
        'occurredAt': occurredAt.toUtc().toIso8601String(),
        'localDisplayTime': localDisplayTime,
        'syncState': syncState.name,
        'classification': classification.name,
        'isOfflineRecorded': isOfflineRecorded ? 1 : 0,
        'clockAnomalyFlag': clockAnomalyFlag ? 1 : 0,
        'clockAnomalyReason': clockAnomalyReason,
        'isOutOfOrder': isOutOfOrder ? 1 : 0,
        'createdAt': createdAt.toUtc().toIso8601String(),
      };

  factory ScanEvent.fromMap(Map<String, Object?> map) => ScanEvent(
        id: map['id']! as String,
        roundId: map['roundId']! as String,
        siteId: map['siteId']! as String,
        checkpointId: map['checkpointId']! as String,
        expectedWindowId: map['expectedWindowId'] as String?,
        guardId: map['guardId']! as String,
        method: ScanMethod.values.byName(map['method']! as String),
        status: ScanStatus.values.byName(map['status']! as String),
        rawTagValue: map['rawTagValue'] as String?,
        note: map['note'] as String?,
        photoPath: map['photoPath'] as String?,
        occurredAt: DateTime.parse(map['occurredAt']! as String).toUtc(),
        localDisplayTime: map['localDisplayTime'] as String?,
        syncState: SyncState.values.byName(
          map['syncState'] as String? ?? SyncState.localPending.name,
        ),
        classification: CheckpointClassification.values.byName(
          map['classification'] as String? ??
              CheckpointClassification.onTime.name,
        ),
        isOfflineRecorded: (map['isOfflineRecorded'] as int? ?? 1) == 1,
        clockAnomalyFlag: (map['clockAnomalyFlag'] as int? ?? 0) == 1,
        clockAnomalyReason: map['clockAnomalyReason'] as String?,
        isOutOfOrder: (map['isOutOfOrder'] as int? ?? 0) == 1,
        createdAt: DateTime.parse(map['createdAt']! as String).toUtc(),
      );
}
