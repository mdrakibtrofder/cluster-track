import 'dart:convert';

import 'task.dart';
import 'time_entry.dart';

/// Everything the app saves, as one versioned JSON document.
class AppData {
  const AppData({
    required this.tasks,
    required this.entries,
    this.running,
    this.weekStart = DateTime.sunday,
  });

  static const int schemaVersion = 1;

  final List<Task> tasks;
  final List<TimeEntry> entries;
  final RunningTimer? running;

  /// First day of the week, using the `DateTime.monday`..`sunday` constants.
  final int weekStart;

  String encode() => jsonEncode({
        'version': schemaVersion,
        'tasks': [for (final task in tasks) task.toJson()],
        'entries': [for (final entry in entries) entry.toJson()],
        'running': running?.toJson(),
        'weekStart': weekStart,
      });

  /// Throws [FormatException] if [source] is not a document this app can read.
  factory AppData.decode(String source) {
    try {
      final json = jsonDecode(source) as Map<String, dynamic>;
      final version = json['version'] as int;
      if (version > schemaVersion) {
        throw FormatException('Data was saved by a newer version ($version).');
      }
      final running = json['running'] as Map<String, dynamic>?;
      return AppData(
        tasks: [
          for (final item in json['tasks'] as List<dynamic>)
            Task.fromJson(item as Map<String, dynamic>),
        ],
        entries: [
          for (final item in json['entries'] as List<dynamic>)
            TimeEntry.fromJson(item as Map<String, dynamic>),
        ],
        running: running == null ? null : RunningTimer.fromJson(running),
        weekStart: json['weekStart'] as int? ?? DateTime.sunday,
      );
    } on TypeError catch (error) {
      throw FormatException('Saved data has an unexpected shape: $error');
    }
  }
}
