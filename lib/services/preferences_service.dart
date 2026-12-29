import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/event.dart';

/// Keys under which Campusly stores its settings on the device.
abstract final class PreferenceKeys {
  /// The IDs of the events saved without an account, as a list of strings.
  static const savedEventIds = 'saved_event_ids';

  /// The key of the events saved by the account [uid], or of the guest's
  /// when it is null. Accounts that share a device never share a list.
  static String savedEventIdsFor(String? uid) =>
      uid == null ? savedEventIds : '${savedEventIds}_$uid';

  /// The category last selected on the Events screen: an [EventCategory]
  /// name, or [PreferencesService.allEventsValue] for All Events.
  static const selectedEventCategory = 'selected_event_category';

  /// Last selected Community section (Showcase or Collaborate).
  static const selectedCommunitySection = 'selected_community_section';
}

/// Reads and writes Campusly's settings on the device, so that providers and
/// widgets never use SharedPreferences directly.
///
/// Reads never throw: a missing or invalid stored value gives the default.
/// Writes return false, instead of throwing, when the value could not be
/// stored.
class PreferencesService {
  /// Uses [preferences], for example a mock instance in tests.
  PreferencesService(this._preferences);

  /// The value stored for the All Events option.
  static const allEventsValue = 'all';

  final SharedPreferences _preferences;

  /// Opens the device's preferences, or returns null when they cannot be
  /// opened, so the app can still run and keep settings in memory.
  static Future<PreferencesService?> load() async {
    try {
      return PreferencesService(await SharedPreferences.getInstance());
    } catch (error) {
      debugPrint('Could not open local preferences: $error');
      return null;
    }
  }

  /// The stored saved event IDs of the account [uid] (the guest's when it is
  /// null), in the order they were saved, without duplicates or empty IDs.
  /// Empty when none (or an invalid value) is stored.
  Set<String> readSavedEventIds({String? uid}) {
    final value = _preferences.get(PreferenceKeys.savedEventIdsFor(uid));
    if (value is! List) return {};
    return value.whereType<String>().where((id) => id.isNotEmpty).toSet();
  }

  /// Stores [ids] as the saved event IDs of the account [uid] (the guest's
  /// when it is null), replacing the previous ones.
  Future<bool> writeSavedEventIds(Iterable<String> ids, {String? uid}) {
    final key = PreferenceKeys.savedEventIdsFor(uid);
    return _write(
      key,
      () => _preferences.setStringList(key, ids.toSet().toList()),
    );
  }

  /// The stored Events screen category, or null for All Events. Also null
  /// when nothing, or a value that is not a known category, is stored.
  EventCategory? readSelectedEventCategory() {
    final value = _preferences.get(PreferenceKeys.selectedEventCategory);
    if (value is! String) return null;
    return EventCategory.values.asNameMap()[value];
  }

  /// Stores [category] as the Events screen category; null means All Events.
  Future<bool> writeSelectedEventCategory(EventCategory? category) {
    const key = PreferenceKeys.selectedEventCategory;
    return _write(
      key,
      () => _preferences.setString(key, category?.name ?? allEventsValue),
    );
  }

  /// Returns the last selected Community section.
  /// Missing, invalid or incorrectly typed values default to Showcase.
  String readSelectedCommunitySection() {
    final value = _preferences.get(PreferenceKeys.selectedCommunitySection);
    return value == 'collaborate' ? 'collaborate' : 'showcase';
  }

  /// Stores a valid Community section; invalid sections are rejected.
  Future<bool> writeSelectedCommunitySection(String section) {
    if (section != 'showcase' && section != 'collaborate') {
      return Future.value(false);
    }
    const key = PreferenceKeys.selectedCommunitySection;
    return _write(key, () => _preferences.setString(key, section));
  }

  /// Runs [write] for [key] and reports a failure as false. SharedPreferences
  /// updates its in-memory copy before this returns, so reads see the new
  /// value at once, while the device storage is written in the background.
  Future<bool> _write(String key, Future<bool> Function() write) async {
    try {
      final stored = await write();
      if (!stored) debugPrint('Could not store the "$key" preference.');
      return stored;
    } catch (error) {
      debugPrint('Could not store the "$key" preference: $error');
      return false;
    }
  }
}
