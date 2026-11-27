import 'package:flutter/material.dart';

import '../tracker_scope.dart';
import 'history_screen.dart';
import 'stats_screen.dart';
import 'tracker_screen.dart';

/// The three main tabs, with a bottom bar on phones and a side rail when wide.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  static const _tabs = [
    (Icons.timer_outlined, Icons.timer, 'Tracker'),
    (Icons.history, Icons.history, 'History'),
    (Icons.bar_chart_outlined, Icons.bar_chart, 'Statistics'),
  ];

  /// Keeps each tab's state when the layout switches between bar and rail.
  final _pagesKey = GlobalKey();
  int _index = 0;

  void _select(int index) => setState(() => _index = index);

  @override
  Widget build(BuildContext context) {
    final store = TrackerScope.of(context);
    final warning = store.storageWarning;
    final wide = MediaQuery.sizeOf(context).width >= 720;

    final pages = IndexedStack(
      key: _pagesKey,
      index: _index,
      children: const [TrackerScreen(), HistoryScreen(), StatsScreen()],
    );

    return Scaffold(
      body: Column(
        children: [
          if (warning != null)
            SafeArea(
              bottom: false,
              child: MaterialBanner(
                content: Text(warning),
                actions: [
                  TextButton(
                    onPressed: store.dismissWarning,
                    child: const Text('Dismiss'),
                  ),
                ],
              ),
            ),
          Expanded(
            child: Row(
              children: [
                if (wide) ...[
                  NavigationRail(
                    selectedIndex: _index,
                    onDestinationSelected: _select,
                    labelType: NavigationRailLabelType.all,
                    destinations: [
                      for (final (icon, selected, label) in _tabs)
                        NavigationRailDestination(
                          icon: Icon(icon),
                          selectedIcon: Icon(selected),
                          label: Text(label),
                        ),
                    ],
                  ),
                  const VerticalDivider(width: 1),
                ],
                Expanded(child: pages),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: wide
          ? null
          : NavigationBar(
              selectedIndex: _index,
              onDestinationSelected: _select,
              destinations: [
                for (final (icon, selected, label) in _tabs)
                  NavigationDestination(
                    icon: Icon(icon),
                    selectedIcon: Icon(selected),
                    label: label,
                  ),
              ],
            ),
    );
  }
}
