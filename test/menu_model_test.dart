import 'package:campusly/models/menu.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> validMenuMap() => {
  'date': Timestamp.fromDate(DateTime(2026, 12, 14)),
  'lunch': [
    {'name': 'Lentil soup', 'category': 'Soup'},
    {'name': 'Grilled chicken', 'category': 'Main'},
  ],
  'dinner': [
    {'name': 'Green salad', 'category': 'Salad'},
  ],
};

Matcher throwsFormatMentioning(String text) => throwsA(
  isA<FormatException>().having((e) => e.message, 'message', contains(text)),
);

void main() {
  group('Menu.fromMap', () {
    test('reads lunch and dinner items', () {
      final menu = Menu.fromMap('2026-12-14', validMenuMap());

      expect(menu.date, DateTime(2026, 12, 14));
      expect(menu.id, '2026-12-14');
      expect(menu.lunch.map((item) => item.name), [
        'Lentil soup',
        'Grilled chicken',
      ]);
      expect(menu.lunch.first.category, 'Soup');
      expect(menu.dinner.single.name, 'Green salad');
    });

    test('takes the day from the document ID, whatever the time of day', () {
      final map = validMenuMap()
        ..['date'] = Timestamp.fromDate(DateTime.utc(2026, 12, 14, 12));

      expect(Menu.fromMap('2026-12-14', map).date, DateTime(2026, 12, 14));
    });

    test('round-trips through toMap', () {
      final menu = Menu.fromMap('2026-12-14', validMenuMap());
      final map = menu.toMap();
      final copy = Menu.fromMap(menu.id, map);

      expect(map['date'], Timestamp.fromDate(DateTime(2026, 12, 14)));
      expect(copy.toMap(), map);
    });

    test('accepts days without lunch or dinner items', () {
      final map = validMenuMap()
        ..['lunch'] = []
        ..['dinner'] = [];

      final menu = Menu.fromMap('2026-12-14', map);

      expect(menu.lunch, isEmpty);
      expect(menu.dinner, isEmpty);
    });

    test('accepts items that arrive as untyped maps', () {
      final map = validMenuMap()
        ..['dinner'] = [
          <Object?, Object?>{'name': 'Rice pudding', 'category': 'Dessert'},
        ];

      expect(
        Menu.fromMap('2026-12-14', map).dinner.single.name,
        'Rice pudding',
      );
    });

    test('rejects document IDs that are not yyyy-MM-dd dates', () {
      for (final id in ['14-12-2026', '2026-12-4', '2026-02-30', 'today']) {
        expect(
          () => Menu.fromMap(id, validMenuMap()),
          throwsFormatMentioning(id),
          reason: id,
        );
      }
    });

    test('rejects a missing or malformed date field', () {
      expect(
        () => Menu.fromMap('2026-12-14', validMenuMap()..remove('date')),
        throwsFormatMentioning('date'),
      );
      expect(
        () =>
            Menu.fromMap('2026-12-14', validMenuMap()..['date'] = '2026-12-14'),
        throwsFormatMentioning('date'),
      );
    });

    test('rejects missing meal lists and malformed items', () {
      expect(
        () => Menu.fromMap('2026-12-14', validMenuMap()..remove('lunch')),
        throwsFormatMentioning('lunch'),
      );
      expect(
        () => Menu.fromMap('2026-12-14', validMenuMap()..['dinner'] = 'Soup'),
        throwsFormatMentioning('dinner'),
      );
      expect(
        () => Menu.fromMap(
          '2026-12-14',
          validMenuMap()..['lunch'] = ['Lentil soup'],
        ),
        throwsFormatMentioning('lunch[0]'),
      );
      expect(
        () => Menu.fromMap(
          '2026-12-14',
          validMenuMap()
            ..['lunch'] = [
              {'name': 'Lentil soup', 'category': 'Soup'},
              {'category': 'Main'},
            ],
        ),
        throwsFormatMentioning('lunch[1]: Field "name"'),
      );
    });
  });

  group('Menu', () {
    test('idFor pads months and days', () {
      expect(Menu.idFor(DateTime(2026, 3, 5, 18, 30)), '2026-03-05');
    });

    test('dateFromId parses valid IDs and rejects invalid ones', () {
      expect(Menu.dateFromId('2026-12-14'), DateTime(2026, 12, 14));
      expect(Menu.dateFromId('2026-13-01'), isNull);
      expect(Menu.dateFromId('2026-12-14x'), isNull);
    });

    test('keeps the original constructor working', () {
      final menu = Menu(
        date: DateTime(2026, 12, 14),
        lunch: const [MenuItem(name: 'Tomato soup', category: 'Soup')],
        dinner: const [],
      );

      expect(menu.lunch.single.name, 'Tomato soup');
      expect(
        () => menu.lunch.add(const MenuItem(name: 'x', category: 'y')),
        throwsUnsupportedError,
      );
    });
  });
}
