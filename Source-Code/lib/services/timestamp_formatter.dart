/// Produces clear, unambiguous local timestamps and due-time countdowns
/// suited for quick scanning during patrol rounds.
abstract final class TimestampFormatter {
  static const _months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  /// e.g. `13:45` (24-hour local time avoids AM/PM ambiguity on night shifts).
  static String formatTime24(DateTime dateTime) {
    final local = dateTime.toLocal();
    final hh = local.hour.toString().padLeft(2, '0');
    final mm = local.minute.toString().padLeft(2, '0');
    return '$hh:$mm';
  }

  /// e.g. `24 Dec`
  static String formatDateShort(DateTime dateTime) {
    final local = dateTime.toLocal();
    return '${local.day} ${_months[local.month - 1]}';
  }

  /// e.g. `24 Dec · 13:45`
  static String formatDateTime(DateTime dateTime) {
    return '${formatDateShort(dateTime)} · ${formatTime24(dateTime)}';
  }

  static bool isOverdue(DateTime dueAt, {DateTime? now}) {
    return (now ?? DateTime.now()).isAfter(dueAt);
  }

  static bool isDueSoon(
    DateTime dueAt, {
    DateTime? now,
    Duration threshold = const Duration(minutes: 20),
  }) {
    final current = now ?? DateTime.now();
    if (current.isAfter(dueAt)) return false;
    return dueAt.difference(current) <= threshold;
  }

  /// e.g. `Due in 18 min`, `Due in 1 hr 15 min`, or `Overdue by 12 min`.
  static String formatDueStatus(DateTime dueAt, {DateTime? now}) {
    final current = now ?? DateTime.now();
    final diff = dueAt.difference(current);
    if (diff.isNegative) {
      return 'Overdue by ${_formatDurationCompact(diff.abs())}';
    }
    if (diff.inMinutes == 0) {
      return 'Due now';
    }
    return 'Due in ${_formatDurationCompact(diff)}';
  }

  static String _formatDurationCompact(Duration duration) {
    final totalMinutes = duration.inMinutes;
    if (totalMinutes < 60) {
      return '$totalMinutes min';
    }
    final hours = totalMinutes ~/ 60;
    final minutes = totalMinutes % 60;
    if (minutes == 0) {
      return '$hours hr';
    }
    return '$hours hr $minutes min';
  }

  /// Formats minutes-since-midnight (`0..1439`) as `22:00` or `06:30`.
  static String formatMinutesOfDay(int minutes) {
    final normalized = ((minutes % 1440) + 1440) % 1440;
    final hh = (normalized ~/ 60).toString().padLeft(2, '0');
    final mm = (normalized % 60).toString().padLeft(2, '0');
    return '$hh:$mm';
  }

  /// Formats a permitted window or shift span, e.g. `22:00 – 06:00`.
  static String formatMinuteWindow(int startMinutes, int endMinutes) {
    return '${formatMinutesOfDay(startMinutes)} – ${formatMinutesOfDay(endMinutes)}';
  }

  /// Formats sync age clearly, e.g. `Just now`, `4 min ago`, `1 hr 15 min ago`.
  static String formatRelativeAge(DateTime timestamp, {DateTime? now}) {
    final diff = (now ?? DateTime.now()).difference(timestamp);
    if (diff.inSeconds < 60) {
      return 'Just now';
    }
    return '${_formatDurationCompact(diff)} ago';
  }
}
