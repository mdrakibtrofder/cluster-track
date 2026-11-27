import '../models/time_entry.dart';
import 'date_range.dart';
import 'format.dart';

/// One bar of the activity chart.
class StatsBucket {
  const StatsBucket({
    required this.label,
    required this.detail,
    required this.perTask,
  });

  /// Short axis label.
  final String label;

  /// Longer description, shown in tooltips.
  final String detail;

  final Map<String, Duration> perTask;

  Duration get total => sumDurations(perTask.values);
}

class StatsSummary {
  const StatsSummary({
    required this.range,
    required this.perTask,
    required this.sessionCount,
    required this.longestSession,
    required this.activeDays,
  });

  final DateRange range;

  /// Time per task id, largest first.
  final Map<String, Duration> perTask;

  /// Sessions with any time inside the range.
  final int sessionCount;

  /// Longest part of a single session that falls inside the range.
  final Duration longestSession;

  /// Calendar days in the range with at least some tracked time.
  final int activeDays;

  Duration get total => sumDurations(perTask.values);

  /// Average over the days that actually had work.
  Duration get averagePerActiveDay => activeDays == 0
      ? Duration.zero
      : Duration(microseconds: total.inMicroseconds ~/ activeDays);

  /// Share of the total for [taskId], from 0 to 1.
  double share(String taskId) {
    final all = total.inMicroseconds;
    if (all == 0) return 0;
    return (perTask[taskId]?.inMicroseconds ?? 0) / all;
  }
}

Duration sumDurations(Iterable<Duration> durations) =>
    durations.fold(Duration.zero, (sum, value) => sum + value);

/// Totals for [entries] within [range]. A session that crosses the edge of the
/// range (for example over midnight) only counts the part inside it.
StatsSummary summarize(Iterable<TimeEntry> entries, DateRange range) {
  final perTask = <String, Duration>{};
  final days = <DateTime>{};
  var sessions = 0;
  var longest = Duration.zero;

  for (final entry in entries) {
    final inside = range.overlap(entry.start, entry.end);
    if (inside == Duration.zero) continue;
    sessions++;
    if (inside > longest) longest = inside;
    perTask[entry.taskId] =
        (perTask[entry.taskId] ?? Duration.zero) + inside;

    var day = dateOnly(
      entry.start.isAfter(range.start) ? entry.start : range.start,
    );
    final stop = entry.end.isBefore(range.end) ? entry.end : range.end;
    while (day.isBefore(stop)) {
      days.add(day);
      day = addDays(day, 1);
    }
  }

  final ordered = perTask.entries.toList()
    ..sort((a, b) => b.value.compareTo(a.value));

  return StatsSummary(
    range: range,
    perTask: Map.fromEntries(ordered),
    sessionCount: sessions,
    longestSession: longest,
    activeDays: days.length,
  );
}

/// Splits [range] into chart bars: hours for a day, days for a week or month,
/// and calendar months for all time.
List<StatsBucket> buildBuckets(
  Iterable<TimeEntry> entries,
  DateRange range,
  StatsPeriod period,
) {
  final spans = <(String, String, DateRange)>[];

  switch (period) {
    case StatsPeriod.day:
      final day = range.start;
      for (var hour = 0; hour < 24; hour++) {
        final from = DateTime(day.year, day.month, day.day, hour);
        final to = DateTime(day.year, day.month, day.day, hour + 1);
        spans.add(
          ('$hour', formatHourMinute(from), DateRange(from, to)),
        );
      }
    case StatsPeriod.week:
    case StatsPeriod.month:
      for (final day in range.days) {
        final label = period == StatsPeriod.week
            ? weekdayNames[day.weekday - 1]
            : '${day.day}';
        spans.add((label, formatDate(day), dayRange(day)));
      }
    case StatsPeriod.all:
      var month = DateTime(range.start.year, range.start.month);
      while (month.isBefore(range.end)) {
        final name = monthNames[month.month - 1];
        spans.add(
          (
            "$name '${(month.year % 100).toString().padLeft(2, '0')}",
            '$name ${month.year}',
            monthRange(month),
          ),
        );
        month = DateTime(month.year, month.month + 1);
      }
  }

  return [
    for (final (label, detail, span) in spans)
      StatsBucket(
        label: label,
        detail: detail,
        perTask: summarize(entries, span).perTask,
      ),
  ];
}

/// Consecutive days with tracked time, counting back from today. A day that has
/// not started yet in terms of work does not break yesterday's streak.
int currentStreak(Iterable<TimeEntry> entries, DateTime now) {
  final days = <DateTime>{};
  for (final entry in entries) {
    var day = dateOnly(entry.start);
    while (day.isBefore(entry.end)) {
      days.add(day);
      day = addDays(day, 1);
    }
  }

  var day = dateOnly(now);
  if (!days.contains(day)) day = addDays(day, -1);

  var streak = 0;
  while (days.contains(day)) {
    streak++;
    day = addDays(day, -1);
  }
  return streak;
}
