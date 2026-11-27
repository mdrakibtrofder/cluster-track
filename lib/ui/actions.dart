import 'package:flutter/material.dart';

import '../models/task.dart';
import '../state/tracker_store.dart';

void showMessage(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

/// Starts [task], or stops it if it is already running.
void toggleTimer(BuildContext context, TrackerStore store, Task task) {
  if (store.running?.taskId == task.id) {
    stopTimer(context, store);
    return;
  }
  final previous = store.running;
  final previousName =
      previous == null ? null : store.taskById(previous.taskId)?.name;
  final saved = previous != null &&
      previous.elapsed(store.now) >= TrackerStore.minimumSession;
  store.start(task.id);
  if (saved && previousName != null) {
    showMessage(context, 'Saved $previousName. Now tracking ${task.name}.');
  }
}

void stopTimer(BuildContext context, TrackerStore store) {
  switch (store.stop()) {
    case StopResult.saved:
      showMessage(context, 'Session saved');
    case StopResult.tooShort:
      showMessage(
        context,
        'Under ${TrackerStore.minimumSession.inSeconds} seconds, '
        'so it was not saved',
      );
    case StopResult.nothingRunning:
      break;
  }
}

Future<bool> confirm(
  BuildContext context, {
  required String title,
  required String message,
  required String action,
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, true),
          child: Text(action),
        ),
      ],
    ),
  );
  return result ?? false;
}

Future<bool> confirmDeleteTask(BuildContext context, Task task) => confirm(
      context,
      title: 'Delete "${task.name}"?',
      message: 'This permanently removes the task and all of its tracked time. '
          'To keep the history, archive it instead.',
      action: 'Delete',
    );

/// Asks for a date. [latest] defaults to today.
Future<DateTime?> pickDate(
  BuildContext context,
  DateTime initial,
  DateTime latest,
) {
  final first = DateTime(2000);
  var start = initial.isAfter(latest) ? latest : initial;
  if (start.isBefore(first)) start = first;
  return showDatePicker(
    context: context,
    initialDate: start,
    firstDate: first,
    lastDate: latest,
  );
}

/// [date] with the time of day replaced by [time].
DateTime withTime(DateTime date, TimeOfDay time) =>
    DateTime(date.year, date.month, date.day, time.hour, time.minute);
