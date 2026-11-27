const List<String> monthNames = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];

const List<String> weekdayNames = [
  'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun',
];

String _two(int value) => value.toString().padLeft(2, '0');

/// Running-clock style: `01:05:09`.
String formatClock(Duration duration) =>
    '${_two(duration.inHours)}:${_two(duration.inMinutes % 60)}:'
    '${_two(duration.inSeconds % 60)}';

/// Compact style for totals: `2h 05m`, `45m`, `30s`, `0m`.
String formatDuration(Duration duration) {
  if (duration.inSeconds <= 0) return '0m';
  if (duration.inMinutes == 0) return '${duration.inSeconds}s';
  if (duration.inHours == 0) return '${duration.inMinutes}m';
  return '${duration.inHours}h ${_two(duration.inMinutes % 60)}m';
}

/// `Fri, 27 Nov 2026`
String formatDate(DateTime date) =>
    '${weekdayNames[date.weekday - 1]}, ${date.day} '
    '${monthNames[date.month - 1]} ${date.year}';

/// `27 Nov`
String formatShortDate(DateTime date) =>
    '${date.day} ${monthNames[date.month - 1]}';

/// "Today", "Yesterday", or the full date.
String formatDayLabel(DateTime date, DateTime now) {
  final today = DateTime(now.year, now.month, now.day);
  final day = DateTime(date.year, date.month, date.day);
  if (day == today) return 'Today';
  if (day == DateTime(now.year, now.month, now.day - 1)) return 'Yesterday';
  return formatDate(date);
}

/// 24-hour `HH:mm`, used where no UI context is available.
String formatHourMinute(DateTime time) =>
    '${_two(time.hour)}:${_two(time.minute)}';

String formatIsoDate(DateTime date) =>
    '${date.year}-${_two(date.month)}-${_two(date.day)}';

const List<String> fullMonthNames = [
  'January', 'February', 'March', 'April', 'May', 'June', 'July',
  'August', 'September', 'October', 'November', 'December',
];
