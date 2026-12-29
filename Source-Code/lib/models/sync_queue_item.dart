import 'enums.dart';

/// Persistent offline queue record written transactionally alongside mutations.
/// Stores operational payloads only — never secrets, tokens, or passwords.
class SyncQueueItem {
  const SyncQueueItem({
    required this.id,
    required this.entityType,
    required this.entityId,
    required this.operation,
    required this.payloadJson,
    this.syncState = SyncState.localPending,
    this.attemptCount = 0,
    this.lastError,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String entityType;
  final String entityId;
  final String operation;
  final String payloadJson;
  final SyncState syncState;
  final int attemptCount;
  final String? lastError;
  final DateTime createdAt;
  final DateTime updatedAt;

  Map<String, Object?> toMap() => {
        'id': id,
        'entityType': entityType,
        'entityId': entityId,
        'operation': operation,
        'payloadJson': payloadJson,
        'syncState': syncState.name,
        'attemptCount': attemptCount,
        'lastError': lastError,
        'createdAt': createdAt.toUtc().toIso8601String(),
        'updatedAt': updatedAt.toUtc().toIso8601String(),
      };

  factory SyncQueueItem.fromMap(Map<String, Object?> map) => SyncQueueItem(
        id: map['id']! as String,
        entityType: map['entityType']! as String,
        entityId: map['entityId']! as String,
        operation: map['operation']! as String,
        payloadJson: map['payloadJson']! as String,
        syncState: SyncState.values.byName(
          map['syncState'] as String? ?? SyncState.localPending.name,
        ),
        attemptCount: map['attemptCount'] as int? ?? 0,
        lastError: map['lastError'] as String?,
        createdAt: DateTime.parse(map['createdAt']! as String).toUtc(),
        updatedAt: DateTime.parse(map['updatedAt']! as String).toUtc(),
      );
}
