import 'package:campusly/services/preferences_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('defaults to Showcase when no section was saved', () async {
    final prefs = PreferencesService(await SharedPreferences.getInstance());
    expect(prefs.readSelectedCommunitySection(), 'showcase');
  });

  test('remembers Collaborate using the persisted preferences', () async {
    final prefs = PreferencesService(await SharedPreferences.getInstance());
    expect(await prefs.writeSelectedCommunitySection('collaborate'), isTrue);

    final reopened = PreferencesService(await SharedPreferences.getInstance());
    expect(reopened.readSelectedCommunitySection(), 'collaborate');
  });

  test('falls back to Showcase for an invalid saved value', () async {
    SharedPreferences.setMockInitialValues({
      PreferenceKeys.selectedCommunitySection: 'not-a-section',
    });
    final prefs = PreferencesService(await SharedPreferences.getInstance());
    expect(prefs.readSelectedCommunitySection(), 'showcase');
  });

  test('does not store unknown Community sections', () async {
    final prefs = PreferencesService(await SharedPreferences.getInstance());
    expect(await prefs.writeSelectedCommunitySection('unknown'), isFalse);
    expect(prefs.readSelectedCommunitySection(), 'showcase');
  });
}
