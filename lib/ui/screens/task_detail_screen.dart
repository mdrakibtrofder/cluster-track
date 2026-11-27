import 'package:flutter/material.dart';

import '../../logic/date_range.dart';
import '../../logic/format.dart';
import '../../logic/stats.dart';
import '../../models/task.dart';
import '../../state/tracker_store.dart';
import '../actions.dart';
import '../widgets/charts.dart';
import '../widgets/common.dart';
import '../widgets/entry_tile.dart';
import '../widgets/live_builder.dart';
import 'entry_editor_screen.dart';
import 'task_editor_screen.dart';

/// Timer, statistics and recent sessions for one task.
class TaskDetailScreen extends StatelessWidget {
  const TaskDetailScreen({super.key, required this.taskId});

  final String taskId;

  static const _recentLimit = 30;

  @override
  Widget build(BuildContext context) {
    return LiveBuilder(
      builder: (context, store) {
        final task = store.taskById(taskId);
        if (task == null) {
          return Scaffold(
            appBar: AppBar(),
            body: const Center(child: Text('This task was deleted.')),
          );
        }
        return _page(context, store, task);
      },
    );
  }

  Widget _page(BuildContext context, TrackerStore store, Task task) {
    final now = store.now;
    final mine = store.entriesIncludingRunning
        .where((entry) => entry.taskId == task.id)
        .toList();
    final finished =
        store.entries.where((entry) => entry.taskId == task.id).toList();
    Duration total(DateRange range) => summarize(mine, range).total;
    final allTime = sumDurations(mine.map((entry) => entry.duration));
    final lastWeek = DateRange(
      addDays(dateOnly(now), -6),
      dayRange(now).end,
    );
    final running = store.running?.taskId == task.id;

    return Scaffold(
      appBar: AppBar(
        title: Text(task.name),
        actions: [
          IconButton(
            tooltip: 'Edit task',
            icon: const Icon(Icons.edit_outlined),
            onPressed: () => openTaskEditor(context, task: task),
          ),
          IconButton(
            tooltip: 'Add time',
            icon: const Icon(Icons.more_time),
            onPressed: () => openEntryEditor(context, taskId: task.id),
          ),
        ],
      ),
      floatingActionButton: task.archived
          ? null
          : FloatingActionButton.extended(
              heroTag: 'detail-timer',
              icon: Icon(running ? Icons.stop : Icons.play_arrow),
              label: Text(
                running
                    ? 'Stop ${formatClock(store.running!.elapsed(now))}'
                    : 'Start',
              ),
              onPressed: () => toggleTimer(context, store, task),
            ),
      body: PageBody(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 96),
          children: [
            StatGrid(
              children: [
                StatCard(
                  label: 'Today',
                  value: formatDuration(total(dayRange(now))),
                ),
                StatCard(
                  label: 'This week',
                  value: formatDuration(
                    total(weekRange(now, store.weekStart)),
                  ),
                ),
                StatCard(
                  label: 'This month',
                  value: formatDuration(total(monthRange(now))),
                ),
                StatCard(label: 'All time', value: formatDuration(allTime)),
              ],
            ),
            SectionCard(
              title: 'Last 7 days',
              child: StackedBarChart(
                buckets: buildBuckets(mine, lastWeek, StatsPeriod.week),
                colorOf: (_) => Color(task.colorValue),
                height: 140,
              ),
            ),
            SectionCard(
              title: 'Recent sessions',
              child: Column(
                children: [
                  if (finished.isEmpty) const Text('No finished sessions yet.'),
                  for (final entry in finished.take(_recentLimit))
                    EntryTile(
                      entry: entry,
                      task: task,
                      showDate: true,
                      onTap: () => openEntryEditor(context, entry: entry),
                    ),
                  if (finished.length > _recentLimit)
                    const Text('Older sessions are in the History tab.'),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
