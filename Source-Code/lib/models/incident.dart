import 'dart:convert';

import 'enums.dart';

class Incident {
  const Incident({
    required this.id,
    required this.code,
    this.roundId,
    required this.siteId,
    this.checkpointId,
    required this.reportedByGuardId,
    required this.category,
    required this.severity,
    required this.description,
    this.photoPaths = const [],
    required this.status,
    required this.occurredAt,
    required this.createdAt,
    required this.updatedAt,
  });

  /// Stable UUID v4 primary key.
  final String id;

  /// Immutable incident code (e.g. INC-20261224-001).
  final String code;
  final String? roundId;
  final String siteId;
  final String? checkpointId;
  final String reportedByGuardId;
  final IncidentCategory category;
  final IncidentSeverity severity;
  final String description;
  final List<String> photoPaths;
  final IncidentStatus status;
  final DateTime occurredAt;
  final DateTime createdAt;
  final DateTime updatedAt;

  Incident copyWith({
    IncidentStatus? status,
    List<String>? photoPaths,
    DateTime? updatedAt,
  }) {
    return Incident(
      id: id,
      code: code,
      roundId: roundId,
      siteId: siteId,
      checkpointId: checkpointId,
      reportedByGuardId: reportedByGuardId,
      category: category,
      severity: severity,
      description: description,
      photoPaths: photoPaths ?? this.photoPaths,
      status: status ?? this.status,
      occurredAt: occurredAt,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, Object?> toMap() => {
        'id': id,
        'code': code,
        'roundId': roundId,
        'siteId': siteId,
        'checkpointId': checkpointId,
        'reportedByGuardId': reportedByGuardId,
        'category': category.name,
        'severity': severity.name,
        'description': description,
        'photoPathsJson': jsonEncode(photoPaths),
        'status': status.name,
        'occurredAt': occurredAt.toUtc().toIso8601String(),
        'createdAt': createdAt.toUtc().toIso8601String(),
        'updatedAt': updatedAt.toUtc().toIso8601String(),
      };

  factory Incident.fromMap(Map<String, Object?> map) {
    final rawPhotos = map['photoPathsJson'] as String? ?? '[]';
    final decoded = (jsonDecode(rawPhotos) as List<dynamic>)
        .map((item) => item.toString())
        .toList();
    return Incident(
      id: map['id']! as String,
      code: map['code']! as String,
      roundId: map['roundId'] as String?,
      siteId: map['siteId']! as String,
      checkpointId: map['checkpointId'] as String?,
      reportedByGuardId: map['reportedByGuardId']! as String,
      category: IncidentCategory.values.byName(map['category']! as String),
      severity: IncidentSeverity.values.byName(map['severity']! as String),
      description: map['description']! as String,
      photoPaths: decoded,
      status: IncidentStatus.values.byName(map['status']! as String),
      occurredAt: DateTime.parse(map['occurredAt']! as String).toUtc(),
      createdAt: DateTime.parse(map['createdAt']! as String).toUtc(),
      updatedAt: DateTime.parse(map['updatedAt']! as String).toUtc(),
    );
  }
}
