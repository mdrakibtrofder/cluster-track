import '../models/task.dart';
import '../models/time_entry.dart';
import 'format.dart';

/// All sessions as CSV, oldest first, ready to paste into a spreadsheet.
String buildCsv(Iterable<Task> tasks, Iterable<TimeEntry> entries) {
  final names = {for (final task in tasks) task.id: task.name};
  final sorted = entries.toList()..sort((a, b) => a.start.compareTo(b.start));

  final lines = <String>[
    'Task,Start date,Start time,End date,End time,Duration (minutes),Note',
    for (final entry in sorted)
      [
        _cell(names[entry.taskId] ?? 'Unknown'),
        formatIsoDate(entry.start),
        formatHourMinute(entry.start),
        formatIsoDate(entry.end),
        formatHourMinute(entry.end),
        (entry.duration.inSeconds / 60).toStringAsFixed(2),
        _cell(entry.note),
      ].join(','),
  ];
  return '${lines.join('\n')}\n';
}

String _cell(String value) {
  // Stop spreadsheets from running user text as a formula.
  final safe = value.startsWith(RegExp(r'[=+\-@]')) ? "'$value" : value;
  if (!safe.contains(RegExp('[",\r\n]'))) return safe;
  return '"${safe.replaceAll('"', '""')}"';
}
