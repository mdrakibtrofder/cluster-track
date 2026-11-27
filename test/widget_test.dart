import 'package:cluster_track/app.dart';
import 'package:cluster_track/data/storage.dart';
import 'package:cluster_track/state/tracker_store.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late DateTime now;
  late TrackerStore store;

  Future<void> openApp(WidgetTester tester) async {
    // A typical phone screen.
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    now = DateTime(2026, 11, 27, 10);
    store = TrackerStore(MemoryStorage(), clock: () => now);
    await tester.pumpWidget(ClusterTrackApp(store: store));
    await tester.pumpAndSettle();
  }

  testWidgets('creates a task', (tester) async {
    await openApp(tester);
    await tester.tap(find.text('New task'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), 'Thesis');
    final create = find.text('Create task');
    await tester.ensureVisible(create);
    await tester.tap(create);
    await tester.pumpAndSettle();
    expect(store.tasks.map((task) => task.name), contains('Thesis'));
  });

  testWidgets('tracks time and shows it in history and statistics',
      (tester) async {
    await openApp(tester);
    await tester.tap(find.byTooltip('Start Research'));
    await tester.pump();
    now = now.add(const Duration(minutes: 90));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('01:30:00'), findsOneWidget);

    await tester.tap(find.text('Stop'));
    await tester.pumpAndSettle();
    expect(store.entries.single.duration, const Duration(minutes: 90));

    await tester.tap(find.text('History'));
    await tester.pumpAndSettle();
    expect(find.text('1h 30m'), findsWidgets);

    await tester.tap(find.text('Statistics'));
    await tester.pumpAndSettle();
    expect(find.text('Total time'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Share by task'),
      200,
      scrollable: find
          .descendant(
            of: find.byType(ListView),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    expect(find.text('Share by task'), findsOneWidget);
  });

  testWidgets('opens the other screens on a small phone', (tester) async {
    await openApp(tester);
    tester.view.physicalSize = const Size(320, 568);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Research'));
    await tester.pumpAndSettle();
    expect(find.text('Last 7 days'), findsOneWidget);
    await tester.tap(find.byTooltip('Add time'));
    await tester.pumpAndSettle();
    expect(find.text('Duration: 1h 00m'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    expect(find.text('Week starts on'), findsOneWidget);
  });
}
