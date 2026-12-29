class Site {
  const Site({
    required this.id,
    required this.code,
    required this.name,
    this.address,
    required this.timezone,
    this.isActive = true,
    required this.createdAt,
    required this.updatedAt,
  });

  /// Stable UUID v4 primary key.
  final String id;

  /// Immutable business code (e.g. SITE-NORTH).
  final String code;
  final String name;
  final String? address;
  final String timezone;
  final bool isActive;
  final DateTime createdAt;
  final DateTime updatedAt;

  Site copyWith({
    String? name,
    String? address,
    String? timezone,
    bool? isActive,
    DateTime? updatedAt,
  }) {
    return Site(
      id: id,
      code: code,
      name: name ?? this.name,
      address: address ?? this.address,
      timezone: timezone ?? this.timezone,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, Object?> toMap() => {
        'id': id,
        'code': code,
        'name': name,
        'address': address,
        'timezone': timezone,
        'isActive': isActive ? 1 : 0,
        'createdAt': createdAt.toUtc().toIso8601String(),
        'updatedAt': updatedAt.toUtc().toIso8601String(),
      };

  factory Site.fromMap(Map<String, Object?> map) => Site(
        id: map['id']! as String,
        code: map['code']! as String,
        name: map['name']! as String,
        address: map['address'] as String?,
        timezone: map['timezone']! as String,
        isActive: (map['isActive'] as int? ?? 1) == 1,
        createdAt: DateTime.parse(map['createdAt']! as String).toUtc(),
        updatedAt: DateTime.parse(map['updatedAt']! as String).toUtc(),
      );
}
