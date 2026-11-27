import 'package:flutter/material.dart';

import '../../logic/format.dart';
import '../../models/task.dart';
import '../task_style.dart';
import '../tracker_scope.dart';
import '../widgets/common.dart';

/// Opens the form to create a task, or to edit [task].
void openTaskEditor(BuildContext context, {Task? task}) {
  Navigator.push(
    context,
    MaterialPageRoute<void>(builder: (_) => TaskEditorScreen(task: task)),
  );
}

class TaskEditorScreen extends StatefulWidget {
  const TaskEditorScreen({super.key, this.task});

  final Task? task;

  @override
  State<TaskEditorScreen> createState() => _TaskEditorScreenState();
}

class _TaskEditorScreenState extends State<TaskEditorScreen> {
  static const _goalChoices = [30, 60, 120, 180, 240, 360, 480];

  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.task?.name ?? '');
  late int _color = widget.task?.colorValue ?? _unusedColor();
  late String _icon = widget.task?.iconKey ?? 'work';
  late int? _goal = widget.task?.dailyGoalMinutes;
  bool _saved = false;

  int _unusedColor() {
    final used = {
      for (final task in TrackerScope.read(context).tasks) task.colorValue,
    };
    return taskColors.firstWhere(
      (color) => !used.contains(color),
      orElse: () => taskColors.first,
    );
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _save() {
    // Guards against a double tap creating the task twice.
    if (_saved || !_formKey.currentState!.validate()) return;
    _saved = true;
    final store = TrackerScope.read(context);
    final task = widget.task;
    if (task == null) {
      store.addTask(
        name: _name.text,
        colorValue: _color,
        iconKey: _icon,
        dailyGoalMinutes: _goal,
      );
    } else {
      // Start from the latest copy so archive state is not overwritten.
      final latest = store.taskById(task.id) ?? task;
      store.updateTask(
        latest.copyWith(
          name: _name.text.trim(),
          colorValue: _color,
          iconKey: _icon,
          dailyGoalMinutes: _goal,
          clearGoal: _goal == null,
        ),
      );
    }
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final goals = <int>{..._goalChoices, if (_goal != null) _goal!}.toList()
      ..sort();

    Widget heading(String text) => Padding(
          padding: const EdgeInsets.only(top: 20, bottom: 8),
          child: Text(text, style: theme.textTheme.titleSmall),
        );

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.task == null ? 'New task' : 'Edit task'),
      ),
      body: PageBody(
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                  controller: _name,
                  autofocus: widget.task == null,
                  maxLength: 40,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    labelText: 'Task name',
                    hintText: 'e.g. Research',
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) => TrackerScope.read(context)
                      .validateTaskName(value ?? '', ignoreId: widget.task?.id),
                  onFieldSubmitted: (_) => _save(),
                ),
                heading('Colour'),
                Wrap(
                  spacing: 4,
                  runSpacing: 4,
                  children: [
                    for (final (index, color) in taskColors.indexed)
                      IconButton(
                        tooltip: 'Colour ${index + 1}',
                        isSelected: color == _color,
                        onPressed: () => setState(() => _color = color),
                        icon: Icon(Icons.circle, color: Color(color), size: 32),
                        selectedIcon: Icon(
                          Icons.check_circle,
                          color: Color(color),
                          size: 32,
                        ),
                      ),
                  ],
                ),
                heading('Icon'),
                Wrap(
                  spacing: 4,
                  runSpacing: 4,
                  children: [
                    for (final entry in taskIcons.entries)
                      IconButton.outlined(
                        tooltip: entry.key,
                        isSelected: entry.key == _icon,
                        onPressed: () => setState(() => _icon = entry.key),
                        icon: Icon(entry.value),
                      ),
                  ],
                ),
                heading('Daily goal (optional)'),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    ChoiceChip(
                      label: const Text('No goal'),
                      selected: _goal == null,
                      onSelected: (_) => setState(() => _goal = null),
                    ),
                    for (final minutes in goals)
                      ChoiceChip(
                        label: Text(
                          formatDuration(Duration(minutes: minutes)),
                        ),
                        selected: _goal == minutes,
                        onSelected: (_) => setState(() => _goal = minutes),
                      ),
                  ],
                ),
                const SizedBox(height: 28),
                FilledButton(
                  onPressed: _save,
                  child: Text(
                    widget.task == null ? 'Create task' : 'Save changes',
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
