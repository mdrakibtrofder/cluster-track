/// One finished block of time spent on a task.
class TimeEntry {
  const TimeEntry({
    required this.id,
    required this.taskId,
    required this.start,
    required this.end,
    this.note = '',
  });

  final String id;
  final String taskId;
  final DateTime start;
  final DateTime end;
  final String note;

  Duration get duration => end.difference(start);

  TimeEntry copyWith({
    String? taskId,
    DateTime? start,
    DateTime? end,
    String? note,
  }) {
    return TimeEntry(
      id: id,
      taskId: taskId ?? this.taskId,
      start: start ?? this.start,
      end: end ?? this.end,
      note: note ?? this.note,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'taskId': taskId,
        'start': start.millisecondsSinceEpoch,
        'end': end.millisecondsSinceEpoch,
        'note': note,
      };

  factory TimeEntry.fromJson(Map<String, dynamic> json) => TimeEntry(
        id: json['id'] as String,
        taskId: json['taskId'] as String,
        start: DateTime.fromMillisecondsSinceEpoch(json['start'] as int),
        end: DateTime.fromMillisecondsSinceEpoch(json['end'] as int),
        note: json['note'] as String? ?? '',
      );
}

/// The timer that is currently counting. Only the start time is stored, so the
/// elapsed time stays correct even if the app is closed or the phone restarts.
class RunningTimer {
  const RunningTimer({
    required this.taskId,
    required this.start,
    this.note = '',
  });

  final String taskId;
  final DateTime start;
  final String note;

  /// Never negative, even if the device clock is moved backwards.
  Duration elapsed(DateTime now) =>
      now.isBefore(start) ? Duration.zero : now.difference(start);

  RunningTimer copyWith({DateTime? start, String? note}) => RunningTimer(
        taskId: taskId,
        start: start ?? this.start,
        note: note ?? this.note,
      );

  Map<String, dynamic> toJson() => {
        'taskId': taskId,
        'start': start.millisecondsSinceEpoch,
        'note': note,
      };

  factory RunningTimer.fromJson(Map<String, dynamic> json) => RunningTimer(
        taskId: json['taskId'] as String,
        start: DateTime.fromMillisecondsSinceEpoch(json['start'] as int),
        note: json['note'] as String? ?? '',
      );
}
