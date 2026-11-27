import 'package:flutter/material.dart';

import '../../logic/date_range.dart';
import '../../logic/format.dart';
import '../../models/time_entry.dart';
import '../../state/tracker_store.dart';
import '../actions.dart';
import '../tracker_scope.dart';
import '../widgets/common.dart';

/// Opens the form to add time by hand, or to edit [entry].
void openEntryEditor(BuildContext context, {TimeEntry? entry, String? taskId}) {
  Navigator.push(
    context,
    MaterialPageRoute<void>(
      builder: (_) => EntryEditorScreen(entry: entry, taskId: taskId),
    ),
  );
}

class EntryEditorScreen extends StatefulWidget {
  const EntryEditorScreen({super.key, this.entry, this.taskId});

  final TimeEntry? entry;

  /// Task preselected for a new session.
  final String? taskId;

  @override
  State<EntryEditorScreen> createState() => _EntryEditorScreenState();
}

class _EntryEditorScreenState extends State<EntryEditorScreen> {
  late final _note = TextEditingController(text: widget.entry?.note ?? '');
  late String? _taskId;
  late DateTime _start;
  late DateTime _end;
  String? _error;
  bool _done = false;

  @override
  void initState() {
    super.initState();
    final store = TrackerScope.read(context);
    final entry = widget.entry;
    if (entry != null) {
      _taskId = entry.taskId;
      _start = entry.start;
      _end = entry.end;
    } else {
      final active = store.activeTasks;
      _taskId = widget.taskId ?? (active.isEmpty ? null : active.first.id);
      // Suggest the hour before now, or before the running timer began.
      final latest = store.running?.start ?? store.now;
      _end = withTime(latest, TimeOfDay.fromDateTime(latest));
      _start = _end.subtract(const Duration(hours: 1));
    }
  }

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  void _save() {
    if (_done) return;
    final store = TrackerScope.read(context);
    final taskId = _taskId;
    if (taskId == null) {
      setState(() => _error = 'Choose a task');
      return;
    }
    final entry = widget.entry;
    final problem = entry == null
        ? store.addEntry(
            taskId: taskId,
            start: _start,
            end: _end,
            note: _note.text,
          )
        : store.updateEntry(
            entry.copyWith(
              taskId: taskId,
              start: _start,
              end: _end,
              note: _note.text,
            ),
          );
    if (problem != null) {
      setState(() => _error = problem);
      return;
    }
    _done = true;
    Navigator.pop(context);
  }

  Future<void> _delete(TrackerStore store, TimeEntry entry) async {
    final yes = await confirm(
      context,
      title: 'Delete this session?',
      message: 'This cannot be undone.',
      action: 'Delete',
    );
    if (!yes || !mounted) return;
    store.deleteEntry(entry.id);
    Navigator.pop(context);
  }

  Future<void> _changeDate({required bool isStart}) async {
    final now = TrackerScope.read(context).now;
    final current = isStart ? _start : _end;
    final date = await pickDate(context, current, now);
    if (date == null || !mounted) return;
    final moved = withTime(date, TimeOfDay.fromDateTime(current));
    setState(() {
      _error = null;
      if (isStart) {
        // Move the end by the same number of days.
        final shift = moved.isBefore(_start)
            ? -DateRange(dateOnly(moved), dateOnly(_start)).dayCount
            : DateRange(dateOnly(_start), dateOnly(moved)).dayCount;
        _end = DateTime(
          _end.year,
          _end.month,
          _end.day + shift,
          _end.hour,
          _end.minute,
          _end.second,
        );
        _start = moved;
      } else {
        _end = moved;
      }
    });
  }

  Future<void> _changeTime({required bool isStart}) async {
    final current = isStart ? _start : _end;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(current),
    );
    if (time == null || !mounted) return;
    setState(() {
      _error = null;
      if (isStart) {
        _start = withTime(current, time);
      } else {
        _end = withTime(current, time);
      }
    });
  }

  Widget _moment(String label, DateTime value, {required bool isStart}) {
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton.icon(
                icon: const Icon(Icons.calendar_today, size: 18),
                label: Text(formatDate(value)),
                onPressed: () => _changeDate(isStart: isStart),
              ),
              OutlinedButton.icon(
                icon: const Icon(Icons.schedule, size: 18),
                label: Text(TimeOfDay.fromDateTime(value).format(context)),
                onPressed: () => _changeTime(isStart: isStart),
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = TrackerScope.of(context);
    final theme = Theme.of(context);
    final entry = widget.entry;
    final choices = store.tasks
        .where((task) => !task.archived || task.id == _taskId)
        .toList();
    final length = _end.difference(_start);

    return Scaffold(
      appBar: AppBar(
        title: Text(entry == null ? 'Add time' : 'Edit session'),
        actions: [
          if (entry != null)
            IconButton(
              tooltip: 'Delete session',
              icon: const Icon(Icons.delete_outline),
              onPressed: () => _delete(store, entry),
            ),
        ],
      ),
      body: PageBody(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Task', style: theme.textTheme.titleSmall),
              const SizedBox(height: 8),
              if (choices.isEmpty) const Text('Create a task first.'),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final task in choices)
                    ChoiceChip(
                      avatar: TaskAvatar(task: task, radius: 10),
                      showCheckmark: false,
                      label: Text(task.name),
                      selected: task.id == _taskId,
                      onSelected: (_) => setState(() => _taskId = task.id),
                    ),
                ],
              ),
              _moment('Start', _start, isStart: true),
              _moment('End', _end, isStart: false),
              const SizedBox(height: 16),
              Text(
                length.isNegative
                    ? 'Duration: end is before start'
                    : 'Duration: ${formatDuration(length)}',
                style: theme.textTheme.titleMedium,
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _note,
                maxLength: 200,
                decoration: const InputDecoration(
                  labelText: 'Note (optional)',
                  border: OutlineInputBorder(),
                ),
              ),
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text(
                    _error!,
                    style: TextStyle(color: theme.colorScheme.error),
                  ),
                ),
              FilledButton(
                onPressed: _save,
                child: const Text('Save session'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
