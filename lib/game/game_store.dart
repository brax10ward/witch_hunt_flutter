import 'package:shared_preferences/shared_preferences.dart';

/// Keeps the current game on the device, as text.
class GameStore {
  static const String _key = 'game';

  final SharedPreferencesAsync _preferences = SharedPreferencesAsync();

  Future<String?> read() => _preferences.getString(_key);

  Future<void> write(String game) => _preferences.setString(_key, game);
}
