import 'package:flutter/widgets.dart';

import '../state/tracker_store.dart';

/// Gives the widget tree access to the [TrackerStore].
class TrackerScope extends InheritedNotifier<TrackerStore> {
  const TrackerScope({
    super.key,
    required TrackerStore store,
    required super.child,
  }) : super(notifier: store);

  /// The store. The calling widget rebuilds whenever it changes.
  static TrackerStore of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<TrackerScope>();
    return scope!.notifier!;
  }

  /// The store, without subscribing to changes.
  static TrackerStore read(BuildContext context) {
    final scope = context.getInheritedWidgetOfExactType<TrackerScope>();
    return scope!.notifier!;
  }
}
