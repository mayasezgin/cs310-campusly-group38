import 'package:campusly/models/club_account.dart';
import 'package:campusly/models/collaboration.dart';
import 'package:campusly/models/collaboration_request.dart';
import 'package:campusly/repositories/data_exception.dart';
import 'package:campusly/state/collaboration_provider.dart';
import 'package:campusly/state/collaboration_request_provider.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes/community_fixtures.dart';
import 'fakes/fake_collaboration_repository.dart';
import 'showcase_provider_test.dart' show throwsDataException;

final adaProject = collaboration('ada-project');
final adaFull = collaboration(
  'ada-full',
  daysAgo: 1,
  maxCollaborators: 1,
  collaboratorIds: ['student-c'],
);
final adaClosed = collaboration(
  'ada-closed',
  daysAgo: 2,
  status: CollaborationStatus.closed,
);
final berkProject = collaboration('berk-project', owner: studentBerk);

void main() {
  late FakeCollaborationRepository repository;
  late CollaborationRequestProvider provider;

  Future<void> signIn(ClubAccount? account) async {
    provider.updateAccount(account);
    await pumpEventQueue();
  }

  setUp(() {
    repository = FakeCollaborationRepository(
      collaborations: [adaProject, adaFull, adaClosed, berkProject],
      requests: [
        collaborationRequest(adaProject, studentBerk, daysAgo: 1),
        collaborationRequest(
          adaProject,
          studentCem,
          status: CollaborationRequestStatus.declined,
          daysAgo: 2,
        ),
        collaborationRequest(berkProject, studentAda),
      ],
    );
    provider = CollaborationRequestProvider(repository);
    addTearDown(provider.dispose);
  });

  group('loading', () {
    test('loads nothing until a verified student signs in', () async {
      for (final account in [
        null,
        roboticsClub,
        legacyClub,
        unverifiedStudent,
      ]) {
        await signIn(account);
        expect(provider.isLoading, isFalse);
        expect(provider.incomingRequests, isEmpty);
        expect(provider.sentRequests, isEmpty);
      }
      expect(repository.watchCounts, isEmpty);
    });

    test('loads incoming and sent requests, newest first', () async {
      provider.updateAccount(studentAda);
      expect(provider.isLoading, isTrue);
      await pumpEventQueue();

      expect(provider.isLoading, isFalse);
      expect(provider.incomingRequests.map((r) => r.requesterId), [
        'student-b',
        'student-c',
      ]);
      expect(provider.pendingIncomingRequests.map((r) => r.requesterId), [
        'student-b',
      ]);
      expect(provider.pendingIncomingCount, 1);
      expect(provider.sentRequests.map((r) => r.collaborationId), [
        'berk-project',
      ]);
      expect(provider.requestsFor('ada-project'), hasLength(2));
      expect(provider.requestsFor('ada-full'), isEmpty);
      expect(provider.sentRequestFor('berk-project')?.isPending, isTrue);
      expect(provider.sentRequestFor('ada-project'), isNull);
    });

    test('reloads for another account and clears on sign-out', () async {
      await signIn(studentAda);
      await signIn(studentBerk);
      expect(provider.sentRequests.map((r) => r.collaborationId), [
        'ada-project',
      ]);
      expect(provider.incomingRequests.map((r) => r.requesterId), [
        'student-a',
      ]);
      expect(repository.watchCounts['incoming:student-b'], 1);

      await signIn(null);
      expect(provider.incomingRequests, isEmpty);
      expect(provider.sentRequests, isEmpty);
      expect(provider.isLoading, isFalse);
    });

    test('does not reload when the same account is passed again', () async {
      await signIn(studentAda);
      await signIn(studentAda);
      expect(repository.watchCounts['incoming:student-a'], 1);
      expect(repository.watchCounts['sent:student-a'], 1);
    });

    test('shows a readable error and recovers on retry', () async {
      await signIn(studentAda);
      repository.failWith(const DataException('Offline.'));
      await pumpEventQueue();
      expect(provider.errorMessage, 'Offline.');
      expect(provider.isLoading, isFalse);

      repository.recover();
      provider.retry();
      await pumpEventQueue();
      expect(provider.hasError, isFalse);
      expect(provider.incomingRequests, hasLength(2));
    });
  });

  group('sending', () {
    test('requestBlockedReason explains every case', () async {
      await signIn(null);
      expect(
        provider.requestBlockedReason(adaProject),
        'Log in with a student account to continue.',
      );

      await signIn(roboticsClub);
      expect(
        provider.requestBlockedReason(adaProject),
        'Only student accounts can use this feature.',
      );

      await signIn(studentAda);
      expect(
        provider.requestBlockedReason(adaProject),
        'This is your own project.',
      );
      expect(
        provider.requestBlockedReason(berkProject),
        'You have already sent a request for this project.',
      );

      await signIn(studentCem);
      expect(
        provider.requestBlockedReason(adaProject),
        'Your request for this project was declined.',
      );
      expect(
        provider.requestBlockedReason(adaFull),
        'You are already part of this project.',
      );
      expect(provider.canRequest(berkProject), isTrue);

      await signIn(studentBerk);
      expect(
        provider.requestBlockedReason(adaClosed),
        'This project is not accepting requests.',
      );
      expect(
        provider.requestBlockedReason(adaFull),
        'This project has no open spots left.',
      );
    });

    test('sends a request with the student name and trimmed message', () async {
      await signIn(studentCem);

      final id = await provider.sendRequest(
        berkProject,
        message: '  I know Firebase.  ',
      );
      await pumpEventQueue();

      expect(id, 'berk-project_student-c');
      final sent = provider.sentRequestFor('berk-project')!;
      expect(sent.requesterName, 'Cem Kaya');
      expect(sent.ownerId, 'student-b');
      expect(sent.collaborationTitle, 'Project berk-project');
      expect(sent.message, 'I know Firebase.');
      expect(sent.isPending, isTrue);
      expect(provider.canRequest(berkProject), isFalse);
    });

    test('marks the request as sending while it is saved', () async {
      await signIn(studentCem);
      var sawSending = false;
      provider.addListener(() {
        if (provider.isSendingTo('berk-project')) sawSending = true;
      });

      await provider.sendRequest(berkProject);

      expect(sawSending, isTrue);
      expect(provider.isSendingTo('berk-project'), isFalse);
    });

    test('refuses blocked requests before saving', () async {
      await signIn(studentAda);
      final before = repository.allRequests.length;

      await expectLater(
        provider.sendRequest(adaProject),
        throwsDataException('failed-precondition', 'This is your own project.'),
      );
      await expectLater(
        provider.sendRequest(berkProject),
        throwsDataException('already-exists'),
      );
      await signIn(unverifiedStudent);
      await expectLater(
        provider.sendRequest(berkProject),
        throwsDataException('permission-denied'),
      );
      expect(repository.allRequests, hasLength(before));
    });

    test('refuses a message over 500 characters', () async {
      await signIn(studentCem);
      await expectLater(
        provider.sendRequest(berkProject, message: 'x' * 501),
        throwsDataException(
          'invalid-argument',
          'Message must be at most 500 characters.',
        ),
      );
    });

    test('the repository still refuses a duplicate the provider has not '
        'loaded yet', () async {
      await signIn(studentCem);
      await provider.sendRequest(berkProject);
      // A second device sends the same request before the list updates.
      await expectLater(
        repository.sendRequest(collaborationRequest(berkProject, studentCem)),
        throwsDataException('already-exists'),
      );
    });
  });

  group('answering', () {
    test('the owner accepts a request and the requester joins', () async {
      final collaborations = CollaborationProvider(repository);
      addTearDown(collaborations.dispose);
      await signIn(studentAda);

      final request = provider.pendingIncomingRequests.single;
      await provider.acceptRequest(request);
      await pumpEventQueue();

      expect(provider.requestsFor('ada-project').first.isAccepted, isTrue);
      expect(provider.pendingIncomingCount, 0);
      expect(collaborations.collaborationById('ada-project')?.collaboratorIds, [
        'student-b',
      ]);
      expect(provider.isProcessing(request.id), isFalse);
    });

    test('the owner declines a request', () async {
      await signIn(studentAda);
      await provider.declineRequest(provider.pendingIncomingRequests.single);
      await pumpEventQueue();

      expect(
        repository.request('ada-project_student-b')?.status,
        CollaborationRequestStatus.declined,
      );
      expect(repository.collaboration('ada-project')?.collaboratorIds, isEmpty);
    });

    test('a request is answered only once', () async {
      await signIn(studentAda);
      final declined = provider.requestsFor('ada-project').last;
      expect(declined.isDeclined, isTrue);

      await expectLater(
        provider.acceptRequest(declined),
        throwsDataException('failed-precondition'),
      );
      // A stale copy that still says pending is checked against the loaded
      // one.
      await expectLater(
        provider.acceptRequest(
          declined.copyWith(status: CollaborationRequestStatus.pending),
        ),
        throwsDataException('failed-precondition'),
      );
    });

    test('only the owner answers', () async {
      await signIn(studentBerk);
      final mine = provider.sentRequestFor('ada-project')!;

      await expectLater(
        provider.acceptRequest(mine),
        throwsDataException('permission-denied'),
      );
      await expectLater(
        provider.declineRequest(mine.copyWith(ownerId: 'student-b')),
        throwsDataException('permission-denied'),
      );
      expect(repository.request(mine.id)?.isPending, isTrue);
    });

    test('accepting fails when the collaboration is full', () async {
      final full = collaboration(
        'full',
        maxCollaborators: 1,
        collaboratorIds: ['student-c'],
      );
      repository = FakeCollaborationRepository(
        collaborations: [full],
        requests: [collaborationRequest(full, studentBerk)],
      );
      provider = CollaborationRequestProvider(repository);
      addTearDown(provider.dispose);
      await signIn(studentAda);

      await expectLater(
        provider.acceptRequest(provider.pendingIncomingRequests.single),
        throwsDataException(
          'failed-precondition',
          'This project has no open spots left.',
        ),
      );
    });
  });

  group('withdrawing', () {
    test(
      'the requester withdraws a pending request and can send again',
      () async {
        await signIn(studentBerk);
        final mine = provider.sentRequestFor('ada-project')!;

        await provider.withdrawRequest(mine);
        await pumpEventQueue();
        expect(provider.sentRequestFor('ada-project'), isNull);
        expect(provider.canRequest(adaProject), isTrue);

        await provider.sendRequest(adaProject);
        await pumpEventQueue();
        expect(provider.sentRequestFor('ada-project')?.isPending, isTrue);
      },
    );

    test('only pending requests of the requester can be withdrawn', () async {
      await signIn(studentCem);
      final declined = provider.sentRequestFor('ada-project')!;
      await expectLater(
        provider.withdrawRequest(declined),
        throwsDataException('failed-precondition'),
      );

      await signIn(studentAda);
      await expectLater(
        provider.withdrawRequest(provider.pendingIncomingRequests.single),
        throwsDataException('permission-denied'),
      );
    });
  });
}
