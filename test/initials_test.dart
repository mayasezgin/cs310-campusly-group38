import 'package:campusly/utils/initials.dart';
import 'package:campusly/widgets/initials_avatar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('initialsFor', () {
    test('uses the first letters of the first and last words', () {
      expect(initialsFor('Ada Yilmaz'), 'AY');
      expect(initialsFor('Ada Lovelace Byron'), 'AB');
      expect(initialsFor('robotics club'), 'RC');
    });

    test('handles one word, extra spaces and accented letters', () {
      expect(initialsFor('Cher'), 'C');
      expect(initialsFor('  Ada   Yilmaz  '), 'AY');
      expect(initialsFor('Émile Zola'), 'ÉZ');
      expect(initialsFor('ilker şahin'), 'IŞ');
    });

    test('returns nothing for a blank name', () {
      expect(initialsFor(''), '');
      expect(initialsFor('   '), '');
    });
  });

  testWidgets('the avatar shows initials, or an icon without a name', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Column(
          children: [
            InitialsAvatar(name: 'Ada Yilmaz'),
            InitialsAvatar(name: ''),
          ],
        ),
      ),
    );
    expect(find.text('AY'), findsOneWidget);
    expect(find.byIcon(Icons.person_outline), findsOneWidget);
  });
}
