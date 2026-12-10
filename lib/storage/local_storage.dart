import 'package:shared_preferences/shared_preferences.dart';

/// Minimal key-value store abstraction. The app only ever stores game
/// progress and preferences, on this device, with no identifiers.
abstract class KeyValueStore {
  String? getString(String key);
  int? getInt(String key);
  bool? getBool(String key);
  Future<void> setString(String key, String value);
  Future<void> setInt(String key, int value);
  Future<void> setBool(String key, bool value);
  Future<void> remove(String key);
}

/// Backed by NSUserDefaults on iOS via shared_preferences.
class SharedPrefsStore implements KeyValueStore {
  SharedPrefsStore(this._p);
  final SharedPreferences _p;

  static Future<SharedPrefsStore> open() async => SharedPrefsStore(await SharedPreferences.getInstance());

  @override
  String? getString(String key) => _p.getString(key);
  @override
  int? getInt(String key) => _p.getInt(key);
  @override
  bool? getBool(String key) => _p.getBool(key);
  @override
  Future<void> setString(String key, String value) => _p.setString(key, value);
  @override
  Future<void> setInt(String key, int value) => _p.setInt(key, value);
  @override
  Future<void> setBool(String key, bool value) => _p.setBool(key, value);
  @override
  Future<void> remove(String key) => _p.remove(key);
}

/// In-memory store for tests.
class MemoryStore implements KeyValueStore {
  final Map<String, Object> data = {};
  @override
  String? getString(String key) => data[key] as String?;
  @override
  int? getInt(String key) => data[key] as int?;
  @override
  bool? getBool(String key) => data[key] as bool?;
  @override
  Future<void> setString(String key, String value) async => data[key] = value;
  @override
  Future<void> setInt(String key, int value) async => data[key] = value;
  @override
  Future<void> setBool(String key, bool value) async => data[key] = value;
  @override
  Future<void> remove(String key) async => data.remove(key);
}
