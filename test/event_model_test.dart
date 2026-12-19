import 'package:campusly/data/sample_events.dart';
import 'package:campusly/models/event.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> validEventMap() => {
  'title': 'Study Skills Workshop',
  'description': 'Try practical techniques for planning and exam preparation.',
  'startAt': Timestamp.fromDate(DateTime(2026, 12, 14, 13)),
  'endAt': Timestamp.fromDate(DateTime(2026, 12, 14, 14)),
  'location': 'Library Seminar Room',
  'category': 'academic',
  'organizerName': 'Academic Support Center',
  'ownerId': 'uid-club',
  'imagePathOrUrl': null,
  'createdAt': Timestamp.fromDate(DateTime(2026, 12, 1, 9)),
  'updatedAt': Timestamp.fromDate(DateTime(2026, 12, 2, 9)),
};

Matcher throwsFormatMentioning(String text) => throwsA(
  isA<FormatException>().having((e) => e.message, 'message', contains(text)),
);

void main() {
  group('Event.fromMap', () {
    test('reads every field and converts timestamps', () {
      final event = Event.fromMap('event-1', validEventMap());

      expect(event.id, 'event-1');
      expect(event.title, 'Study Skills Workshop');
      expect(event.startAt, DateTime(2026, 12, 14, 13));
      expect(event.endAt, DateTime(2026, 12, 14, 14));
      expect(event.location, 'Library Seminar Room');
      expect(event.category, EventCategory.academic);
      expect(event.organizerName, 'Academic Support Center');
      expect(event.ownerId, 'uid-club');
      expect(event.imagePathOrUrl, isNull);
      expect(event.createdAt, DateTime(2026, 12, 1, 9));
      expect(event.updatedAt, DateTime(2026, 12, 2, 9));
    });

    test('round-trips through toMap', () {
      final event = Event.fromMap(
        'event-1',
        validEventMap()..['imagePathOrUrl'] = 'https://example.com/a.png',
      );
      final copy = Event.fromMap('event-1', event.toMap());

      expect(copy.toMap(), event.toMap());
      expect(copy.imagePathOrUrl, 'https://example.com/a.png');
    });

    test('stores every category by its enum name', () {
      for (final category in EventCategory.values) {
        final map = validEventMap()..['category'] = category.name;
        final event = Event.fromMap('event-1', map);

        expect(event.category, category);
        expect(event.toMap()['category'], category.name);
      }
    });

    test('accepts missing optional fields', () {
      final map = validEventMap()
        ..remove('imagePathOrUrl')
        ..remove('createdAt')
        ..remove('updatedAt');

      final event = Event.fromMap('event-1', map);

      expect(event.imagePathOrUrl, isNull);
      expect(event.createdAt, isNull);
      expect(event.updatedAt, isNull);
    });

    test('treats a blank image as no image', () {
      final event = Event.fromMap(
        'event-1',
        validEventMap()..['imagePathOrUrl'] = '  ',
      );

      expect(event.imagePathOrUrl, isNull);
    });

    test('rejects each missing or null required field by name', () {
      const required = [
        'title',
        'description',
        'startAt',
        'endAt',
        'location',
        'category',
        'organizerName',
        'ownerId',
      ];
      for (final field in required) {
        expect(
          () => Event.fromMap('event-1', validEventMap()..remove(field)),
          throwsFormatMentioning(field),
          reason: 'missing $field',
        );
        expect(
          () => Event.fromMap('event-1', validEventMap()..[field] = null),
          throwsFormatMentioning(field),
          reason: 'null $field',
        );
      }
    });

    test('rejects fields with the wrong type or value', () {
      final cases = <String, Object?>{
        'title': 42,
        'location': '',
        'ownerId': '   ',
        'startAt': '2026-12-14T13:00',
        'endAt': 1700000000,
        'category': 'concert',
        'imagePathOrUrl': 7,
        'createdAt': 'yesterday',
      };
      for (final entry in cases.entries) {
        expect(
          () => Event.fromMap(
            'event-1',
            validEventMap()..[entry.key] = entry.value,
          ),
          throwsFormatMentioning(entry.key),
          reason: '${entry.key}: ${entry.value}',
        );
      }
    });

    test('rejects an event that ends before it starts', () {
      final map = validEventMap()
        ..['endAt'] = Timestamp.fromDate(DateTime(2026, 12, 14, 12));

      expect(
        () => Event.fromMap('event-1', map),
        throwsFormatMentioning('endAt'),
      );
    });
  });

  group('Event', () {
    test('keeps the original constructor and sample data working', () {
      final events = sampleEvents(now: DateTime(2026, 12, 10));

      expect(events, hasLength(4));
      expect(events.first.ownerId, isNull);
      expect(events.first.createdAt, isNull);
    });

    test('toMap writes Firestore types and leaves out the ID', () {
      final event = sampleEvents(now: DateTime(2026, 12, 10)).first;
      final map = event.toMap();

      expect(map.containsKey('id'), isFalse);
      expect(map['startAt'], isA<Timestamp>());
      expect((map['startAt'] as Timestamp).toDate(), event.startAt);
      expect(map['category'], 'academic');
      expect(map['createdAt'], isNull);
    });

    test('copyWith changes only the given fields', () {
      final event = Event.fromMap('event-1', validEventMap());
      final edited = event.copyWith(
        title: 'Exam Prep Workshop',
        category: EventCategory.clubs,
      );

      expect(edited.title, 'Exam Prep Workshop');
      expect(edited.category, EventCategory.clubs);
      expect(edited.id, event.id);
      expect(edited.ownerId, event.ownerId);
      expect(edited.startAt, event.startAt);
      expect(edited.description, event.description);
      expect(edited.createdAt, event.createdAt);
      expect(edited.imageUrl, event.imageUrl);
    });
  });

  group('Event.imageUrl', () {
    const poster = 'https://images.example.com/posters/chess.png?w=1200';

    test('documents without imageUrl load with no poster', () {
      final event = Event.fromMap('event-1', validEventMap());

      expect(validEventMap().containsKey('imageUrl'), isFalse);
      expect(event.imageUrl, isNull);
    });

    test('reads, writes and round-trips a poster', () {
      final event = Event.fromMap(
        'event-1',
        validEventMap()..['imageUrl'] = poster,
      );

      expect(event.imageUrl, poster);
      expect(event.toMap()['imageUrl'], poster);
      expect(Event.fromMap('event-1', event.toMap()).imageUrl, poster);
    });

    test(
      'toMap writes null when there is no poster, so an edit removes it',
      () {
        final event = Event.fromMap('event-1', validEventMap());

        expect(event.toMap(), containsPair('imageUrl', null));
      },
    );

    test('an invalid stored address is read as no poster, not an error', () {
      for (final value in <Object?>[
        null,
        '',
        '   ',
        7,
        'http://example.com/a.png',
        'javascript:alert(1)',
        'https://',
        'https://example.com/a b.png',
        'https://example.com/${'a' * 2029}',
      ]) {
        final event = Event.fromMap(
          'event-1',
          validEventMap()..['imageUrl'] = value,
        );
        expect(event.imageUrl, isNull, reason: '$value');
        expect(event.title, 'Study Skills Workshop');
      }
    });

    test('keeps the older imagePathOrUrl field unchanged', () {
      final event = Event.fromMap(
        'event-1',
        validEventMap()..['imagePathOrUrl'] = 'assets/old.png',
      );

      expect(event.imageUrl, isNull);
      expect(event.toMap()['imagePathOrUrl'], 'assets/old.png');
      expect(event.copyWith(imageUrl: poster).imagePathOrUrl, 'assets/old.png');
    });

    test('copyWith sets, trims, keeps and removes the poster', () {
      final event = Event.fromMap('event-1', validEventMap());

      final withPoster = event.copyWith(imageUrl: '  $poster ');
      expect(withPoster.imageUrl, poster);
      expect(withPoster.copyWith(title: 'Renamed').imageUrl, poster);
      expect(withPoster.copyWith(imageUrl: '').imageUrl, isNull);
    });

    test('imageUrlProblem accepts empty and https addresses only', () {
      expect(Event.imageUrlProblem(null), isNull);
      expect(Event.imageUrlProblem(''), isNull);
      expect(Event.imageUrlProblem('   '), isNull);
      expect(Event.imageUrlProblem(poster), isNull);
      expect(Event.imageUrlProblem(' $poster '), isNull);
      expect(
        Event.imageUrlProblem('https://example.com/${'a' * 2028}'),
        isNull,
      );

      for (final bad in [
        'http://example.com/a.png',
        'example.com/a.png',
        'ftp://example.com/a.png',
        'https://',
        'https:///a.png',
        'https://example.com/a b.png',
      ]) {
        expect(
          Event.imageUrlProblem(bad),
          'Image URL must be a web address starting with https://.',
          reason: bad,
        );
      }
      expect(
        Event.imageUrlProblem('https://example.com/${'a' * 2029}'),
        'Image URL must be at most 2048 characters.',
      );
    });
  });
}
