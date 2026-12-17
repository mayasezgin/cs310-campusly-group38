import 'package:campusly/models/event.dart';
import 'package:campusly/services/preferences_service.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes/fake_preferences.dart';

const savedKey = PreferenceKeys.savedEventIds;
const categoryKey = PreferenceKeys.selectedEventCategory;

void main() {
  test('uses stable storage keys', () {
    expect(savedKey, 'saved_event_ids');
    expect(categoryKey, 'selected_event_category');
    expect(PreferencesService.allEventsValue, 'all');
  });

  test('gives defaults when nothing is stored', () async {
    final preferences = await mockPreferences();

    expect(preferences.readSavedEventIds(), isEmpty);
    expect(preferences.readSelectedEventCategory(), isNull);
  });

  test('stores saved event IDs in order, without duplicates', () async {
    final preferences = await mockPreferences();

    expect(await preferences.writeSavedEventIds(['b', 'a', 'b']), isTrue);

    expect(await storedValue(savedKey), ['b', 'a']);
    expect((await restartPreferences()).readSavedEventIds(), ['b', 'a']);
  });

  test('cleans up invalid stored saved event IDs', () async {
    // Duplicates and empty IDs are dropped.
    var preferences = await mockPreferences({
      savedKey: ['a', '', 'b', 'a'],
    });
    expect(preferences.readSavedEventIds(), ['a', 'b']);

    // A value of the wrong type is ignored instead of throwing.
    preferences = await mockPreferences({savedKey: 'a'});
    expect(preferences.readSavedEventIds(), isEmpty);

    preferences = await mockPreferences({savedKey: 42});
    expect(preferences.readSavedEventIds(), isEmpty);
  });

  test('stores each category and All Events', () async {
    final preferences = await mockPreferences();

    for (final category in EventCategory.values) {
      expect(await preferences.writeSelectedEventCategory(category), isTrue);
      expect(await storedValue(categoryKey), category.name);
      expect(
        (await restartPreferences()).readSelectedEventCategory(),
        category,
      );
    }

    await preferences.writeSelectedEventCategory(null);
    expect(await storedValue(categoryKey), 'all');
    expect((await restartPreferences()).readSelectedEventCategory(), isNull);
  });

  test('reads an unknown or invalid stored category as All Events', () async {
    for (final Object value in ['party', 'Sports', '', 3, true]) {
      final preferences = await mockPreferences({categoryKey: value});
      expect(preferences.readSelectedEventCategory(), isNull, reason: '$value');
    }
  });

  test('keeps saved event IDs and the category separate', () async {
    final preferences = await mockPreferences({
      savedKey: ['a'],
    });

    await preferences.writeSelectedEventCategory(EventCategory.sports);
    expect(preferences.readSavedEventIds(), ['a']);

    await preferences.writeSavedEventIds([]);
    expect(preferences.readSelectedEventCategory(), EventCategory.sports);
  });

  for (final throwOnWrite in [false, true]) {
    test('reports a failed write as false '
        '(${throwOnWrite ? 'throwing' : 'returning false'})', () async {
      final logs = captureDebugPrints();
      final preferences = PreferencesService(
        FailingSharedPreferences(throwOnWrite: throwOnWrite),
      );

      expect(await preferences.writeSavedEventIds(['a']), isFalse);
      expect(
        await preferences.writeSelectedEventCategory(EventCategory.clubs),
        isFalse,
      );
      expect(logs, hasLength(2));
      expect(logs.first, contains(savedKey));
    });
  }
}
