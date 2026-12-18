import 'package:campusly/models/club_account.dart';
import 'package:campusly/state/club_auth_provider.dart';
import 'package:campusly/state/collaboration_provider.dart';
import 'package:campusly/state/collaboration_request_provider.dart';
import 'package:campusly/state/community_providers.dart';
import 'package:campusly/state/showcase_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'fakes/community_fixtures.dart';
import 'fakes/fake_auth_service.dart';
import 'fakes/fake_collaboration_repository.dart';
import 'fakes/fake_showcase_repository.dart';

/// Shows what a Community screen would read from the providers.
class _CommunityProbe extends StatelessWidget {
  const _CommunityProbe();

  @override
  Widget build(BuildContext context) {
    final showcases = context.watch<ShowcaseProvider>();
    final collaborations = context.watch<CollaborationProvider>();
    final requests = context.watch<CollaborationRequestProvider>();
    return Column(
      children: [
        Text('showcases: ${showcases.showcases.length}'),
        Text('mine: ${showcases.myShowcases.length}'),
        Text('can post: ${showcases.canPost}'),
        Text('open: ${collaborations.openCollaborations.length}'),
        Text('incoming: ${requests.pendingIncomingCount}'),
        Text('sent: ${requests.sentRequests.length}'),
      ],
    );
  }
}

void main() {
  late FakeAuthService auth;
  late FakeShowcaseRepository showcases;
  late FakeCollaborationRepository collaborations;

  setUp(() {
    final adaProject = collaboration('ada-project');
    showcases = FakeShowcaseRepository([
      showcase('ada-1'),
      showcase('berk-1', author: studentBerk, daysAgo: 1),
    ]);
    collaborations = FakeCollaborationRepository(
      collaborations: [adaProject],
      requests: [collaborationRequest(adaProject, studentBerk)],
    );
  });

  Future<void> pumpApp(WidgetTester tester, {ClubAccount? signedIn}) async {
    auth = FakeAuthService(signedIn: signedIn);
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => ClubAuthProvider(auth)),
          ...communityProviders(
            showcases: showcases,
            collaborations: collaborations,
          ),
        ],
        child: const MaterialApp(home: Scaffold(body: _CommunityProbe())),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('signed-out users browse but cannot post', (tester) async {
    await pumpApp(tester);

    expect(find.text('showcases: 2'), findsOneWidget);
    expect(find.text('open: 1'), findsOneWidget);
    expect(find.text('can post: false'), findsOneWidget);
    expect(find.text('incoming: 0'), findsOneWidget);
    expect(collaborations.watchCounts.keys, ['collaborations']);
  });

  testWidgets('a signed-in student gets their posts and requests', (
    tester,
  ) async {
    await pumpApp(tester, signedIn: studentAda);

    expect(find.text('can post: true'), findsOneWidget);
    expect(find.text('mine: 1'), findsOneWidget);
    expect(find.text('incoming: 1'), findsOneWidget);
    expect(find.text('sent: 0'), findsOneWidget);
  });

  testWidgets('the providers follow login and logout', (tester) async {
    await pumpApp(tester);
    auth.addAccount(studentBerk, 'secret123');
    final context = tester.element(find.byType(_CommunityProbe));

    await context.read<ClubAuthProvider>().signIn(
      email: studentBerk.email,
      password: 'secret123',
    );
    await tester.pumpAndSettle();
    expect(find.text('can post: true'), findsOneWidget);
    expect(find.text('mine: 1'), findsOneWidget);
    expect(find.text('sent: 1'), findsOneWidget);

    await context.read<ClubAuthProvider>().signOut();
    await tester.pumpAndSettle();
    expect(find.text('can post: false'), findsOneWidget);
    expect(find.text('mine: 0'), findsOneWidget);
    expect(find.text('sent: 0'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('clubs browse but cannot post', (tester) async {
    await pumpApp(tester, signedIn: roboticsClub);

    expect(find.text('showcases: 2'), findsOneWidget);
    expect(find.text('can post: false'), findsOneWidget);
    expect(collaborations.watchCounts.keys, ['collaborations']);
  });

  testWidgets('a post made through the provider shows up', (tester) async {
    await pumpApp(tester, signedIn: studentAda);
    final context = tester.element(find.byType(_CommunityProbe));

    await context.read<ShowcaseProvider>().createShowcase(
      title: 'Robot Arm',
      description: 'A 3D-printed robot arm.',
    );
    await tester.pumpAndSettle();

    expect(find.text('showcases: 3'), findsOneWidget);
    expect(find.text('mine: 2'), findsOneWidget);
  });
}
