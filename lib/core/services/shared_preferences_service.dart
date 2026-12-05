import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Riverpod provider exposing the app-wide [SharedPreferences] instance.
///
/// It is overridden in `main()` with an already-initialized instance so that
/// downstream providers can read it synchronously. Reading it before it is
/// overridden throws, which is intentional.
final sharedPreferencesProvider = Provider<SharedPreferences>(
  (ref) => throw UnimplementedError(
    'sharedPreferencesProvider must be overridden with an initialized '
    'SharedPreferences instance in main().',
  ),
  name: 'sharedPreferencesProvider',
);

/// Thin, testable wrapper around [SharedPreferences].
///
/// Centralizes key access so features don't depend on the plugin API directly.
class SharedPreferencesService {
  const SharedPreferencesService(this._preferences);

  final SharedPreferences _preferences;

  bool getBool(String key, {bool defaultValue = false}) =>
      _preferences.getBool(key) ?? defaultValue;

  Future<bool> setBool(String key, bool value) =>
      _preferences.setBool(key, value);

  String? getString(String key) => _preferences.getString(key);

  Future<bool> setString(String key, String value) =>
      _preferences.setString(key, value);

  Future<bool> remove(String key) => _preferences.remove(key);
}

/// Provides a [SharedPreferencesService] built on [sharedPreferencesProvider].
final sharedPreferencesServiceProvider = Provider<SharedPreferencesService>(
  (ref) => SharedPreferencesService(ref.watch(sharedPreferencesProvider)),
  name: 'sharedPreferencesServiceProvider',
);
