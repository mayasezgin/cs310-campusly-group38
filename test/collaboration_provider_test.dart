import 'package:campusly/models/club_account.dart';
import 'package:campusly/models/collaboration.dart';
import 'package:campusly/repositories/data_exception.dart';
import 'package:campusly/state/collaboration_provider.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes/community_fixtures.dart';
import 'fakes/fake_collaboration_repository.dart';
import 'showcase_provider_test.dart' show throwsDataException;

void main() {
  late FakeCollaborationRepository repository;
  late CollaborationProvider provider;

  Future<void> createProvider({ClubAccount? account}) async {
    provider = CollaborationProvider(repository);
    addTearDown(provider.dispose);
    provider.updateAccount(account);
    await pumpEventQueue();
  }

  group('loading', () {
    setUp(
      () => repository = FakeCollaborationRepository(
        collaborations: [
          collaboration('old', daysAgo: 3),
          collaboration(
            'closed',
            daysAgo: 2,
            status: CollaborationStatus.closed,
          ),
          collaboration(
            'full',
            daysAgo: 1,
            owner: studentBerk,
            maxCollaborators: 1,
            collaboratorIds: ['student-a'],
          ),
          collaboration('new', owner: studentBerk),
        ],
      ),
    );

    test('lists collaborations newest first', () async {
      provider = CollaborationProvider(repository);
      addTearDown(provider.dispose);
      expect(provider.isLoading, isTrue);
      await pumpEventQueue();

      expect(provider.isLoading, isFalse);
      expect(provider.collaborations.map((c) => c.id), [
        'new',
        'full',
        'closed',
        'old',
      ]);
    });

    test('openCollaborations leaves out closed and full ones', () async {
      await createProvider();
      expect(provider.openCollaborations.map((c) => c.id), ['new', 'old']);
    });

    test('my and joined collaborations follow the account', () async {
      await createProvider(account: studentAda);
      expect(provider.myCollaborations.map((c) => c.id), ['closed', 'old']);
      expect(provider.joinedCollaborations.map((c) => c.id), ['full']);

      provider.updateAccount(null);
      expect(provider.myCollaborations, isEmpty);
      expect(provider.joinedCollaborations, isEmpty);
    });

    test('shows a readable error and recovers on retry', () async {
      await createProvider();
      repository.failWith(const DataException('Offline.'));
      await pumpEventQueue();
      expect(provider.errorMessage, 'Offline.');

      repository.recover();
      provider.retry();
      await pumpEventQueue();
      expect(provider.hasError, isFalse);
      expect(provider.collaborations, hasLength(4));
    });
  });

  group('createCollaboration', () {
    setUp(() => repository = FakeCollaborationRepository());

    test('posts an open collaboration under the signed-in student', () async {
      await createProvider(account: studentAda);

      final id = await provider.createCollaboration(
        title: ' Study Buddy ',
        description: 'Find study partners.',
        skills: ['Flutter', 'flutter', ' Figma '],
        maxCollaborators: 3,
      );
      await pumpEventQueue();

      final saved = provider.collaborationById(id)!;
      expect(saved.title, 'Study Buddy');
      expect(saved.skills, ['Flutter', 'Figma']);
      expect(saved.maxCollaborators, 3);
      expect(saved.ownerId, 'student-a');
      expect(saved.ownerName, 'Ada Yilmaz');
      expect(saved.status, CollaborationStatus.open);
      expect(saved.collaboratorIds, isEmpty);
      expect(provider.canEdit(saved), isTrue);
    });

    test('refuses clubs, legacy accounts and unverified students', () async {
      for (final account in [roboticsClub, legacyClub, unverifiedStudent]) {
        await createProvider(account: account);
        await expectLater(
          provider.createCollaboration(title: 'T', description: 'D'),
          throwsA(isA<DataException>()),
        );
      }
      expect(repository.collaboration('collaboration-1'), isNull);
    });

    test('refuses a collaborator limit outside 1 to 10', () async {
      await createProvider(account: studentAda);
      for (final limit in [0, 11]) {
        await expectLater(
          provider.createCollaboration(
            title: 'T',
            description: 'D',
            maxCollaborators: limit,
          ),
          throwsDataException(
            'invalid-argument',
            'Choose between 1 and 10 collaborators.',
          ),
        );
      }
    });
  });

  group('owner actions', () {
    setUp(
      () => repository = FakeCollaborationRepository(
        collaborations: [
          collaboration(
            'mine',
            maxCollaborators: 3,
            collaboratorIds: ['student-c', 'student-d'],
          ),
          collaboration('theirs', owner: studentBerk),
        ],
      ),
    );

    test('the owner edits a collaboration', () async {
      await createProvider(account: studentAda);
      await provider.updateCollaboration(
        provider.collaborationById('mine')!.copyWith(title: 'Renamed'),
      );
      await pumpEventQueue();
      expect(provider.collaborationById('mine')?.title, 'Renamed');
    });

    test('edits never change collaborators', () async {
      await createProvider(account: studentAda);
      await provider.updateCollaboration(
        provider.collaborationById('mine')!.copyWith(collaboratorIds: []),
      );
      await pumpEventQueue();
      expect(provider.collaborationById('mine')?.collaboratorIds, [
        'student-c',
        'student-d',
      ]);
    });

    test('the limit cannot drop below current collaborators', () async {
      await createProvider(account: studentAda);
      // The passed copy claims no collaborators, but the loaded one has two.
      await expectLater(
        provider.updateCollaboration(
          provider
              .collaborationById('mine')!
              .copyWith(maxCollaborators: 1, collaboratorIds: []),
        ),
        throwsDataException(
          'invalid-argument',
          'This project already has 2 collaborators.',
        ),
      );
      expect(repository.collaboration('mine')?.maxCollaborators, 3);
    });

    test('setStatus closes and reopens', () async {
      await createProvider(account: studentAda);
      final mine = provider.collaborationById('mine')!;

      await provider.setStatus(mine, CollaborationStatus.closed);
      await pumpEventQueue();
      expect(provider.collaborationById('mine')?.isOpen, isFalse);
      expect(provider.openCollaborations.map((c) => c.id), ['theirs']);

      await provider.setStatus(mine, CollaborationStatus.open);
      await pumpEventQueue();
      expect(provider.collaborationById('mine')?.isOpen, isTrue);
    });

    test('nobody else can edit, close or delete it', () async {
      await createProvider(account: studentAda);
      final theirs = provider.collaborationById('theirs')!;
      expect(provider.canEdit(theirs), isFalse);

      await expectLater(
        provider.updateCollaboration(theirs.copyWith(title: 'Hijacked')),
        throwsDataException('permission-denied'),
      );
      await expectLater(
        provider.setStatus(theirs, CollaborationStatus.closed),
        throwsDataException('permission-denied'),
      );
      await expectLater(
        provider.deleteCollaboration(theirs.copyWith(ownerId: 'student-a')),
        throwsDataException('permission-denied'),
      );
      expect(repository.collaboration('theirs')?.title, 'Project theirs');
    });

    test('deleting removes the collaboration and its requests', () async {
      final mine = collaboration('mine');
      repository = FakeCollaborationRepository(
        collaborations: [mine],
        requests: [collaborationRequest(mine, studentBerk)],
      );
      await createProvider(account: studentAda);

      await provider.deleteCollaboration(mine);
      await pumpEventQueue();

      expect(provider.collaborations, isEmpty);
      expect(repository.allRequests, isEmpty);
    });
  });
}
