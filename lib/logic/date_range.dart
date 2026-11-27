/// Calendar helpers. Days are built with `DateTime(y, m, d + n)` rather than by
/// adding 24-hour durations, so daylight-saving changes cannot shift them.
library;

enum StatsPeriod { day, week, month, all }

/// A half-open span of time: [start] is included, [end] is not.
class DateRange {
  const DateRange(this.start, this.end);

  final DateTime start;
  final DateTime end;

  bool contains(DateTime moment) =>
      !moment.isBefore(start) && moment.isBefore(end);

  /// How much of the span from [from] to [to] falls inside this range.
  Duration overlap(DateTime from, DateTime to) {
    final lower = from.isAfter(start) ? from : start;
    final upper = to.isBefore(end) ? to : end;
    return upper.isAfter(lower) ? upper.difference(lower) : Duration.zero;
  }

  /// Number of calendar days covered, assuming both ends are at midnight.
  int get dayCount => DateTime.utc(end.year, end.month, end.day)
      .difference(DateTime.utc(start.year, start.month, start.day))
      .inDays;

  Iterable<DateTime> get days sync* {
    for (var i = 0; i < dayCount; i++) {
      yield DateTime(start.year, start.month, start.day + i);
    }
  }

  @override
  bool operator ==(Object other) =>
      other is DateRange && other.start == start && other.end == end;

  @override
  int get hashCode => Object.hash(start, end);

  @override
  String toString() => 'DateRange($start - $end)';
}

DateTime dateOnly(DateTime moment) =>
    DateTime(moment.year, moment.month, moment.day);

DateTime addDays(DateTime day, int amount) =>
    DateTime(day.year, day.month, day.day + amount);

DateRange dayRange(DateTime moment) {
  final start = dateOnly(moment);
  return DateRange(start, addDays(start, 1));
}

DateRange weekRange(DateTime moment, int weekStart) {
  final offset = (moment.weekday - weekStart + 7) % 7;
  final start = DateTime(moment.year, moment.month, moment.day - offset);
  return DateRange(start, addDays(start, 7));
}

DateRange monthRange(DateTime moment) => DateRange(
      DateTime(moment.year, moment.month),
      DateTime(moment.year, moment.month + 1),
    );

/// The range shown for [period] around [anchor]. For [StatsPeriod.all] it runs
/// from the day of [earliest] to the end of [now]'s day.
DateRange rangeFor(
  StatsPeriod period,
  DateTime anchor, {
  required int weekStart,
  required DateTime now,
  DateTime? earliest,
}) {
  switch (period) {
    case StatsPeriod.day:
      return dayRange(anchor);
    case StatsPeriod.week:
      return weekRange(anchor, weekStart);
    case StatsPeriod.month:
      return monthRange(anchor);
    case StatsPeriod.all:
      final first =
          earliest != null && earliest.isBefore(now) ? earliest : now;
      return DateRange(dateOnly(first), dayRange(now).end);
  }
}

/// Moves [anchor] by [steps] whole periods.
DateTime shiftAnchor(StatsPeriod period, DateTime anchor, int steps) {
  switch (period) {
    case StatsPeriod.day:
      return addDays(anchor, steps);
    case StatsPeriod.week:
      return addDays(anchor, 7 * steps);
    case StatsPeriod.month:
      // Day 1 avoids 31 January + 1 month landing in March.
      return DateTime(anchor.year, anchor.month + steps);
    case StatsPeriod.all:
      return anchor;
  }
}
