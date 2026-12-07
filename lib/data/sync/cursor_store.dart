import 'package:shared_preferences/shared_preferences.dart';

/// Remembers how far each collection has been downloaded.
abstract interface class CursorStore {
  Future<int?> read(String key);
  Future<void> write(String key, int value);
}

class PrefsCursorStore implements CursorStore {
  final _prefs = SharedPreferencesAsync();

  @override
  Future<int?> read(String key) => _prefs.getInt(key);

  @override
  Future<void> write(String key, int value) => _prefs.setInt(key, value);
}
