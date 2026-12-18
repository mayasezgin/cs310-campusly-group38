import 'package:campusly/models/club_account.dart';
import 'package:campusly/repositories/data_exception.dart';
import 'package:campusly/state/showcase_provider.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes/community_fixtures.dart';
import 'fakes/fake_showcase_repository.dart';

Matcher throwsDataException(String code, [Object? message]) => throwsA(
  isA<DataException>()
      .having((e) => e.code, 'code', code)
      .having((e) => e.message, 'message', message ?? isNotEmpty),
);

void main() {
  late FakeShowcaseRepository repository;
  late ShowcaseProvider provider;

  Future<ShowcaseProvider> createProvider({ClubAccount? account}) async {
    provider = ShowcaseProvider(repository);
    addTearDown(provider.dispose);
    provider.updateAccount(account);
    await pumpEventQueue();
    return provider;
  }

  group('loading', () {
    test('starts loading, then lists showcases newest first', () async {
      repository = FakeShowcaseRepository([
        showcase('old', daysAgo: 3),
        showcase('new', daysAgo: 0),
        showcase('mid', daysAgo: 1),
      ]);
      provider = ShowcaseProvider(repository);
      addTearDown(provider.dispose);

      expect(provider.isLoading, isTrue);
      expect(provider.isEmpty, isFalse);
      await pumpEventQueue();

      expect(provider.isLoading, isFalse);
      expect(provider.showcases.map((s) => s.id), ['new', 'mid', 'old']);
    });

    test('reports an empty state', () async {
      repository = FakeShowcaseRepository();
      await createProvider();
      expect(provider.isEmpty, isTrue);
    });

    test('shows a readable error and recovers on retry', () async {
      repository = FakeShowcaseRepository([showcase('one')]);
      await createProvider();

      repository.failWith(
        const DataException('Cannot reach the server.', code: 'unavailable'),
      );
      await pumpEventQueue();
      expect(provider.hasError, isTrue);
      expect(provider.errorMessage, 'Cannot reach the server.');

      repository.recover();
      provider.retry();
      expect(provider.isLoading, isTrue);
      await pumpEventQueue();
      expect(provider.hasError, isFalse);
      expect(provider.showcases, hasLength(1));
      expect(repository.watchCount, 2);
    });

    test('uses a general message for unexpected errors', () async {
      repository = FakeShowcaseRepository();
      await createProvider();
      repository.failWith(StateError('boom'));
      await pumpEventQueue();
      expect(
        provider.errorMessage,
        'Could not load showcases. Please try again.',
      );
    });

    test('filters by author, tag and ID', () async {
      repository = FakeShowcaseRepository([
        showcase('ada-1', tags: ['Flutter', 'Maps']),
        showcase('berk-1', author: studentBerk, tags: ['Robotics']),
        showcase('ada-2', daysAgo: 1, tags: ['flutter']),
      ]);
      await createProvider(account: studentAda);

      expect(provider.showcasesBy('student-b').map((s) => s.id), ['berk-1']);
      expect(provider.myShowcases.map((s) => s.id), ['ada-1', 'ada-2']);
      expect(provider.showcasesTagged('FLUTTER ').map((s) => s.id), [
        'ada-1',
        'ada-2',
      ]);
      expect(provider.showcaseById('berk-1')?.authorName, 'Berk Demir');
      expect(provider.showcaseById('missing'), isNull);
    });
  });

  group('access', () {
    setUp(() => repository = FakeShowcaseRepository([showcase('ada-1')]));

    test('only a verified student can post', () async {
      await createProvider();
      expect(provider.canPost, isFalse);
      expect(provider.myShowcases, isEmpty);
      expect(
        provider.postBlockedReason,
        'Log in with a student account to continue.',
      );

      provider.updateAccount(roboticsClub);
      expect(provider.canPost, isFalse);
      expect(
        provider.postBlockedReason,
        'Only student accounts can use this feature.',
      );

      provider.updateAccount(legacyClub);
      expect(provider.canPost, isFalse);

      provider.updateAccount(unverifiedStudent);
      expect(provider.canPost, isFalse);
      expect(
        provider.postBlockedReason,
        'Verify your email address to continue.',
      );

      provider.updateAccount(studentAda);
      expect(provider.canPost, isTrue);
      expect(provider.postBlockedReason, isNull);
    });

    test('notifies listeners only when the account changes', () async {
      await createProvider(account: studentAda);
      var notifications = 0;
      provider.addListener(() => notifications++);

      provider.updateAccount(studentAda);
      expect(notifications, 0);

      provider.updateAccount(studentBerk);
      provider.updateAccount(null);
      expect(notifications, 2);
    });

    test('canEdit is true only for the author', () async {
      await createProvider(account: studentAda);
      final post = provider.showcaseById('ada-1')!;
      expect(provider.canEdit(post), isTrue);

      provider.updateAccount(studentBerk);
      expect(provider.canEdit(post), isFalse);
    });
  });

  group('createShowcase', () {
    setUp(() => repository = FakeShowcaseRepository());

    test('posts under the signed-in student with cleaned input', () async {
      await createProvider(account: studentAda);

      final id = await provider.createShowcase(
        title: '  Campus Nav ',
        description: ' Routes between buildings. ',
        tags: ['Flutter', ' flutter', ''],
        projectUrl: ' https://github.com/example/nav ',
        imageUrl: '',
      );
      await pumpEventQueue();

      final saved = repository.saved.single;
      expect(saved.authorId, 'student-a');
      expect(saved.authorName, 'Ada Yilmaz');
      expect(saved.title, 'Campus Nav');
      expect(saved.tags, ['Flutter']);
      expect(saved.projectUrl, 'https://github.com/example/nav');
      expect(saved.imageUrl, isNull);
      expect(provider.showcaseById(id)?.title, 'Campus Nav');
      expect(provider.myShowcases, hasLength(1));
    });

    test('refuses accounts that cannot post, before saving', () async {
      for (final account in [
        null,
        roboticsClub,
        legacyClub,
        unverifiedStudent,
      ]) {
        provider = ShowcaseProvider(repository)..updateAccount(account);
        addTearDown(provider.dispose);
        await expectLater(
          provider.createShowcase(title: 'Title', description: 'Text'),
          throwsA(isA<DataException>()),
        );
      }
      expect(repository.saved, isEmpty);
    });

    test('refuses input that breaks a limit, before saving', () async {
      await createProvider(account: studentAda);

      await expectLater(
        provider.createShowcase(title: '   ', description: 'Text'),
        throwsDataException('invalid-argument', 'Title is required.'),
      );
      await expectLater(
        provider.createShowcase(
          title: 'Title',
          description: 'Text',
          projectUrl: 'not a link',
        ),
        throwsDataException('invalid-argument'),
      );
      expect(repository.saved, isEmpty);
    });

    test('passes on repository errors', () async {
      await createProvider(account: studentAda);
      repository.writeError = const DataException(
        'You do not have permission to do this.',
        code: 'permission-denied',
      );
      await expectLater(
        provider.createShowcase(title: 'Title', description: 'Text'),
        throwsDataException('permission-denied'),
      );
    });
  });

  group('update and delete', () {
    setUp(
      () => repository = FakeShowcaseRepository([
        showcase('ada-1'),
        showcase('berk-1', author: studentBerk),
      ]),
    );

    test('the author edits a showcase and can remove its link', () async {
      await createProvider(account: studentAda);
      final post = provider
          .showcaseById('ada-1')!
          .copyWith(title: ' Edited ', projectUrl: '');

      await provider.updateShowcase(post);
      await pumpEventQueue();

      expect(provider.showcaseById('ada-1')?.title, 'Edited');
      expect(provider.showcaseById('ada-1')?.projectUrl, isNull);
    });

    test('nobody else can edit or delete it', () async {
      await createProvider(account: studentAda);
      final theirs = provider.showcaseById('berk-1')!;

      await expectLater(
        provider.updateShowcase(theirs.copyWith(title: 'Hijacked')),
        throwsDataException('permission-denied'),
      );
      await expectLater(
        provider.deleteShowcase(theirs),
        throwsDataException('permission-denied'),
      );
      // A changed authorId on the passed copy doesn't fool the check.
      await expectLater(
        provider.updateShowcase(theirs.copyWith(authorId: 'student-a')),
        throwsDataException('permission-denied'),
      );
      expect(repository['berk-1']?.title, 'Showcase berk-1');
    });

    test('validates edits', () async {
      await createProvider(account: studentAda);
      await expectLater(
        provider.updateShowcase(
          provider.showcaseById('ada-1')!.copyWith(description: ' '),
        ),
        throwsDataException('invalid-argument', 'Description is required.'),
      );
    });

    test('the author deletes a showcase', () async {
      await createProvider(account: studentAda);
      await provider.deleteShowcase(provider.showcaseById('ada-1')!);
      await pumpEventQueue();
      expect(provider.showcaseById('ada-1'), isNull);
      expect(provider.showcases, hasLength(1));
    });
  });
}
