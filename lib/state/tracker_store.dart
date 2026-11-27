import 'dart:math';

import 'package:flutter/foundation.dart';

import '../data/storage.dart';
import '../logic/date_range.dart';
import '../models/app_data.dart';
import '../models/task.dart';
import '../models/time_entry.dart';

enum StopResult { saved, tooShort, nothingRunning }

/// The app's single source of truth. Every change notifies the UI and is saved.
class TrackerStore extends ChangeNotifier {
  TrackerStore(this._storage, {DateTime Function()? clock})
      : _clock = clock ?? DateTime.now;

  /// Shorter sessions are treated as accidental taps and not saved.
  static const Duration minimumSession = Duration(seconds: 5);

  static const Duration maximumSession = Duration(hours: 24);

  final Storage _storage;
  final DateTime Function() _clock;
  final Random _random = Random();

  List<Task> _tasks = [];
  List<TimeEntry> _entries = [];
  RunningTimer? _running;
  int _weekStart = DateTime.sunday;

  bool _loaded = false;
  Future<void> _pendingSave = Future.value();

  /// Set when something about saving or loading needs the user's attention.
  String? storageWarning;

  bool get isLoaded => _loaded;
  DateTime get now => _clock();
  RunningTimer? get running => _running;
  int get weekStart => _weekStart;

  List<Task> get tasks => List.unmodifiable(_tasks);
  List<Task> get activeTasks =>
      List.unmodifiable(_tasks.where((task) => !task.archived));
  List<Task> get archivedTasks =>
      List.unmodifiable(_tasks.where((task) => task.archived));

  /// Finished sessions, newest first.
  List<TimeEntry> get entries => List.unmodifiable(_entries);

  /// Finished sessions plus the running one counted up to now, so totals and
  /// charts move while the timer is going.
  List<TimeEntry> get entriesIncludingRunning {
    final timer = _running;
    if (timer == null) return entries;
    final current = now;
    return [
      TimeEntry(
        id: 'running',
        taskId: timer.taskId,
        start: timer.start,
        end: timer.start.add(timer.elapsed(current)),
        note: timer.note,
      ),
      ..._entries,
    ];
  }

  Task? taskById(String id) {
    for (final task in _tasks) {
      if (task.id == id) return task;
    }
    return null;
  }

  Duration trackedToday(String taskId) {
    final today = dayRange(now);
    var total = Duration.zero;
    for (final entry in entriesIncludingRunning) {
      if (entry.taskId == taskId) {
        total += today.overlap(entry.start, entry.end);
      }
    }
    return total;
  }

  // ---------------------------------------------------------------- loading

  /// Reads saved data. Throws if storage cannot be read at all, in which case
  /// nothing is overwritten and the caller can retry.
  Future<void> load() async {
    final source = await _storage.read();
    if (source == null) {
      _tasks = _starterTasks();
      _loaded = true;
      _commit();
      return;
    }
    try {
      final data = AppData.decode(source);
      _tasks = List.of(data.tasks);
      _entries = List.of(data.entries);
      _running = data.running;
      _weekStart = data.weekStart;
      _sortEntries();
      _loaded = true;
      notifyListeners();
    } on FormatException catch (error) {
      await _storage.backup(source);
      debugPrint('Could not read saved data: $error');
      _tasks = _starterTasks();
      _loaded = true;
      storageWarning = 'Saved data could not be read. A backup copy was kept '
          'and the app started fresh.';
      _commit();
    }
  }

  List<Task> _starterTasks() {
    const starters = [
      ('Research', 0xFF3F51B5, 'research'),
      ('Development', 0xFF00897B, 'code'),
      ('Business', 0xFFEF6C00, 'business'),
      ('Job Interview', 0xFFC2185B, 'interview'),
    ];
    return [
      for (final (name, color, icon) in starters)
        Task(
          id: _newId(),
          name: name,
          colorValue: color,
          iconKey: icon,
          createdAt: now,
        ),
    ];
  }

  // ------------------------------------------------------------------ tasks

  /// Returns why [name] cannot be used, or `null` if it is fine.
  String? validateTaskName(String name, {String? ignoreId}) {
    final cleaned = name.trim().toLowerCase();
    if (cleaned.isEmpty) return 'Enter a task name';
    final taken = _tasks.any(
      (task) => task.id != ignoreId && task.name.toLowerCase() == cleaned,
    );
    return taken ? 'You already have a task with this name' : null;
  }

  Task addTask({
    required String name,
    required int colorValue,
    required String iconKey,
    int? dailyGoalMinutes,
  }) {
    final problem = validateTaskName(name);
    if (problem != null) throw ArgumentError(problem);
    final task = Task(
      id: _newId(),
      name: name.trim(),
      colorValue: colorValue,
      iconKey: iconKey,
      dailyGoalMinutes: dailyGoalMinutes,
      createdAt: now,
    );
    _tasks.add(task);
    _commit();
    return task;
  }

  void updateTask(Task updated) {
    final problem = validateTaskName(updated.name, ignoreId: updated.id);
    if (problem != null) throw ArgumentError(problem);
    final index = _tasks.indexWhere((task) => task.id == updated.id);
    if (index < 0) return;
    _tasks[index] = updated.copyWith(name: updated.name.trim());
    _commit();
  }

  /// Archiving stops the task's timer first, so no time is lost.
  void setArchived(String taskId, bool archived) {
    final index = _tasks.indexWhere((task) => task.id == taskId);
    if (index < 0) return;
    if (archived && _running?.taskId == taskId) _finishRunning();
    _tasks[index] = _tasks[index].copyWith(archived: archived);
    _commit();
  }

  /// Permanently removes a task together with all of its time.
  void deleteTask(String taskId) {
    _tasks.removeWhere((task) => task.id == taskId);
    _entries.removeWhere((entry) => entry.taskId == taskId);
    if (_running?.taskId == taskId) _running = null;
    _commit();
  }

  // ------------------------------------------------------------------ timer

  /// Starts timing [taskId]. Any other running timer is stopped and saved,
  /// because only one task can be tracked at a time.
  void start(String taskId) {
    if (taskById(taskId) == null || _running?.taskId == taskId) return;
    _finishRunning();
    _running = RunningTimer(taskId: taskId, start: now);
    _commit();
  }

  StopResult stop() {
    if (_running == null) return StopResult.nothingRunning;
    final result = _finishRunning();
    _commit();
    return result;
  }

  /// Throws away the running timer without saving it.
  void discardRunning() {
    if (_running == null) return;
    _running = null;
    _commit();
  }

  void setRunningNote(String note) {
    final timer = _running;
    if (timer == null) return;
    _running = timer.copyWith(note: note.trim());
    _commit();
  }

  /// For when the timer was started late. Returns an error message, or `null`.
  String? setRunningStart(DateTime start) {
    final timer = _running;
    if (timer == null) return 'No timer is running';
    final current = now;
    if (start.isAfter(current)) return 'Start time cannot be in the future';
    if (current.difference(start) > maximumSession) {
      return 'A session cannot be longer than 24 hours';
    }
    if (_entries.any((entry) => _clashes(start, current, entry))) {
      return 'That overlaps another session';
    }
    _running = timer.copyWith(start: start);
    _commit();
    return null;
  }

  StopResult _finishRunning() {
    final timer = _running;
    if (timer == null) return StopResult.nothingRunning;
    _running = null;
    final length = timer.elapsed(now);
    if (length < minimumSession) return StopResult.tooShort;
    _entries.add(
      TimeEntry(
        id: _newId(),
        taskId: timer.taskId,
        start: timer.start,
        end: timer.start.add(length),
        note: timer.note,
      ),
    );
    _sortEntries();
    return StopResult.saved;
  }

  // ---------------------------------------------------------------- entries

  /// Returns why a session cannot be saved, or `null` if it is valid.
  /// Pass [ignoreId] when editing an existing session.
  String? validateEntry(DateTime start, DateTime end, {String? ignoreId}) {
    if (!end.isAfter(start)) return 'End time must be after start time';
    if (end.difference(start) > maximumSession) {
      return 'A session cannot be longer than 24 hours';
    }
    if (end.isAfter(now)) return 'End time cannot be in the future';
    final clash = _entries.any(
      (entry) => entry.id != ignoreId && _clashes(start, end, entry),
    );
    if (clash) return 'That overlaps another session';
    final timer = _running;
    if (timer != null &&
        end.difference(timer.start) >= const Duration(minutes: 1)) {
      return 'That overlaps the running timer';
    }
    return null;
  }

  /// Time pickers only offer whole minutes, so ignore overlaps under a minute.
  bool _clashes(DateTime start, DateTime end, TimeEntry other) =>
      DateRange(start, end).overlap(other.start, other.end) >=
      const Duration(minutes: 1);

  String? addEntry({
    required String taskId,
    required DateTime start,
    required DateTime end,
    String note = '',
  }) {
    if (taskById(taskId) == null) return 'Choose a task';
    final problem = validateEntry(start, end);
    if (problem != null) return problem;
    _entries.add(
      TimeEntry(
        id: _newId(),
        taskId: taskId,
        start: start,
        end: end,
        note: note.trim(),
      ),
    );
    _sortEntries();
    _commit();
    return null;
  }

  String? updateEntry(TimeEntry updated) {
    final index = _entries.indexWhere((entry) => entry.id == updated.id);
    if (index < 0) return 'This session no longer exists';
    if (taskById(updated.taskId) == null) return 'Choose a task';
    final old = _entries[index];
    // Editing only the note or task must not fail on old time data.
    if (updated.start != old.start || updated.end != old.end) {
      final problem =
          validateEntry(updated.start, updated.end, ignoreId: updated.id);
      if (problem != null) return problem;
    }
    _entries[index] = updated.copyWith(note: updated.note.trim());
    _sortEntries();
    _commit();
    return null;
  }

  void deleteEntry(String entryId) {
    _entries.removeWhere((entry) => entry.id == entryId);
    _commit();
  }

  /// Puts back a session removed with [deleteEntry] (the "Undo" action).
  void restoreEntry(TimeEntry entry) {
    if (taskById(entry.taskId) == null ||
        _entries.any((other) => other.id == entry.id)) {
      return;
    }
    _entries.add(entry);
    _sortEntries();
    _commit();
  }

  // --------------------------------------------------------------- settings

  void setWeekStart(int weekday) {
    if (weekday < DateTime.monday || weekday > DateTime.sunday) return;
    _weekStart = weekday;
    _commit();
  }

  // ----------------------------------------------------------------- saving

  /// Completes when every change made so far has been written.
  Future<void> flush() => _pendingSave;

  void _commit() {
    final snapshot = AppData(
      tasks: _tasks,
      entries: _entries,
      running: _running,
      weekStart: _weekStart,
    ).encode();
    // Chained so that an older snapshot can never overwrite a newer one.
    _pendingSave = _pendingSave.then((_) async {
      try {
        await _storage.write(snapshot);
      } catch (error) {
        debugPrint('Saving failed: $error');
        storageWarning = 'Your latest change could not be saved.';
        notifyListeners();
      }
    });
    notifyListeners();
  }

  void dismissWarning() {
    storageWarning = null;
    notifyListeners();
  }

  void _sortEntries() => _entries.sort((a, b) => b.start.compareTo(a.start));

  String _newId() => '${now.microsecondsSinceEpoch.toRadixString(36)}-'
      '${_random.nextInt(0x7fffffff).toRadixString(36)}';
}
