import 'enums.dart';

class Alert {
  const Alert({
    required this.id,
    required this.code,
    required this.type,
    required this.severity,
    required this.siteId,
    this.roundId,
    this.checkpointId,
    this.incidentId,
    this.targetGuardId,
    required this.message,
    required this.status,
    this.dedupeKey,
    this.deliveryChannel = AlertDeliveryChannel.localReminder,
    this.disposition,
    this.acknowledgedByGuardId,
    this.acknowledgedAt,
    this.resolvedByGuardId,
    this.resolvedAt,
    this.reviewNote,
    required this.createdAt,
    required this.updatedAt,
  });

  /// Stable UUID v4 primary key.
  final String id;

  /// Immutable alert code (e.g. ALT-20261224-001).
  final String code;
  final AlertType type;
  final AlertSeverity severity;
  final String siteId;
  final String? roundId;
  final String? checkpointId;
  final String? incidentId;
  final String? targetGuardId;
  final String message;
  final AlertStatus status;

  /// Unique deduplication key (e.g. `missed:<roundId>:<checkpointId>`) so at
  /// most one missed-checkpoint alert is issued per checkpoint per round.
  final String? dedupeKey;

  /// Distinguishes on-device local reminders from remote real-time delivery.
  final AlertDeliveryChannel deliveryChannel;
  final ReviewDisposition? disposition;
  final String? acknowledgedByGuardId;
  final DateTime? acknowledgedAt;
  final String? resolvedByGuardId;
  final DateTime? resolvedAt;
  final String? reviewNote;
  final DateTime createdAt;
  final DateTime updatedAt;

  Alert copyWith({
    AlertStatus? status,
    ReviewDisposition? disposition,
    String? acknowledgedByGuardId,
    DateTime? acknowledgedAt,
    String? resolvedByGuardId,
    DateTime? resolvedAt,
    String? reviewNote,
    DateTime? updatedAt,
  }) {
    return Alert(
      id: id,
      code: code,
      type: type,
      severity: severity,
      siteId: siteId,
      roundId: roundId,
      checkpointId: checkpointId,
      incidentId: incidentId,
      targetGuardId: targetGuardId,
      message: message,
      status: status ?? this.status,
      dedupeKey: dedupeKey,
      deliveryChannel: deliveryChannel,
      disposition: disposition ?? this.disposition,
      acknowledgedByGuardId:
          acknowledgedByGuardId ?? this.acknowledgedByGuardId,
      acknowledgedAt: acknowledgedAt ?? this.acknowledgedAt,
      resolvedByGuardId: resolvedByGuardId ?? this.resolvedByGuardId,
      resolvedAt: resolvedAt ?? this.resolvedAt,
      reviewNote: reviewNote ?? this.reviewNote,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, Object?> toMap() => {
        'id': id,
        'code': code,
        'type': type.name,
        'severity': severity.name,
        'siteId': siteId,
        'roundId': roundId,
        'checkpointId': checkpointId,
        'incidentId': incidentId,
        'targetGuardId': targetGuardId,
        'message': message,
        'status': status.name,
        'dedupeKey': dedupeKey,
        'deliveryChannel': deliveryChannel.name,
        'disposition': disposition?.name,
        'acknowledgedByGuardId': acknowledgedByGuardId,
        'acknowledgedAt': acknowledgedAt?.toUtc().toIso8601String(),
        'resolvedByGuardId': resolvedByGuardId,
        'resolvedAt': resolvedAt?.toUtc().toIso8601String(),
        'reviewNote': reviewNote,
        'createdAt': createdAt.toUtc().toIso8601String(),
        'updatedAt': updatedAt.toUtc().toIso8601String(),
      };

  factory Alert.fromMap(Map<String, Object?> map) => Alert(
        id: map['id']! as String,
        code: map['code']! as String,
        type: AlertType.values.byName(map['type']! as String),
        severity: AlertSeverity.values.byName(map['severity']! as String),
        siteId: map['siteId']! as String,
        roundId: map['roundId'] as String?,
        checkpointId: map['checkpointId'] as String?,
        incidentId: map['incidentId'] as String?,
        targetGuardId: map['targetGuardId'] as String?,
        message: map['message']! as String,
        status: AlertStatus.values.byName(map['status']! as String),
        dedupeKey: map['dedupeKey'] as String?,
        deliveryChannel: AlertDeliveryChannel.values.byName(
          map['deliveryChannel'] as String? ??
              AlertDeliveryChannel.localReminder.name,
        ),
        disposition: map['disposition'] != null
            ? ReviewDisposition.values.byName(map['disposition']! as String)
            : null,
        acknowledgedByGuardId: map['acknowledgedByGuardId'] as String?,
        acknowledgedAt: map['acknowledgedAt'] != null
            ? DateTime.parse(map['acknowledgedAt']! as String).toUtc()
            : null,
        resolvedByGuardId: map['resolvedByGuardId'] as String?,
        resolvedAt: map['resolvedAt'] != null
            ? DateTime.parse(map['resolvedAt']! as String).toUtc()
            : null,
        reviewNote: map['reviewNote'] as String?,
        createdAt: DateTime.parse(map['createdAt']! as String).toUtc(),
        updatedAt: DateTime.parse(map['updatedAt']! as String).toUtc(),
      );
}
