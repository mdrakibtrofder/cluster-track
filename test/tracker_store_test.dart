import 'package:cluster_track/data/storage.dart';
import 'package:cluster_track/state/tracker_store.dart';
import 'package:flutter_test/flutter_test.dart';

class FailingStorage extends MemoryStorage {
  @override
  Future<void> write(String data) => Future.error(StateError('disk full'));
}

void main() {
  late DateTime now;
  late MemoryStorage storage;
  late TrackerStore store;

  TrackerStore makeStore() => TrackerStore(storage, clock: () => now);

  void wait(Duration duration) => now = now.add(duration);

  setUp(() async {
    now = DateTime(2026, 11, 27, 10);
    storage = MemoryStorage();
    store = makeStore();
    await store.load();
  });

  String id(String name) =>
      store.tasks.firstWhere((task) => task.name == name).id;

  test('first launch creates the starter tasks', () {
    expect(
      store.tasks.map((task) => task.name),
      ['Research', 'Development', 'Business', 'Job Interview'],
    );
    expect(store.entries, isEmpty);
  });

  test('start and stop records a session', () {
    store.start(id('Research'));
    wait(const Duration(minutes: 25));
    expect(store.trackedToday(id('Research')), const Duration(minutes: 25));
    expect(store.stop(), StopResult.saved);
    expect(store.entries.single.duration, const Duration(minutes: 25));
    expect(store.running, isNull);
    expect(store.stop(), StopResult.nothingRunning);
  });

  test('starting another task saves the first one', () {
    store.start(id('Research'));
    wait(const Duration(minutes: 10));
    store.start(id('Development'));
    expect(store.entries.single.taskId, id('Research'));
    expect(store.running!.taskId, id('Development'));
  });

  test('starting the running task again keeps the original start', () {
    store.start(id('Research'));
    final started = store.running!.start;
    wait(const Duration(minutes: 1));
    store.start(id('Research'));
    expect(store.running!.start, started);
  });

  test('accidental taps are not saved', () {
    store.start(id('Research'));
    wait(const Duration(seconds: 2));
    expect(store.stop(), StopResult.tooShort);
    expect(store.entries, isEmpty);
  });

  test('discard throws the time away', () {
    store.start(id('Research'));
    wait(const Duration(hours: 1));
    store.discardRunning();
    expect(store.entries, isEmpty);
    expect(store.running, isNull);
  });

  test('a running timer survives an app restart', () async {
    store.start(id('Business'));
    await store.flush();
    wait(const Duration(hours: 3));
    final reopened = makeStore();
    await reopened.load();
    expect(reopened.running!.elapsed(now), const Duration(hours: 3));
  });

  test('task names must be present and unique', () {
    expect(store.validateTaskName('  '), isNotNull);
    expect(store.validateTaskName(' research '), isNotNull);
    expect(
      store.validateTaskName('Research', ignoreId: id('Research')),
      isNull,
    );
    expect(
      () => store.addTask(name: 'Business', colorValue: 0, iconKey: 'work'),
      throwsArgumentError,
    );
  });

  test('a goal can be set and cleared', () {
    final task = store.addTask(
      name: 'Reading',
      colorValue: 0,
      iconKey: 'study',
      dailyGoalMinutes: 30,
    );
    store.updateTask(task.copyWith(clearGoal: true));
    expect(store.taskById(task.id)!.dailyGoalMinutes, isNull);
  });

  test('archiving stops the timer and keeps the history', () {
    final research = id('Research');
    store.start(research);
    wait(const Duration(minutes: 5));
    store.setArchived(research, true);
    expect(store.running, isNull);
    expect(store.entries, hasLength(1));
    expect(store.activeTasks.map((t) => t.id), isNot(contains(research)));
    expect(store.archivedTasks.single.id, research);
  });

  test('deleting a task removes its time', () {
    final research = id('Research');
    store.start(research);
    wait(const Duration(minutes: 5));
    store.stop();
    store.start(research);
    store.deleteTask(research);
    expect(store.entries, isEmpty);
    expect(store.running, isNull);
  });

  test('manual sessions are validated', () {
    final research = id('Research');
    String? add(DateTime start, DateTime end) =>
        store.addEntry(taskId: research, start: start, end: end);
    final nine = DateTime(2026, 11, 27, 9);
    final half = DateTime(2026, 11, 27, 9, 30);

    expect(add(half, nine), isNotNull);
    expect(add(nine, now.add(const Duration(hours: 1))), isNotNull);
    expect(add(DateTime(2026, 11, 25), nine), isNotNull);
    expect(add(nine, half), isNull);
    expect(add(nine, half), contains('overlaps'));
    // Touching sessions are fine.
    expect(add(half, now), isNull);
    expect(store.entries.first.start, half);
  });

  test('manual sessions cannot overlap the running timer', () {
    store.start(id('Research'));
    wait(const Duration(hours: 1));
    final problem = store.addEntry(
      taskId: id('Business'),
      start: DateTime(2026, 11, 27, 9),
      end: now,
    );
    expect(problem, contains('running'));
  });

  test('the running start time can be corrected', () {
    store.start(id('Research'));
    expect(
      store.setRunningStart(now.add(const Duration(minutes: 1))),
      isNotNull,
    );
    expect(
      store.setRunningStart(now.subtract(const Duration(hours: 2))),
      isNull,
    );
    expect(store.running!.elapsed(now), const Duration(hours: 2));
  });

  test('sessions can be edited, deleted and restored', () {
    store.start(id('Research'));
    wait(const Duration(minutes: 30));
    store.stop();
    final saved = store.entries.single;
    expect(
      store.updateEntry(saved.copyWith(taskId: id('Business'), note: ' hi ')),
      isNull,
    );
    expect(store.entries.single.note, 'hi');
    final edited = store.entries.single;
    store.deleteEntry(edited.id);
    expect(store.entries, isEmpty);
    store.restoreEntry(edited);
    store.restoreEntry(edited);
    expect(store.entries, hasLength(1));
  });

  test('changes are saved and reloaded', () async {
    store.addTask(name: 'Reading', colorValue: 1, iconKey: 'study');
    store.setWeekStart(DateTime.saturday);
    await store.flush();
    final reopened = makeStore();
    await reopened.load();
    expect(reopened.tasks, hasLength(5));
    expect(reopened.weekStart, DateTime.saturday);
  });

  test('unreadable data is backed up, not lost', () async {
    storage = MemoryStorage('broken');
    store = makeStore();
    await store.load();
    expect(storage.backupData, 'broken');
    expect(store.storageWarning, isNotNull);
    expect(store.tasks, hasLength(4));
  });

  test('a failed save warns the user', () async {
    final failing = TrackerStore(FailingStorage(), clock: () => now);
    await failing.load();
    await failing.flush();
    expect(failing.storageWarning, contains('could not be saved'));
  });
}
