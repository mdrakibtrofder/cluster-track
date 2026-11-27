import 'package:flutter/material.dart';

import 'app.dart';
import 'data/prefs_storage.dart';
import 'state/tracker_store.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(ClusterTrackApp(store: TrackerStore(PrefsStorage())));
}
