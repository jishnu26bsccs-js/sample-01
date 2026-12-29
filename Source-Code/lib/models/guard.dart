import 'enums.dart';

class Guard {
  const Guard({
    required this.id,
    required this.code,
    required this.fullName,
    required this.role,
    this.phone,
    this.assignedSiteId,
    this.isActive = true,
    required this.createdAt,
    required this.updatedAt,
  });

  /// Stable UUID v4 primary key.
  final String id;

  /// Immutable employee/badge code (e.g. GRD-001).
  final String code;
  final String fullName;
  final GuardRole role;
  final String? phone;
  final String? assignedSiteId;
  final bool isActive;
  final DateTime createdAt;
  final DateTime updatedAt;

  Guard copyWith({
    String? fullName,
    GuardRole? role,
    String? phone,
    String? assignedSiteId,
    bool? isActive,
    DateTime? updatedAt,
  }) {
    return Guard(
      id: id,
      code: code,
      fullName: fullName ?? this.fullName,
      role: role ?? this.role,
      phone: phone ?? this.phone,
      assignedSiteId: assignedSiteId ?? this.assignedSiteId,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, Object?> toMap() => {
        'id': id,
        'code': code,
        'fullName': fullName,
        'role': role.name,
        'phone': phone,
        'assignedSiteId': assignedSiteId,
        'isActive': isActive ? 1 : 0,
        'createdAt': createdAt.toUtc().toIso8601String(),
        'updatedAt': updatedAt.toUtc().toIso8601String(),
      };

  factory Guard.fromMap(Map<String, Object?> map) => Guard(
        id: map['id']! as String,
        code: map['code']! as String,
        fullName: map['fullName']! as String,
        role: GuardRole.values.byName(map['role']! as String),
        phone: map['phone'] as String?,
        assignedSiteId: map['assignedSiteId'] as String?,
        isActive: (map['isActive'] as int? ?? 1) == 1,
        createdAt: DateTime.parse(map['createdAt']! as String).toUtc(),
        updatedAt: DateTime.parse(map['updatedAt']! as String).toUtc(),
      );
}
