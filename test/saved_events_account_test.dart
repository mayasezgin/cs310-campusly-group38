import 'package:campusly/models/event.dart';
import 'package:campusly/screens/home_screen.dart';
import 'package:campusly/services/preferences_service.dart';
import 'package:campusly/state/club_auth_provider.dart';
import 'package:campusly/state/saved_events.dart';
import 'package:campusly/state/user_preferences.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'fakes/fake_preferences.dart';
import 'persistence_app_test.dart' show persistentApp;

void main() {
  test('each account and the guest restore their own saved events', () async {
    final preferences = await mockPreferences();
    final saved = SavedEvents(preferences: preferences);
    addTearDown(saved.dispose);

    saved.save('guest-event');
    saved.updateAccount('ada');
    expect(saved.savedIds, isEmpty);
    saved.save('ada-event');
    saved.updateAccount('berk');
    expect(saved.savedIds, isEmpty);

    // After a restart every list is read from the device again.
    final restored = SavedEvents(preferences: await restartPreferences());
    addTearDown(restored.dispose);
    expect(restored.savedIds, {'guest-event'});
    restored.updateAccount('ada');
    expect(restored.savedIds, {'ada-event'});
    restored.updateAccount('berk');
    expect(restored.savedIds, isEmpty);
  });

  test('an invalid list of one account falls back to empty', () async {
    final saved = SavedEvents(
      preferences: await mockPreferences({
        PreferenceKeys.savedEventIdsFor('ada'): 42,
      }),
    );
    addTearDown(saved.dispose);

    saved.updateAccount('ada');
    expect(saved.savedIds, isEmpty);
    saved.save('a');
    expect(await storedValue(PreferenceKeys.savedEventIdsFor('ada')), ['a']);
  });

  test('switching accounts keeps the saved event category', () async {
    final preferences = await mockPreferences();
    final settings = UserPreferences(preferences: preferences);
    final saved = SavedEvents(preferences: preferences);
    addTearDown(settings.dispose);
    addTearDown(saved.dispose);

    settings.selectEventCategory(EventCategory.sports);
    saved
      ..updateAccount('ada')
      ..save('a')
      ..updateAccount(null);

    final restored = UserPreferences(preferences: await restartPreferences());
    addTearDown(restored.dispose);
    expect(restored.selectedEventCategory, EventCategory.sports);
  });

  testWidgets('logging out hides the saved events, logging in restores them', (
    tester,
  ) async {
    await tester.pumpWidget(persistentApp(await mockPreferences()));
    await tester.pumpAndSettle();
    final context = tester.element(find.byType(HomeScreen));
    final auth = context.read<ClubAuthProvider>();
    final saved = context.read<SavedEvents>()..save('ada-event');

    await auth.signOut();
    await tester.pumpAndSettle();
    expect(saved.savedIds, isEmpty);

    // The fake service gives Ada this password.
    await auth.signIn(email: 'ada@university.edu', password: 'secret123');
    await tester.pumpAndSettle();
    expect(saved.savedIds, {'ada-event'});
    expect(tester.takeException(), isNull);
  });
}
