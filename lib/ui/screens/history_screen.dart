import 'package:flutter/material.dart';

import '../../logic/date_range.dart';
import '../../logic/format.dart';
import '../../logic/stats.dart';
import '../../models/time_entry.dart';
import '../../state/tracker_store.dart';
import '../widgets/common.dart';
import '../widgets/entry_tile.dart';
import '../widgets/live_builder.dart';
import 'entry_editor_screen.dart';

/// Every finished session, grouped by the day it started.
class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  String? _taskFilter;

  void _delete(TrackerStore store, TimeEntry entry) {
    final messenger = ScaffoldMessenger.of(context);
    store.deleteEntry(entry.id);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: const Text('Session deleted'),
          showCloseIcon: true,
          action: SnackBarAction(
            label: 'Undo',
            onPressed: () => store.restoreEntry(entry),
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('History')),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'add-time',
        icon: const Icon(Icons.more_time),
        label: const Text('Add time'),
        onPressed: () => openEntryEditor(context, taskId: _taskFilter),
      ),
      body: PageBody(
        child: LiveBuilder(
          interval: const Duration(minutes: 1),
          builder: (context, store) {
            final used = {for (final entry in store.entries) entry.taskId};
            // Drop a filter whose task no longer has any sessions.
            final filter = used.contains(_taskFilter) ? _taskFilter : null;
            final entries = [
              for (final entry in store.entries)
                if (filter == null || entry.taskId == filter) entry,
            ];

            // A list of day headings (DateTime) followed by their sessions.
            final rows = <Object>[];
            final totals = <DateTime, Duration>{};
            for (final entry in entries) {
              final day = dateOnly(entry.start);
              if (!totals.containsKey(day)) rows.add(day);
              totals[day] =
                  sumDurations([totals[day] ?? Duration.zero, entry.duration]);
              rows.add(entry);
            }

            return Column(
              children: [
                if (used.length > 1)
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Row(
                      children: [
                        ChoiceChip(
                          label: const Text('All'),
                          selected: filter == null,
                          onSelected: (_) =>
                              setState(() => _taskFilter = null),
                        ),
                        for (final task in store.tasks)
                          if (used.contains(task.id))
                            Padding(
                              padding: const EdgeInsets.only(left: 8),
                              child: ChoiceChip(
                                label: Text(task.name),
                                selected: filter == task.id,
                                onSelected: (_) =>
                                    setState(() => _taskFilter = task.id),
                              ),
                            ),
                      ],
                    ),
                  ),
                Expanded(
                  child: rows.isEmpty
                      ? const EmptyState(
                          icon: Icons.history,
                          title: 'No sessions yet',
                          message: 'Finished sessions appear here. You can '
                              'also add time you forgot to track.',
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.only(bottom: 96),
                          itemCount: rows.length,
                          itemBuilder: (context, index) {
                            final row = rows[index];
                            if (row is DateTime) {
                              return _DayHeader(
                                label: formatDayLabel(row, store.now),
                                total: totals[row]!,
                              );
                            }
                            final entry = row as TimeEntry;
                            return Dismissible(
                              key: ValueKey(entry.id),
                              direction: DismissDirection.endToStart,
                              background: ColoredBox(
                                color: Theme.of(context)
                                    .colorScheme
                                    .errorContainer,
                                child: const Align(
                                  alignment: Alignment.centerRight,
                                  child: Padding(
                                    padding: EdgeInsets.only(right: 24),
                                    child: Icon(Icons.delete_outline),
                                  ),
                                ),
                              ),
                              onDismissed: (_) => _delete(store, entry),
                              child: EntryTile(
                                entry: entry,
                                task: store.taskById(entry.taskId),
                                onTap: () =>
                                    openEntryEditor(context, entry: entry),
                              ),
                            );
                          },
                        ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _DayHeader extends StatelessWidget {
  const _DayHeader({required this.label, required this.total});

  final String label;
  final Duration total;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.titleSmall?.copyWith(
          color: Theme.of(context).colorScheme.primary,
        );
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 24, 4),
      child: Row(
        children: [
          Expanded(child: Text(label, style: style)),
          Text(formatDuration(total), style: style),
        ],
      ),
    );
  }
}
