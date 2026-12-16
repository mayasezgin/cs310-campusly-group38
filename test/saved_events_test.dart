import 'package:campusly/services/preferences_service.dart';
import 'package:campusly/state/saved_events.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes/fake_preferences.dart';

const savedKey = PreferenceKeys.savedEventIds;

void main() {
  late SavedEvents savedEvents;
  late int notifications;

  SavedEvents createSavedEvents([PreferencesService? preferences]) {
    savedEvents = SavedEvents(preferences: preferences);
    addTearDown(savedEvents.dispose);
    notifications = 0;
    savedEvents.addListener(() => notifications++);
    return savedEvents;
  }

  test('works in memory without device storage', () {
    createSavedEvents();

    savedEvents.save('a');
    savedEvents.toggle('b');
    savedEvents.unsave('a');

    expect(savedEvents.savedIds, {'b'});
    expect(savedEvents.isSaved('a'), isFalse);
    expect(notifications, 3);
  });

  test('stores every save, unsave and toggle', () async {
    createSavedEvents(await mockPreferences());

    savedEvents.save('a');
    expect(await storedValue(savedKey), ['a']);

    savedEvents.save('b');
    expect(await storedValue(savedKey), ['a', 'b']);

    savedEvents.unsave('a');
    expect(await storedValue(savedKey), ['b']);

    savedEvents.toggle('c');
    expect(await storedValue(savedKey), ['b', 'c']);

    savedEvents.toggle('b');
    expect(await storedValue(savedKey), ['c']);
    expect(notifications, 5);
  });

  test('a new instance restores the saved IDs after a restart', () async {
    createSavedEvents(await mockPreferences());
    savedEvents
      ..save('a')
      ..save('b')
      ..unsave('a');

    final restored = SavedEvents(preferences: await restartPreferences());
    addTearDown(restored.dispose);

    expect(restored.savedIds, {'b'});
    expect(restored.isSaved('b'), isTrue);
    expect(restored.isSaved('a'), isFalse);
  });

  test('restores IDs saved before the app started', () async {
    createSavedEvents(
      await mockPreferences({
        savedKey: ['x', 'y'],
      }),
    );

    expect(savedEvents.savedIds, {'x', 'y'});
    expect(notifications, 0);
  });

  test('never saves an ID twice', () async {
    createSavedEvents(
      await mockPreferences({
        savedKey: ['a', 'a'],
      }),
    );
    expect(savedEvents.savedIds, {'a'});

    savedEvents.save('a');
    savedEvents.save('b');
    savedEvents.save('b');

    expect(savedEvents.savedIds, {'a', 'b'});
    expect(await storedValue(savedKey), ['a', 'b']);
    expect(notifications, 1);
  });

  test('ignores removing an ID that is not saved', () async {
    createSavedEvents(
      await mockPreferences({
        savedKey: ['a'],
      }),
    );

    savedEvents.unsave('missing');

    expect(notifications, 0);
    expect(await storedValue(savedKey), ['a']);
  });

  test('starts empty when the stored value is invalid', () async {
    createSavedEvents(await mockPreferences({savedKey: 'not-a-list'}));
    expect(savedEvents.savedIds, isEmpty);

    // The next change replaces the invalid value.
    savedEvents.save('a');
    expect(await storedValue(savedKey), ['a']);
  });

  test('keeps bookmarks for the session when storing fails', () async {
    final logs = captureDebugPrints();
    createSavedEvents(
      PreferencesService(
        FailingSharedPreferences(
          values: {
            savedKey: ['a'],
          },
          throwOnWrite: true,
        ),
      ),
    );

    savedEvents.save('b');
    savedEvents.unsave('a');
    await Future<void>.delayed(Duration.zero);

    expect(savedEvents.savedIds, {'b'});
    expect(notifications, 2);
    expect(logs, isNotEmpty);
  });

  test('savedIds cannot be changed from outside', () async {
    createSavedEvents(await mockPreferences());
    savedEvents.save('a');

    expect(() => savedEvents.savedIds.add('b'), throwsUnsupportedError);
  });
}
