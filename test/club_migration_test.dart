import 'package:campusly/models/user_profile.dart';
import 'package:campusly/screens/club/account_profile_screen.dart';
import 'package:campusly/screens/club/club_dashboard_screen.dart';
import 'package:campusly/screens/club/club_login_screen.dart';
import 'package:campusly/state/club_auth_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'club_screens_test.dart' show clubEvent, pumpRoute;
import 'fakes/community_fixtures.dart';
import 'fakes/fake_auth_service.dart';
import 'fakes/fake_event_repository.dart';

// A club that signed up before profiles existed has no users/{uid} document.
// The security rules block its event writes until it has a club profile, so
// the app must ask for one before opening the dashboard. See
// docs/club_account_migration.md.
void main() {
  late FakeAuthService auth;
  late FakeEventRepository events;

  setUp(() {
    auth = FakeAuthService(signedIn: legacyClub);
    events = FakeEventRepository([
      clubEvent(ownerId: legacyClub.uid, title: 'Chess Tournament'),
    ]);
  });

  ClubAuthProvider authProvider(WidgetTester tester) =>
      tester.element(find.byType(Scaffold).first).read<ClubAuthProvider>();

  testWidgets('a club without a profile picks a role before the dashboard', (
    tester,
  ) async {
    await pumpRoute(
      tester,
      ClubLoginScreen.routeName,
      auth: auth,
      events: events,
    );

    expect(find.byType(AccountProfileScreen), findsOneWidget);
    expect(find.byType(ClubDashboardScreen), findsNothing);
    // The club's existing name is filled in and Club is the default role.
    expect(find.widgetWithText(TextFormField, 'Chess Club'), findsOneWidget);
    expect(authProvider(tester).canManageEvents, isFalse);
  });

  testWidgets('choosing Club opens the dashboard with its existing events', (
    tester,
  ) async {
    await pumpRoute(
      tester,
      ClubLoginScreen.routeName,
      auth: auth,
      events: events,
    );

    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    expect(find.byType(ClubDashboardScreen), findsOneWidget);
    expect(find.text('Chess Tournament'), findsOneWidget);
    final provider = authProvider(tester);
    expect(provider.account?.role, UserRole.club);
    expect(provider.canManageEvents, isTrue);
  });

  testWidgets('choosing Student never opens the dashboard', (tester) async {
    await pumpRoute(
      tester,
      ClubLoginScreen.routeName,
      auth: auth,
      events: events,
    );

    await tester.tap(find.text('Student'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    expect(find.byType(StudentAccountScreen), findsOneWidget);
    expect(find.byType(ClubDashboardScreen), findsNothing);
    expect(authProvider(tester).canManageEvents, isFalse);
  });
}
