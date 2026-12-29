import 'dart:convert';

/// Recurring patrol shift schedule configured by a Supervisor.
/// Uses minutes since midnight (`0..1439`) and ISO weekdays (`1 = Mon .. 7 = Sun`).
class ShiftSchedule {
  const ShiftSchedule({
    required this.id,
    required this.code,
    required this.siteId,
    required this.assignedGuardId,
    required this.name,
    required this.startMinutes,
    required this.endMinutes,
    required this.daysOfWeek,
    required this.roundIntervalMinutes,
    this.isActive = true,
    required this.createdAt,
    required this.updatedAt,
  });

  /// Stable UUID v4 primary key.
  final String id;

  /// Immutable schedule code (e.g. SCH-N-01).
  final String code;
  final String siteId;
  final String assignedGuardId;
  final String name;
  final int startMinutes;
  final int endMinutes;

  /// Sorted unique ISO weekdays (`1 = Mon .. 7 = Sun`).
  final List<int> daysOfWeek;
  final int roundIntervalMinutes;
  final bool isActive;
  final DateTime createdAt;
  final DateTime updatedAt;

  /// True when the shift crosses midnight (e.g. 22:00 – 06:00).
  bool get isOvernight => endMinutes < startMinutes;

  /// Total shift duration in minutes.
  int get durationMinutes => isOvernight
      ? (1440 - startMinutes) + endMinutes
      : endMinutes - startMinutes;

  static const Map<int, String> weekdayLabels = {
    1: 'Mon',
    2: 'Tue',
    3: 'Wed',
    4: 'Thu',
    5: 'Fri',
    6: 'Sat',
    7: 'Sun',
  };

  String get daysSummary {
    final sorted = [...daysOfWeek]..sort();
    if (sorted.length == 7) return 'Every day';
    if (sorted.length == 5 &&
        sorted.first == 1 &&
        sorted.last == 5) {
      return 'Mon–Fri';
    }
    return sorted.map((d) => weekdayLabels[d] ?? '$d').join(', ');
  }

  ShiftSchedule copyWith({
    String? code,
    String? siteId,
    String? assignedGuardId,
    String? name,
    int? startMinutes,
    int? endMinutes,
    List<int>? daysOfWeek,
    int? roundIntervalMinutes,
    bool? isActive,
    DateTime? updatedAt,
  }) {
    return ShiftSchedule(
      id: id,
      code: code ?? this.code,
      siteId: siteId ?? this.siteId,
      assignedGuardId: assignedGuardId ?? this.assignedGuardId,
      name: name ?? this.name,
      startMinutes: startMinutes ?? this.startMinutes,
      endMinutes: endMinutes ?? this.endMinutes,
      daysOfWeek: daysOfWeek ?? this.daysOfWeek,
      roundIntervalMinutes: roundIntervalMinutes ?? this.roundIntervalMinutes,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, Object?> toMap() => {
        'id': id,
        'code': code,
        'siteId': siteId,
        'assignedGuardId': assignedGuardId,
        'name': name,
        'startMinutes': startMinutes,
        'endMinutes': endMinutes,
        'daysOfWeekJson': jsonEncode(daysOfWeek),
        'roundIntervalMinutes': roundIntervalMinutes,
        'isActive': isActive ? 1 : 0,
        'createdAt': createdAt.toUtc().toIso8601String(),
        'updatedAt': updatedAt.toUtc().toIso8601String(),
      };

  factory ShiftSchedule.fromMap(Map<String, Object?> map) {
    final rawDays = map['daysOfWeekJson'] as String? ?? '[]';
    final decoded = (jsonDecode(rawDays) as List<dynamic>)
        .map((item) => item as int)
        .toList()
      ..sort();
    return ShiftSchedule(
      id: map['id']! as String,
      code: map['code']! as String,
      siteId: map['siteId']! as String,
      assignedGuardId: map['assignedGuardId']! as String,
      name: map['name']! as String,
      startMinutes: map['startMinutes']! as int,
      endMinutes: map['endMinutes']! as int,
      daysOfWeek: decoded,
      roundIntervalMinutes: map['roundIntervalMinutes']! as int,
      isActive: (map['isActive'] as int? ?? 1) == 1,
      createdAt: DateTime.parse(map['createdAt']! as String).toUtc(),
      updatedAt: DateTime.parse(map['updatedAt']! as String).toUtc(),
    );
  }
}
