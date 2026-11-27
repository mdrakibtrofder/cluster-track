import 'package:flutter/material.dart';

import 'state/tracker_store.dart';
import 'ui/screens/home_shell.dart';
import 'ui/tracker_scope.dart';

class ClusterTrackApp extends StatelessWidget {
  const ClusterTrackApp({super.key, required this.store});

  final TrackerStore store;

  static ThemeData _theme(Brightness brightness) => ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF3F51B5),
          brightness: brightness,
        ),
      );

  @override
  Widget build(BuildContext context) {
    return TrackerScope(
      store: store,
      child: MaterialApp(
        title: 'cluster-track',
        debugShowCheckedModeBanner: false,
        theme: _theme(Brightness.light),
        darkTheme: _theme(Brightness.dark),
        home: const _Bootstrap(),
      ),
    );
  }
}

/// Loads saved data before showing the app.
class _Bootstrap extends StatefulWidget {
  const _Bootstrap();

  @override
  State<_Bootstrap> createState() => _BootstrapState();
}

class _BootstrapState extends State<_Bootstrap> {
  Future<void>? _loading;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_loading == null) {
      final store = TrackerScope.read(context);
      _loading = store.isLoaded ? Future.value() : store.load();
    }
  }

  void _retry() {
    setState(() {
      _loading = TrackerScope.read(context).load();
    });
  }

  @override
  Widget build(BuildContext context) {
    if (TrackerScope.of(context).isLoaded) return const HomeShell();
    return FutureBuilder<void>(
      future: _loading,
      builder: (context, snapshot) {
        return Scaffold(
          body: Center(
            child: snapshot.hasError
                ? Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text(
                          'Could not open your saved data.',
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 16),
                        FilledButton(
                          onPressed: _retry,
                          child: const Text('Try again'),
                        ),
                      ],
                    ),
                  )
                : const CircularProgressIndicator(),
          ),
        );
      },
    );
  }
}
