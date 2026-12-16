import 'package:campusly/services/preferences_service.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// A [PreferencesService] on fresh mock device storage that holds [values],
/// keyed by the names in PreferenceKeys.
Future<PreferencesService> mockPreferences([
  Map<String, Object> values = const {},
]) async {
  SharedPreferences.setMockInitialValues(values);
  return PreferencesService(await SharedPreferences.getInstance());
}

/// Simulates an app restart: drops the loaded preferences, so the returned
/// service reads only what was written to the mock device storage.
Future<PreferencesService> restartPreferences() async {
  SharedPreferences.resetStatic();
  return PreferencesService(await SharedPreferences.getInstance());
}

/// The value the mock device storage holds for [key], as a fresh app start
/// would read it.
Future<Object?> storedValue(String key) async {
  SharedPreferences.resetStatic();
  return (await SharedPreferences.getInstance()).get(key);
}

/// SharedPreferences whose writes fail, like a full or unavailable disk.
/// Reads return [values].
class FailingSharedPreferences extends Fake implements SharedPreferences {
  FailingSharedPreferences({this.values = const {}, this.throwOnWrite = false});

  final Map<String, Object> values;

  /// Whether writes throw, instead of reporting false.
  final bool throwOnWrite;

  @override
  Object? get(String key) => values[key];

  @override
  Future<bool> setStringList(String key, List<String> value) => _fail();

  @override
  Future<bool> setString(String key, String value) => _fail();

  Future<bool> _fail() async {
    if (throwOnWrite) throw StateError('Device storage unavailable');
    return false;
  }
}

/// Collects debugPrint messages until the test ends.
List<String> captureDebugPrints() {
  final messages = <String>[];
  final original = debugPrint;
  debugPrint = (String? message, {int? wrapWidth}) => messages.add('$message');
  addTearDown(() => debugPrint = original);
  return messages;
}
