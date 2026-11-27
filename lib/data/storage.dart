/// Where the app's single JSON document is kept.
abstract class Storage {
  Future<String?> read();

  Future<void> write(String data);

  /// Keeps a copy of data that could not be read, so it is never lost.
  Future<void> backup(String data);
}

/// Keeps data in memory only. Used by tests.
class MemoryStorage implements Storage {
  MemoryStorage([this.data]);

  String? data;
  String? backupData;

  @override
  Future<String?> read() async => data;

  @override
  Future<void> write(String data) async => this.data = data;

  @override
  Future<void> backup(String data) async => backupData = data;
}
