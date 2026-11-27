import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../state/tracker_store.dart';
import '../tracker_scope.dart';

/// Rebuilds when the store changes, and also on a clock tick: every [interval]
/// while a timer runs, otherwise once a minute so "today" rolls over.
class LiveBuilder extends StatefulWidget {
  const LiveBuilder({
    super.key,
    required this.builder,
    this.interval = const Duration(seconds: 1),
  });

  final Widget Function(BuildContext context, TrackerStore store) builder;
  final Duration interval;

  @override
  State<LiveBuilder> createState() => _LiveBuilderState();
}

class _LiveBuilderState extends State<LiveBuilder> {
  Timer? _ticker;
  Duration? _period;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final running = TrackerScope.of(context).running != null;
    final period = running ? widget.interval : const Duration(minutes: 1);
    if (period != _period) {
      _period = period;
      _ticker?.cancel();
      _ticker = Timer.periodic(period, (_) => setState(() {}));
    }
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      widget.builder(context, TrackerScope.of(context));
}
