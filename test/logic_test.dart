import 'package:cluster_track/logic/csv_export.dart';
import 'package:cluster_track/logic/date_range.dart';
import 'package:cluster_track/logic/format.dart';
import 'package:cluster_track/logic/stats.dart';
import 'package:cluster_track/models/app_data.dart';
import 'package:cluster_track/models/task.dart';
import 'package:cluster_track/models/time_entry.dart';
import 'package:flutter_test/flutter_test.dart';

TimeEntry entry(String task, DateTime start, DateTime end, [String note = '']) =>
    TimeEntry(
      id: '$task-${start.millisecondsSinceEpoch}',
      taskId: task,
      start: start,
      end: end,
      note: note,
    );

void main() {
  group('date ranges', () {
    test('week starts on the chosen day', () {
      final friday = DateTime(2026, 11, 27, 15);
      expect(
        weekRange(friday, DateTime.sunday).start,
        DateTime(2026, 11, 22),
      );
      expect(
        weekRange(friday, DateTime.saturday).start,
        DateTime(2026, 11, 21),
      );
      expect(
        weekRange(friday, DateTime.monday).end,
        DateTime(2026, 11, 30),
      );
      expect(weekRange(friday, DateTime.friday).start, DateTime(2026, 11, 27));
    });

    test('moving by month does not skip short months', () {
      final next = shiftAnchor(StatsPeriod.month, DateTime(2027, 1, 31), 1);
      expect(next, DateTime(2027, 2));
    });

    test('counts days in a month', () {
      expect(monthRange(DateTime(2028, 2, 10)).dayCount, 29);
    });
  });

  group('statistics', () {
    final overnight = entry(
      'a',
      DateTime(2026, 11, 26, 23),
      DateTime(2026, 11, 27, 1),
    );
    final morning = entry(
      'b',
      DateTime(2026, 11, 27, 9),
      DateTime(2026, 11, 27, 12),
    );

    test('a session over midnight is split between the two days', () {
      final summary =
          summarize([overnight, morning], dayRange(DateTime(2026, 11, 27)));
      expect(summary.total, const Duration(hours: 4));
      expect(summary.perTask['a'], const Duration(hours: 1));
      expect(summary.perTask.keys.first, 'b');
      expect(summary.share('b'), 0.75);
      expect(summary.sessionCount, 2);
      expect(summary.longestSession, const Duration(hours: 3));
      expect(summary.activeDays, 1);
    });

    test('averages over active days only', () {
      final summary = summarize(
        [overnight, morning],
        weekRange(DateTime(2026, 11, 27), DateTime.sunday),
      );
      expect(summary.activeDays, 2);
      expect(
        summary.averagePerActiveDay,
        const Duration(hours: 2, minutes: 30),
      );
    });

    test('empty range gives zeroes', () {
      final summary = summarize([morning], dayRange(DateTime(2026, 1, 1)));
      expect(summary.total, Duration.zero);
      expect(summary.averagePerActiveDay, Duration.zero);
      expect(summary.share('b'), 0);
    });

    test('chart buckets cover the period', () {
      final day = DateTime(2026, 11, 27);
      final hours =
          buildBuckets([morning], dayRange(day), StatsPeriod.day);
      expect(hours, hasLength(24));
      expect(hours[9].total, const Duration(hours: 1));
      expect(hours[12].total, Duration.zero);

      final week = buildBuckets(
        [overnight, morning],
        weekRange(day, DateTime.sunday),
        StatsPeriod.week,
      );
      expect(week, hasLength(7));
      expect(week[4].total, const Duration(hours: 1));
      expect(week[5].total, const Duration(hours: 4));

      final all = buildBuckets(
        [morning],
        DateRange(DateTime(2026, 9, 15), DateTime(2026, 11, 28)),
        StatsPeriod.all,
      );
      expect(all.map((b) => b.detail), ['Sep 2026', 'Oct 2026', 'Nov 2026']);
    });

    test('streak counts back from today or yesterday', () {
      expect(
        currentStreak([overnight, morning], DateTime(2026, 11, 27, 20)),
        2,
      );
      expect(currentStreak([morning], DateTime(2026, 11, 28, 8)), 1);
      expect(currentStreak([morning], DateTime(2026, 11, 29, 8)), 0);
    });
  });

  test('durations are formatted for reading', () {
    expect(formatDuration(Duration.zero), '0m');
    expect(formatDuration(const Duration(seconds: 42)), '42s');
    expect(formatDuration(const Duration(minutes: 7)), '7m');
    expect(formatDuration(const Duration(hours: 2, minutes: 5)), '2h 05m');
    expect(
      formatClock(const Duration(hours: 1, minutes: 2, seconds: 3)),
      '01:02:03',
    );
  });

  test('CSV escapes commas, quotes and formulas', () {
    final task = Task(
      id: 'a',
      name: 'Research, "deep"',
      colorValue: 0,
      iconKey: 'work',
      createdAt: DateTime(2026),
    );
    final csv = buildCsv(
      [task],
      [
        entry(
          'a',
          DateTime(2026, 11, 27, 9),
          DateTime(2026, 11, 27, 10, 30),
          '=SUM(A1)',
        ),
      ],
    );
    expect(
      csv.split('\n')[1],
      '"Research, ""deep""",2026-11-27,09:00,2026-11-27,10:30,90.00,'
      "'=SUM(A1)",
    );
  });

  test('saved data survives a round trip', () {
    final data = AppData(
      tasks: [
        Task(
          id: 'a',
          name: 'Business',
          colorValue: 0xFF000000,
          iconKey: 'business',
          dailyGoalMinutes: 60,
          createdAt: DateTime(2026, 11, 1),
        ),
      ],
      entries: [
        entry('a', DateTime(2026, 11, 2, 9), DateTime(2026, 11, 2, 10), 'x'),
      ],
      running: RunningTimer(taskId: 'a', start: DateTime(2026, 11, 3, 8)),
      weekStart: DateTime.saturday,
    );
    final copy = AppData.decode(data.encode());
    expect(copy.encode(), data.encode());
    expect(() => AppData.decode('{"version": 99}'), throwsFormatException);
    expect(() => AppData.decode('[]'), throwsFormatException);
    expect(() => AppData.decode('nonsense'), throwsFormatException);
  });
}
