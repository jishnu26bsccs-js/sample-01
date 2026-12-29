import '../models/checkpoint.dart';
import '../models/enums.dart';
import '../models/guard.dart';
import '../models/shift_schedule.dart';
import 'timestamp_formatter.dart';

/// Pure validation service preventing duplicate checkpoints and overlapping
/// recurring shift schedules (including overnight wraparound shifts).
class SupervisorValidationService {
  const SupervisorValidationService();

  static const int minRoundIntervalMinutes = 15;
  static const int maxRoundIntervalMinutes = 480;
  static const int _minutesPerWeek = 7 * 1440;

  /// Returns a list of validation error messages (empty when valid).
  List<String> validateCheckpoint({
    String? editingCheckpointId,
    required String code,
    required String name,
    required String siteId,
    required int? sequenceOrder,
    int? windowStartMinutes,
    int? windowEndMinutes,
    String? qrPayload,
    String? nfcTagUid,
    required List<Checkpoint> existingCheckpoints,
    required Set<String> validSiteIds,
  }) {
    final errors = <String>[];
    final normCode = code.trim().toUpperCase();
    final normName = name.trim().toLowerCase();
    final normQr = qrPayload?.trim().toLowerCase();
    final normNfc = nfcTagUid?.trim().toLowerCase();

    if (!validSiteIds.contains(siteId)) {
      errors.add('Select a valid site.');
    }
    if (normCode.length < 2) {
      errors.add('Checkpoint code must be at least 2 characters.');
    }
    if (name.trim().length < 3) {
      errors.add('Checkpoint name must be at least 3 characters.');
    }
    if (sequenceOrder == null || sequenceOrder < 1) {
      errors.add('Route order must be a positive number (1 or higher).');
    }

    // Permitted time window validation
    final hasStart = windowStartMinutes != null;
    final hasEnd = windowEndMinutes != null;
    if (hasStart != hasEnd) {
      errors.add('Provide both start and end times for the permitted window.');
    } else if (hasStart && hasEnd && windowStartMinutes == windowEndMinutes) {
      errors.add('Permitted window start and end times cannot be identical.');
    }

    for (final existing in existingCheckpoints) {
      if (existing.id == editingCheckpointId) continue;

      if (normCode.isNotEmpty && existing.code.trim().toUpperCase() == normCode) {
        errors.add('Duplicate checkpoint code "$normCode" (used by ${existing.name}).');
      }

      if (!existing.isActive) continue;

      if (existing.siteId == siteId) {
        if (normName.isNotEmpty && existing.name.trim().toLowerCase() == normName) {
          errors.add(
            'Duplicate name "${name.trim()}" already exists at this site (${existing.code}).',
          );
        }
        if (sequenceOrder != null && existing.sequenceOrder == sequenceOrder) {
          errors.add(
            'Duplicate route order #$sequenceOrder at this site (assigned to ${existing.code} · ${existing.name}).',
          );
        }
      }

      if (normQr != null &&
          normQr.isNotEmpty &&
          existing.qrPayload?.trim().toLowerCase() == normQr) {
        errors.add('Duplicate QR payload already bound to ${existing.code}.');
      }

      if (normNfc != null &&
          normNfc.isNotEmpty &&
          existing.nfcTagUid?.trim().toLowerCase() == normNfc) {
        errors.add('Duplicate NFC tag UID already bound to ${existing.code}.');
      }
    }

    return errors;
  }

  /// Validates recurring shift schedule rules and checks for overlapping
  /// windows across active schedules (handles overnight shifts cleanly).
  List<String> validateShiftSchedule({
    String? editingScheduleId,
    required String code,
    required String name,
    required String siteId,
    required String assignedGuardId,
    required int startMinutes,
    required int endMinutes,
    required List<int> daysOfWeek,
    required int roundIntervalMinutes,
    required List<ShiftSchedule> existingSchedules,
    required List<Guard> guards,
    required Set<String> validSiteIds,
  }) {
    final errors = <String>[];
    final normCode = code.trim().toUpperCase();
    final uniqueDays = daysOfWeek.where((d) => d >= 1 && d <= 7).toSet().toList()
      ..sort();

    if (normCode.length < 2) {
      errors.add('Schedule code must be at least 2 characters.');
    }
    if (name.trim().length < 3) {
      errors.add('Schedule name must be at least 3 characters.');
    }
    if (!validSiteIds.contains(siteId)) {
      errors.add('Select a valid site.');
    }

    Guard? guard;
    for (final candidate in guards) {
      if (candidate.id == assignedGuardId) {
        guard = candidate;
        break;
      }
    }
    if (guard == null || !guard.isActive || guard.role != GuardRole.guard) {
      errors.add('Assign an active Guard to this recurring schedule.');
    }

    if (uniqueDays.isEmpty) {
      errors.add('Select at least one recurring weekday (Mon–Sun).');
    }
    if (startMinutes == endMinutes) {
      errors.add('Shift start and end times cannot be identical.');
    }
    if (roundIntervalMinutes < minRoundIntervalMinutes ||
        roundIntervalMinutes > maxRoundIntervalMinutes) {
      errors.add(
        'Round interval must be between $minRoundIntervalMinutes and $maxRoundIntervalMinutes minutes.',
      );
    }

    if (uniqueDays.isEmpty || startMinutes == endMinutes) {
      for (final existing in existingSchedules) {
        if (existing.id == editingScheduleId) continue;
        if (normCode.isNotEmpty && existing.code.trim().toUpperCase() == normCode) {
          errors.add('Duplicate schedule code "$normCode" already exists.');
        }
      }
      return errors;
    }

    final candidateIntervals = _expandWeeklyIntervals(
      daysOfWeek: uniqueDays,
      startMinutes: startMinutes,
      endMinutes: endMinutes,
    );

    for (final existing in existingSchedules) {
      if (existing.id == editingScheduleId) continue;

      if (normCode.isNotEmpty && existing.code.trim().toUpperCase() == normCode) {
        errors.add(
          'Duplicate schedule code "$normCode" (used by ${existing.name}).',
        );
      }

      if (!existing.isActive) continue;

      final existingIntervals = _expandWeeklyIntervals(
        daysOfWeek: existing.daysOfWeek,
        startMinutes: existing.startMinutes,
        endMinutes: existing.endMinutes,
      );

      final overlapDay = _firstOverlappingDay(
        candidateIntervals,
        existingIntervals,
      );
      if (overlapDay == null) continue;

      final dayLabel = ShiftSchedule.weekdayLabels[overlapDay] ?? 'Day $overlapDay';
      final windowLabel = TimestampFormatter.formatMinuteWindow(
        existing.startMinutes,
        existing.endMinutes,
      );

      if (existing.assignedGuardId == assignedGuardId) {
        final guardLabel = guard?.fullName ?? 'Selected guard';
        errors.add(
          'Overlapping round for $guardLabel: conflicts with ${existing.code} '
          '(${existing.name}) on $dayLabel ($windowLabel).',
        );
      } else if (existing.siteId == siteId &&
          existing.startMinutes == startMinutes &&
          existing.endMinutes == endMinutes) {
        errors.add(
          'Duplicate shift window at this site: matches ${existing.code} '
          '(${existing.name}) on $dayLabel ($windowLabel).',
        );
      }
    }

    return errors;
  }

  /// Expands a recurring schedule into normalized `[start, end)` minute ranges
  /// within the week `[0, 10080)` so overnight shifts split across midnight cleanly.
  List<_MinuteRange> _expandWeeklyIntervals({
    required List<int> daysOfWeek,
    required int startMinutes,
    required int endMinutes,
  }) {
    final ranges = <_MinuteRange>[];
    final isOvernight = endMinutes < startMinutes;

    for (final day in daysOfWeek) {
      final dayOffset = (day - 1) * 1440;
      if (!isOvernight) {
        ranges.add(_MinuteRange(dayOffset + startMinutes, dayOffset + endMinutes));
      } else {
        // Part 1: startMinutes -> 24:00 of `day`
        ranges.add(_MinuteRange(dayOffset + startMinutes, dayOffset + 1440));
        // Part 2: 00:00 -> endMinutes of next day (wraps Sun -> Mon)
        final nextStart = (dayOffset + 1440) % _minutesPerWeek;
        ranges.add(_MinuteRange(nextStart, nextStart + endMinutes));
      }
    }
    return ranges;
  }

  int? _firstOverlappingDay(
    List<_MinuteRange> a,
    List<_MinuteRange> b,
  ) {
    for (final ra in a) {
      for (final rb in b) {
        if (ra.start < rb.end && rb.start < ra.end) {
          return (ra.start ~/ 1440) + 1;
        }
      }
    }
    return null;
  }
}

class _MinuteRange {
  const _MinuteRange(this.start, this.end);
  final int start;
  final int end;
}
