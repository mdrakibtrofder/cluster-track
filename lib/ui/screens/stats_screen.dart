import 'package:flutter/material.dart';

import '../../logic/date_range.dart';
import '../../logic/format.dart';
import '../../logic/stats.dart';
import '../../models/task.dart';
import '../../state/tracker_store.dart';
import '../widgets/charts.dart';
import '../widgets/common.dart';
import '../widgets/live_builder.dart';

class StatsScreen extends StatefulWidget {
  const StatsScreen({super.key});

  @override
  State<StatsScreen> createState() => _StatsScreenState();
}

class _StatsScreenState extends State<StatsScreen> {
  StatsPeriod _period = StatsPeriod.week;

  /// `null` follows the current date.
  DateTime? _anchor;

  void _shift(DateTime now, int steps) {
    setState(() {
      final next = shiftAnchor(_period, _anchor ?? dateOnly(now), steps);
      _anchor = next;
    });
  }

  String _rangeLabel(DateRange range, DateTime now) {
    switch (_period) {
      case StatsPeriod.day:
        return formatDayLabel(range.start, now);
      case StatsPeriod.week:
        final last = addDays(range.end, -1);
        return '${formatShortDate(range.start)} – '
            '${formatShortDate(last)} ${last.year}';
      case StatsPeriod.month:
        return '${fullMonthNames[range.start.month - 1]} ${range.start.year}';
      case StatsPeriod.all:
        return 'Since ${formatShortDate(range.start)} ${range.start.year}';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Statistics')),
      body: PageBody(
        child: LiveBuilder(
          interval: const Duration(seconds: 15),
          builder: (context, store) => _content(context, store),
        ),
      ),
    );
  }

  Widget _content(BuildContext context, TrackerStore store) {
    final now = store.now;
    final entries = store.entriesIncludingRunning;
    DateTime? earliest;
    for (final entry in entries) {
      if (earliest == null || entry.start.isBefore(earliest)) {
        earliest = entry.start;
      }
    }
    final range = rangeFor(
      _period,
      _anchor ?? now,
      weekStart: store.weekStart,
      now: now,
      earliest: earliest,
    );
    final summary = summarize(entries, range);
    final isCurrentOrLater = range.end.isAfter(now);

    Color colorOf(String taskId) =>
        Color(store.taskById(taskId)?.colorValue ?? 0xFF9E9E9E);

    return ListView(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 24),
      children: [
        SegmentedButton<StatsPeriod>(
          showSelectedIcon: false,
          segments: const [
            ButtonSegment(value: StatsPeriod.day, label: Text('Day')),
            ButtonSegment(value: StatsPeriod.week, label: Text('Week')),
            ButtonSegment(value: StatsPeriod.month, label: Text('Month')),
            ButtonSegment(value: StatsPeriod.all, label: Text('All')),
          ],
          selected: {_period},
          onSelectionChanged: (selection) => setState(() {
            _period = selection.first;
            _anchor = null;
          }),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            if (_period != StatsPeriod.all)
              IconButton(
                tooltip: 'Previous',
                icon: const Icon(Icons.chevron_left),
                onPressed: () => _shift(now, -1),
              ),
            Expanded(
              child: TextButton(
                // Tapping the label jumps back to today.
                onPressed: () => setState(() => _anchor = null),
                child: Text(
                  _rangeLabel(range, now),
                  textAlign: TextAlign.center,
                ),
              ),
            ),
            if (_period != StatsPeriod.all)
              IconButton(
                tooltip: 'Next',
                icon: const Icon(Icons.chevron_right),
                onPressed: isCurrentOrLater ? null : () => _shift(now, 1),
              ),
          ],
        ),
        const SizedBox(height: 8),
        StatGrid(
          children: [
            StatCard(
              label: 'Total time',
              value: formatDuration(summary.total),
            ),
            StatCard(
              label: 'Average per active day',
              value: formatDuration(summary.averagePerActiveDay),
            ),
            StatCard(label: 'Sessions', value: '${summary.sessionCount}'),
            StatCard(
              label: 'Longest session',
              value: formatDuration(summary.longestSession),
            ),
            StatCard(label: 'Active days', value: '${summary.activeDays}'),
            StatCard(
              label: 'Current streak',
              value: _days(currentStreak(entries, now)),
            ),
          ],
        ),
        if (summary.total == Duration.zero)
          const EmptyState(
            icon: Icons.insights,
            title: 'Nothing tracked here',
            message: 'Track some time, or choose another period.',
          )
        else ...[
          SectionCard(
            title: switch (_period) {
              StatsPeriod.day => 'Activity by hour',
              StatsPeriod.week || StatsPeriod.month => 'Activity by day',
              StatsPeriod.all => 'Activity by month',
            },
            child: StackedBarChart(
              buckets: buildBuckets(entries, range, _period),
              colorOf: colorOf,
            ),
          ),
          SectionCard(
            title: 'Share by task',
            child: DonutChart(
              centerLabel: formatDuration(summary.total),
              slices: [
                for (final item in summary.perTask.entries)
                  DonutSlice(
                    colorOf(item.key),
                    item.value.inSeconds.toDouble(),
                  ),
              ],
            ),
          ),
        ],
        ..._taskSection(store, summary, range),
      ],
    );
  }

  /// Per-task totals, plus goal progress for tasks that have a daily goal.
  List<Widget> _taskSection(
    TrackerStore store,
    StatsSummary summary,
    DateRange range,
  ) {
    // Goals count only the days that have arrived, and never apply to "All".
    final tomorrow = dayRange(store.now).end;
    final until = range.end.isBefore(tomorrow) ? range.end : tomorrow;
    final goalDays = _period == StatsPeriod.all || !until.isAfter(range.start)
        ? 0
        : DateRange(range.start, until).dayCount;

    final ids = [
      ...summary.perTask.keys,
      if (goalDays > 0)
        for (final task in store.activeTasks)
          if (task.dailyGoalMinutes != null &&
              !summary.perTask.containsKey(task.id))
            task.id,
    ];
    if (ids.isEmpty) return const [];

    return [
      SectionCard(
        title: 'Tasks',
        child: Column(
          children: [
            for (final id in ids)
              if (store.taskById(id) case final task?)
                _TaskRow(
                  task: task,
                  time: summary.perTask[id] ?? Duration.zero,
                  share: summary.share(id),
                  goal: goalDays == 0 || task.dailyGoalMinutes == null
                      ? null
                      : Duration(
                          minutes: task.dailyGoalMinutes! * goalDays,
                        ),
                ),
          ],
        ),
      ),
    ];
  }

  String _days(int count) => count == 1 ? '1 day' : '$count days';
}

class _TaskRow extends StatelessWidget {
  const _TaskRow({
    required this.task,
    required this.time,
    required this.share,
    required this.goal,
  });

  final Task task;
  final Duration time;
  final double share;
  final Duration? goal;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final target = goal;
    final percent = (share * 100).toStringAsFixed(share < 0.1 ? 1 : 0);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          TaskAvatar(task: task, radius: 16),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        task.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Text(
                      '${formatDuration(time)} · $percent%',
                      style: theme.textTheme.labelLarge,
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                LinearProgressIndicator(
                  value: share.clamp(0.0, 1.0),
                  color: Color(task.colorValue),
                ),
                if (target != null && target > Duration.zero)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      'Goal ${formatDuration(target)}: '
                      '${(time.inSeconds * 100 / target.inSeconds).floor()}% '
                      'reached',
                      style: theme.textTheme.bodySmall,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
