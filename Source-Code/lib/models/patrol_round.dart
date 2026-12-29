import 'enums.dart';

class PatrolRound {
  const PatrolRound({
    required this.id,
    required this.code,
    required this.siteId,
    required this.assignedGuardId,
    required this.assignedByGuardId,
    this.scheduleId,
    required this.dueAt,
    this.gracePeriodMinutes = 10,
    this.startedAt,
    this.submittedAt,
    this.reviewedAt,
    this.reviewedByGuardId,
    this.cancelledAt,
    this.cancelledByGuardId,
    this.cancellationReason,
    required this.status,
    this.closingNote,
    this.reviewSummary,
    this.parentRoundId,
    required this.createdAt,
    required this.updatedAt,
  });

  /// Stable UUID v4 primary key.
  final String id;

  /// Immutable round code (e.g. RND-20261224-001).
  final String code;
  final String siteId;
  final String assignedGuardId;
  final String assignedByGuardId;
  final String? scheduleId;
  final DateTime dueAt;
  final int gracePeriodMinutes;
  final DateTime? startedAt;
  final DateTime? submittedAt;
  final DateTime? reviewedAt;
  final String? reviewedByGuardId;
  final DateTime? cancelledAt;
  final String? cancelledByGuardId;
  final String? cancellationReason;
  final PatrolRoundStatus status;
  final String? closingNote;
  final String? reviewSummary;
  final String? parentRoundId;
  final DateTime createdAt;
  final DateTime updatedAt;

  bool get isLockedForGuard =>
      status == PatrolRoundStatus.submitted ||
      status == PatrolRoundStatus.submittedMissed ||
      status == PatrolRoundStatus.reviewed ||
      status == PatrolRoundStatus.cancelled ||
      status == PatrolRoundStatus.closed;

  DateTime get dueWithGraceUtc =>
      dueAt.toUtc().add(Duration(minutes: gracePeriodMinutes));

  PatrolRound copyWith({
    DateTime? startedAt,
    DateTime? submittedAt,
    DateTime? reviewedAt,
    String? reviewedByGuardId,
    DateTime? cancelledAt,
    String? cancelledByGuardId,
    String? cancellationReason,
    int? gracePeriodMinutes,
    PatrolRoundStatus? status,
    String? closingNote,
    String? reviewSummary,
    DateTime? updatedAt,
  }) {
    return PatrolRound(
      id: id,
      code: code,
      siteId: siteId,
      assignedGuardId: assignedGuardId,
      assignedByGuardId: assignedByGuardId,
      scheduleId: scheduleId,
      dueAt: dueAt,
      gracePeriodMinutes: gracePeriodMinutes ?? this.gracePeriodMinutes,
      startedAt: startedAt ?? this.startedAt,
      submittedAt: submittedAt ?? this.submittedAt,
      reviewedAt: reviewedAt ?? this.reviewedAt,
      reviewedByGuardId: reviewedByGuardId ?? this.reviewedByGuardId,
      cancelledAt: cancelledAt ?? this.cancelledAt,
      cancelledByGuardId: cancelledByGuardId ?? this.cancelledByGuardId,
      cancellationReason: cancellationReason ?? this.cancellationReason,
      status: status ?? this.status,
      closingNote: closingNote ?? this.closingNote,
      reviewSummary: reviewSummary ?? this.reviewSummary,
      parentRoundId: parentRoundId,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, Object?> toMap() => {
        'id': id,
        'code': code,
        'siteId': siteId,
        'assignedGuardId': assignedGuardId,
        'assignedByGuardId': assignedByGuardId,
        'scheduleId': scheduleId,
        'dueAt': dueAt.toUtc().toIso8601String(),
        'gracePeriodMinutes': gracePeriodMinutes,
        'startedAt': startedAt?.toUtc().toIso8601String(),
        'submittedAt': submittedAt?.toUtc().toIso8601String(),
        'reviewedAt': reviewedAt?.toUtc().toIso8601String(),
        'reviewedByGuardId': reviewedByGuardId,
        'cancelledAt': cancelledAt?.toUtc().toIso8601String(),
        'cancelledByGuardId': cancelledByGuardId,
        'cancellationReason': cancellationReason,
        'status': status.name,
        'closingNote': closingNote,
        'reviewSummary': reviewSummary,
        'parentRoundId': parentRoundId,
        'createdAt': createdAt.toUtc().toIso8601String(),
        'updatedAt': updatedAt.toUtc().toIso8601String(),
      };

  factory PatrolRound.fromMap(Map<String, Object?> map) => PatrolRound(
        id: map['id']! as String,
        code: map['code']! as String,
        siteId: map['siteId']! as String,
        assignedGuardId: map['assignedGuardId']! as String,
        assignedByGuardId: map['assignedByGuardId']! as String,
        scheduleId: map['scheduleId'] as String?,
        dueAt: DateTime.parse(map['dueAt']! as String).toUtc(),
        gracePeriodMinutes: map['gracePeriodMinutes'] as int? ?? 10,
        startedAt: map['startedAt'] != null
            ? DateTime.parse(map['startedAt']! as String).toUtc()
            : null,
        submittedAt: map['submittedAt'] != null
            ? DateTime.parse(map['submittedAt']! as String).toUtc()
            : null,
        reviewedAt: map['reviewedAt'] != null
            ? DateTime.parse(map['reviewedAt']! as String).toUtc()
            : null,
        reviewedByGuardId: map['reviewedByGuardId'] as String?,
        cancelledAt: map['cancelledAt'] != null
            ? DateTime.parse(map['cancelledAt']! as String).toUtc()
            : null,
        cancelledByGuardId: map['cancelledByGuardId'] as String?,
        cancellationReason: map['cancellationReason'] as String?,
        status: PatrolRoundStatus.values.byName(map['status']! as String),
        closingNote: map['closingNote'] as String?,
        reviewSummary: map['reviewSummary'] as String?,
        parentRoundId: map['parentRoundId'] as String?,
        createdAt: DateTime.parse(map['createdAt']! as String).toUtc(),
        updatedAt: DateTime.parse(map['updatedAt']! as String).toUtc(),
      );
}
