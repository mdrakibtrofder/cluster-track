import 'package:shared_preferences/shared_preferences.dart';

import 'storage.dart';

/// Saves to the platform's preferences store (works on mobile, desktop and web).
class PrefsStorage implements Storage {
  PrefsStorage([SharedPreferencesAsync? preferences])
      : _preferences = preferences ?? SharedPreferencesAsync();

  static const _dataKey = 'cluster_track.data';
  static const _backupKey = 'cluster_track.data.backup';

  final SharedPreferencesAsync _preferences;

  @override
  Future<String?> read() => _preferences.getString(_dataKey);

  @override
  Future<void> write(String data) => _preferences.setString(_dataKey, data);

  @override
  Future<void> backup(String data) =>
      _preferences.setString(_backupKey, data);
}
