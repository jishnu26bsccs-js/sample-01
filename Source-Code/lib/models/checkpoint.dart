class Checkpoint {
  const Checkpoint({
    required this.id,
    required this.code,
    required this.siteId,
    required this.name,
    this.locationHint,
    required this.sequenceOrder,
    this.windowStartMinutes,
    this.windowEndMinutes,
    this.qrPayload,
    this.nfcTagUid,
    this.isMandatory = true,
    this.isActive = true,
    required this.createdAt,
    required this.updatedAt,
  });

  /// Stable UUID v4 primary key.
  final String id;

  /// Immutable business code (e.g. CP-N-01).
  final String code;
  final String siteId;
  final String name;
  final String? locationHint;
  final int sequenceOrder;

  /// Permitted scan window start (minutes since midnight, 0..1439).
  final int? windowStartMinutes;

  /// Permitted scan window end (minutes since midnight, 0..1439).
  /// When less than [windowStartMinutes], the window wraps overnight.
  final int? windowEndMinutes;
  final String? qrPayload;
  final String? nfcTagUid;
  final bool isMandatory;
  final bool isActive;
  final DateTime createdAt;
  final DateTime updatedAt;

  bool get hasTimeWindow =>
      windowStartMinutes != null && windowEndMinutes != null;

  bool get isOvernightWindow =>
      hasTimeWindow && windowEndMinutes! < windowStartMinutes!;

  Checkpoint copyWith({
    String? code,
    String? siteId,
    String? name,
    String? locationHint,
    int? sequenceOrder,
    int? windowStartMinutes,
    int? windowEndMinutes,
    bool clearTimeWindow = false,
    String? qrPayload,
    String? nfcTagUid,
    bool? isMandatory,
    bool? isActive,
    DateTime? updatedAt,
  }) {
    return Checkpoint(
      id: id,
      code: code ?? this.code,
      siteId: siteId ?? this.siteId,
      name: name ?? this.name,
      locationHint: locationHint ?? this.locationHint,
      sequenceOrder: sequenceOrder ?? this.sequenceOrder,
      windowStartMinutes: clearTimeWindow
          ? null
          : (windowStartMinutes ?? this.windowStartMinutes),
      windowEndMinutes: clearTimeWindow
          ? null
          : (windowEndMinutes ?? this.windowEndMinutes),
      qrPayload: qrPayload ?? this.qrPayload,
      nfcTagUid: nfcTagUid ?? this.nfcTagUid,
      isMandatory: isMandatory ?? this.isMandatory,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, Object?> toMap() => {
        'id': id,
        'code': code,
        'siteId': siteId,
        'name': name,
        'locationHint': locationHint,
        'sequenceOrder': sequenceOrder,
        'windowStartMinutes': windowStartMinutes,
        'windowEndMinutes': windowEndMinutes,
        'qrPayload': qrPayload,
        'nfcTagUid': nfcTagUid,
        'isMandatory': isMandatory ? 1 : 0,
        'isActive': isActive ? 1 : 0,
        'createdAt': createdAt.toUtc().toIso8601String(),
        'updatedAt': updatedAt.toUtc().toIso8601String(),
      };

  factory Checkpoint.fromMap(Map<String, Object?> map) => Checkpoint(
        id: map['id']! as String,
        code: map['code']! as String,
        siteId: map['siteId']! as String,
        name: map['name']! as String,
        locationHint: map['locationHint'] as String?,
        sequenceOrder: map['sequenceOrder']! as int,
        windowStartMinutes: map['windowStartMinutes'] as int?,
        windowEndMinutes: map['windowEndMinutes'] as int?,
        qrPayload: map['qrPayload'] as String?,
        nfcTagUid: map['nfcTagUid'] as String?,
        isMandatory: (map['isMandatory'] as int? ?? 1) == 1,
        isActive: (map['isActive'] as int? ?? 1) == 1,
        createdAt: DateTime.parse(map['createdAt']! as String).toUtc(),
        updatedAt: DateTime.parse(map['updatedAt']! as String).toUtc(),
      );
}
