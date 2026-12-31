import 'package:shared_preferences/shared_preferences.dart';

/// What the app remembers on this device.
enum Memory {
  /// The current game.
  game,

  /// The table this phone opened for others.
  table,

  /// How this phone introduces itself when it joins a table.
  guest,

  /// The last table this phone joined.
  lastCode,
}

/// Keeps text on the device.
class Store {
  final SharedPreferencesAsync _preferences = SharedPreferencesAsync();

  Future<String?> read(Memory memory) => _preferences.getString(memory.name);

  Future<void> write(Memory memory, String? text) => text == null
      ? _preferences.remove(memory.name)
      : _preferences.setString(memory.name, text);
}
