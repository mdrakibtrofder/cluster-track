import 'package:flutter/material.dart';

import '../../logic/format.dart';
import '../../models/task.dart';
import '../../state/tracker_store.dart';
import '../actions.dart';
import '../widgets/common.dart';
import '../widgets/live_builder.dart';
import 'settings_screen.dart';
import 'task_detail_screen.dart';
import 'task_editor_screen.dart';

class TrackerScreen extends StatelessWidget {
  const TrackerScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('cluster-track'),
        actions: [
          IconButton(
            tooltip: 'Settings',
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute<void>(builder: (_) => const SettingsScreen()),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'new-task',
        icon: const Icon(Icons.add),
        label: const Text('New task'),
        onPressed: () => openTaskEditor(context),
      ),
      body: PageBody(
        child: LiveBuilder(
          builder: (context, store) {
            final tasks = store.activeTasks;
            var today = Duration.zero;
            for (final task in store.tasks) {
              today += store.trackedToday(task.id);
            }
            return ListView(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 96),
              children: [
                _NowCard(store: store),
                Padding(
                  padding: const EdgeInsets.fromLTRB(4, 16, 4, 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          'My tasks',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      ),
                      Text('Today: ${formatDuration(today)}'),
                    ],
                  ),
                ),
                if (tasks.isEmpty)
                  const EmptyState(
                    icon: Icons.playlist_add,
                    title: 'No tasks yet',
                    message: 'Tap "New task" to create your first one.',
                  ),
                for (final task in tasks)
                  _TaskCard(
                    key: ValueKey(task.id),
                    task: task,
                    store: store,
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// Shows the running timer and its controls.
class _NowCard extends StatelessWidget {
  const _NowCard({required this.store});

  final TrackerStore store;

  Future<void> _editStart(BuildContext context) async {
    final timer = store.running;
    if (timer == null) return;
    final date = await pickDate(context, timer.start, store.now);
    if (date == null || !context.mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(timer.start),
    );
    if (time == null || !context.mounted) return;
    // The timer may have been stopped or switched while the pickers were open.
    if (store.running?.start != timer.start) return;
    final problem = store.setRunningStart(withTime(date, time));
    if (problem != null) showMessage(context, problem);
  }

  Future<void> _editNote(BuildContext context) async {
    final timer = store.running;
    if (timer == null) return;
    final note = await showDialog<String>(
      context: context,
      builder: (_) => _NoteDialog(initial: timer.note),
    );
    if (note != null && store.running?.start == timer.start) {
      store.setRunningNote(note);
    }
  }

  Future<void> _discard(BuildContext context) async {
    final timer = store.running;
    if (timer == null) return;
    final yes = await confirm(
      context,
      title: 'Discard this timer?',
      message: 'The time counted so far will not be saved.',
      action: 'Discard',
    );
    if (yes && store.running?.start == timer.start) store.discardRunning();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final timer = store.running;
    final task = timer == null ? null : store.taskById(timer.taskId);

    if (timer == null) {
      return const Card(
        child: ListTile(
          leading: Icon(Icons.timer_off_outlined),
          title: Text('No timer running'),
          subtitle: Text('Press play on a task to start tracking.'),
        ),
      );
    }

    final started = TimeOfDay.fromDateTime(timer.start).format(context);
    return Card(
      color: theme.colorScheme.primaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                TaskAvatar(task: task, radius: 16),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    task?.name ?? 'Unknown task',
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleLarge,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                formatClock(timer.elapsed(store.now)),
                style: theme.textTheme.displayMedium?.copyWith(
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
            Text(
              'Started ${formatDayLabel(timer.start, store.now)} at $started',
              textAlign: TextAlign.center,
            ),
            if (timer.note.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(timer.note, textAlign: TextAlign.center),
              ),
            const SizedBox(height: 12),
            FilledButton.icon(
              icon: const Icon(Icons.stop),
              label: const Text('Stop'),
              onPressed: () => stopTimer(context, store),
            ),
            const SizedBox(height: 4),
            Wrap(
              alignment: WrapAlignment.center,
              children: [
                TextButton(
                  onPressed: () => _editNote(context),
                  child: const Text('Note'),
                ),
                TextButton(
                  onPressed: () => _editStart(context),
                  child: const Text('Change start'),
                ),
                TextButton(
                  onPressed: () => _discard(context),
                  child: const Text('Discard'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _NoteDialog extends StatefulWidget {
  const _NoteDialog({required this.initial});

  final String initial;

  @override
  State<_NoteDialog> createState() => _NoteDialogState();
}

class _NoteDialogState extends State<_NoteDialog> {
  late final _controller = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('What are you working on?'),
      content: TextField(
        controller: _controller,
        autofocus: true,
        maxLength: 200,
        onSubmitted: (value) => Navigator.pop(context, value),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, _controller.text),
          child: const Text('Save'),
        ),
      ],
    );
  }
}

enum _TaskAction { edit, archive, delete }

class _TaskCard extends StatelessWidget {
  const _TaskCard({super.key, required this.task, required this.store});

  final Task task;
  final TrackerStore store;

  Future<void> _onAction(BuildContext context, _TaskAction action) async {
    switch (action) {
      case _TaskAction.edit:
        openTaskEditor(context, task: task);
      case _TaskAction.archive:
        store.setArchived(task.id, true);
        showMessage(context, '${task.name} archived. Restore it in Settings.');
      case _TaskAction.delete:
        if (await confirmDeleteTask(context, task)) store.deleteTask(task.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final running = store.running?.taskId == task.id;
    final today = store.trackedToday(task.id);
    final goal = task.dailyGoalMinutes;
    final summary = goal == null
        ? 'Today: ${formatDuration(today)}'
        : 'Today: ${formatDuration(today)} of '
            '${formatDuration(Duration(minutes: goal))}';

    return Card(
      child: ListTile(
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute<void>(
            builder: (_) => TaskDetailScreen(taskId: task.id),
          ),
        ),
        contentPadding: const EdgeInsets.only(left: 12, right: 4),
        leading: TaskAvatar(task: task),
        title: Text(task.name, maxLines: 1, overflow: TextOverflow.ellipsis),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(summary),
            if (goal != null && goal > 0)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: LinearProgressIndicator(
                  value: (today.inSeconds / (goal * 60)).clamp(0.0, 1.0),
                  color: Color(task.colorValue),
                ),
              ),
          ],
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton.filledTonal(
              tooltip: running ? 'Stop ${task.name}' : 'Start ${task.name}',
              icon: Icon(running ? Icons.stop : Icons.play_arrow),
              onPressed: () => toggleTimer(context, store, task),
            ),
            PopupMenuButton<_TaskAction>(
              tooltip: 'More options',
              onSelected: (action) => _onAction(context, action),
              itemBuilder: (_) => const [
                PopupMenuItem(value: _TaskAction.edit, child: Text('Edit')),
                PopupMenuItem(
                  value: _TaskAction.archive,
                  child: Text('Archive'),
                ),
                PopupMenuItem(
                  value: _TaskAction.delete,
                  child: Text('Delete'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
