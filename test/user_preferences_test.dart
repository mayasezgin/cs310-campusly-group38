import 'package:campusly/models/event.dart';
import 'package:campusly/services/preferences_service.dart';
import 'package:campusly/state/saved_events.dart';
import 'package:campusly/state/user_preferences.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes/fake_preferences.dart';

const categoryKey = PreferenceKeys.selectedEventCategory;
const savedKey = PreferenceKeys.savedEventIds;

void main() {
  late UserPreferences userPreferences;
  late int notifications;

  UserPreferences createUserPreferences([PreferencesService? preferences]) {
    userPreferences = UserPreferences(preferences: preferences);
    addTearDown(userPreferences.dispose);
    notifications = 0;
    userPreferences.addListener(() => notifications++);
    return userPreferences;
  }

  test('starts on All Events when nothing is stored', () async {
    createUserPreferences(await mockPreferences());
    expect(userPreferences.selectedEventCategory, isNull);

    createUserPreferences();
    expect(userPreferences.selectedEventCategory, isNull);
  });

  test('stores category changes, including All Events', () async {
    createUserPreferences(await mockPreferences());

    userPreferences.selectEventCategory(EventCategory.sports);
    expect(userPreferences.selectedEventCategory, EventCategory.sports);
    expect(await storedValue(categoryKey), 'sports');

    userPreferences.selectEventCategory(null);
    expect(userPreferences.selectedEventCategory, isNull);
    expect(await storedValue(categoryKey), 'all');
    expect(notifications, 2);
  });

  test('a new instance restores the category after a restart', () async {
    createUserPreferences(await mockPreferences());
    userPreferences.selectEventCategory(EventCategory.clubs);

    final restored = UserPreferences(preferences: await restartPreferences());
    addTearDown(restored.dispose);

    expect(restored.selectedEventCategory, EventCategory.clubs);
  });

  test('restores All Events when it was the last selection', () async {
    createUserPreferences(await mockPreferences({categoryKey: 'all'}));
    expect(userPreferences.selectedEventCategory, isNull);
  });

  test('falls back to All Events for an invalid stored value', () async {
    createUserPreferences(await mockPreferences({categoryKey: 'party'}));
    expect(userPreferences.selectedEventCategory, isNull);

    createUserPreferences(await mockPreferences({categoryKey: 7}));
    expect(userPreferences.selectedEventCategory, isNull);
  });

  test('does not notify or store when the category is unchanged', () async {
    createUserPreferences(await mockPreferences({categoryKey: 'academic'}));

    userPreferences.selectEventCategory(EventCategory.academic);

    expect(notifications, 0);
  });

  test('is independent from saved event IDs', () async {
    final preferences = await mockPreferences({
      savedKey: ['a'],
      categoryKey: 'social',
    });
    createUserPreferences(preferences);
    final savedEvents = SavedEvents(preferences: preferences);
    addTearDown(savedEvents.dispose);

    userPreferences.selectEventCategory(EventCategory.academic);
    expect(savedEvents.savedIds, {'a'});
    expect(await storedValue(savedKey), ['a']);

    savedEvents
      ..unsave('a')
      ..save('b');
    expect(userPreferences.selectedEventCategory, EventCategory.academic);
    expect(await storedValue(categoryKey), 'academic');
  });

  test('keeps the selection for the session when storing fails', () async {
    final logs = captureDebugPrints();
    createUserPreferences(PreferencesService(FailingSharedPreferences()));

    userPreferences.selectEventCategory(EventCategory.sports);
    await Future<void>.delayed(Duration.zero);

    expect(userPreferences.selectedEventCategory, EventCategory.sports);
    expect(notifications, 1);
    expect(logs, isNotEmpty);
  });
}
