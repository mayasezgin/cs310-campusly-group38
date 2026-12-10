import 'package:campusly/models/event.dart';
import 'package:campusly/repositories/data_exception.dart';
import 'package:campusly/state/event_provider.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes/fake_event_repository.dart';

final now = DateTime(2026, 12, 10, 12);

Event makeEvent(
  String id, {
  required DateTime start,
  String? ownerId = 'uid-chess',
  Duration length = const Duration(hours: 1),
}) => Event(
  id: id,
  title: 'Event $id',
  description: 'Campus activity',
  startAt: start,
  endAt: start.add(length),
  location: 'Student Center',
  category: EventCategory.social,
  organizerName: 'Chess Club',
  ownerId: ownerId,
);

/// Lets pending stream events reach the provider.
Future<void> settle() => Future<void>.delayed(Duration.zero);

void main() {
  late FakeEventRepository repository;
  late EventProvider provider;

  EventProvider createProvider() {
    provider = EventProvider(repository, clock: () => now);
    addTearDown(provider.dispose);
    return provider;
  }

  test('starts loading, then exposes events ordered by start time', () async {
    repository = FakeEventRepository([
      makeEvent('later', start: DateTime(2026, 12, 12)),
      makeEvent('sooner', start: DateTime(2026, 12, 11)),
    ]);
    createProvider();

    expect(provider.isLoading, isTrue);
    expect(provider.events, isEmpty);
    expect(provider.isEmpty, isFalse);

    await settle();

    expect(provider.isLoading, isFalse);
    expect(provider.hasError, isFalse);
    expect(provider.events.map((e) => e.id), ['sooner', 'later']);
  });

  test('reports an empty state when there are no events', () async {
    repository = FakeEventRepository();
    createProvider();
    await settle();

    expect(provider.isEmpty, isTrue);
    expect(provider.isLoading, isFalse);
  });

  test('upcomingEvents leaves out ended events but keeps past ones in '
      'events', () async {
    repository = FakeEventRepository([
      makeEvent('ended', start: DateTime(2026, 12, 9, 10)),
      makeEvent('happening-now', start: DateTime(2026, 12, 10, 11, 30)),
      makeEvent('tomorrow', start: DateTime(2026, 12, 11, 10)),
    ]);
    createProvider();
    await settle();

    expect(provider.upcomingEvents.map((e) => e.id), [
      'happening-now',
      'tomorrow',
    ]);
    expect(provider.events, hasLength(3));
  });

  test('eventsOwnedBy returns a club\'s events, past ones included', () async {
    repository = FakeEventRepository([
      makeEvent('chess-past', start: DateTime(2026, 11, 1)),
      makeEvent('photo', start: DateTime(2026, 12, 11), ownerId: 'uid-photo'),
      makeEvent('chess-next', start: DateTime(2026, 12, 12)),
      makeEvent('sample', start: DateTime(2026, 12, 13), ownerId: null),
    ]);
    createProvider();
    await settle();

    expect(provider.eventsOwnedBy('uid-chess').map((e) => e.id), [
      'chess-past',
      'chess-next',
    ]);
    expect(provider.eventById('photo')?.ownerId, 'uid-photo');
    expect(provider.eventById('missing'), isNull);
  });

  test('updates in real time after create, update and delete', () async {
    repository = FakeEventRepository();
    createProvider();
    await settle();
    var notifications = 0;
    provider.addListener(() => notifications++);

    final draft = makeEvent('', start: DateTime(2026, 12, 15), ownerId: null);
    final id = await provider.createEvent(draft, ownerId: 'uid-chess');
    await settle();

    final created = provider.eventById(id)!;
    expect(created.ownerId, 'uid-chess');
    expect(created.title, draft.title);

    await provider.updateEvent(created.copyWith(title: 'Chess Night'));
    await settle();
    expect(provider.eventById(id)!.title, 'Chess Night');

    await provider.deleteEvent(id);
    await settle();
    expect(provider.events, isEmpty);
    expect(provider.isEmpty, isTrue);
    expect(notifications, 3);
  });

  test('createEvent requires the owner UID', () async {
    repository = FakeEventRepository();
    createProvider();

    expect(
      provider.createEvent(
        makeEvent('', start: DateTime(2026, 12, 15)),
        ownerId: '',
      ),
      throwsArgumentError,
    );
  });

  test('shows a readable error and recovers on retry', () async {
    repository = FakeEventRepository([
      makeEvent('one', start: DateTime(2026, 12, 11)),
    ]);
    repository.failWith(
      const DataException('Cannot reach the server.', code: 'unavailable'),
    );
    createProvider();
    await settle();

    expect(provider.isLoading, isFalse);
    expect(provider.hasError, isTrue);
    expect(provider.errorMessage, 'Cannot reach the server.');
    expect(provider.isEmpty, isFalse);

    repository.recover();
    provider.retry();
    expect(provider.isLoading, isTrue);
    expect(provider.hasError, isFalse);

    await settle();
    expect(provider.isLoading, isFalse);
    expect(provider.errorMessage, isNull);
    expect(provider.events.single.id, 'one');
    expect(repository.watchCount, 2);
  });

  test('uses a generic message for unexpected errors', () async {
    repository = FakeEventRepository()..failWith(StateError('boom'));
    createProvider();
    await settle();

    expect(provider.errorMessage, 'Could not load events. Please try again.');
  });

  test('stops listening when disposed', () async {
    repository = FakeEventRepository();
    final provider = EventProvider(repository, clock: () => now);
    await settle();
    provider.dispose();

    // Would throw "used after being disposed" if still subscribed.
    await repository.createEvent(makeEvent('', start: DateTime(2026, 12, 15)));
    await settle();
  });
}
