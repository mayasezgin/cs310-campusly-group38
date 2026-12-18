import 'package:campusly/models/showcase.dart';
import 'package:cloud_firestore/cloud_firestore.dart' show Timestamp;
import 'package:flutter_test/flutter_test.dart';

/// A showcase document as FirestoreShowcaseRepository stores it.
Map<String, dynamic> validShowcaseMap() => {
  'title': 'Campus Navigation App',
  'description': 'Finds the shortest route between buildings.',
  'tags': ['Flutter', 'Maps'],
  'projectUrl': 'https://github.com/example/campus-nav',
  'imageUrl': null,
  'authorId': 'student-a',
  'authorName': 'Ada Yilmaz',
  'createdAt': Timestamp.fromDate(DateTime.utc(2026, 12, 1, 10)),
  'updatedAt': Timestamp.fromDate(DateTime.utc(2026, 12, 2, 10)),
};

Showcase validShowcase() => Showcase.fromMap('show-1', validShowcaseMap());

void main() {
  group('Showcase.fromMap', () {
    test('reads every field', () {
      final showcase = validShowcase();

      expect(showcase.id, 'show-1');
      expect(showcase.title, 'Campus Navigation App');
      expect(showcase.tags, ['Flutter', 'Maps']);
      expect(showcase.projectUrl, 'https://github.com/example/campus-nav');
      expect(showcase.imageUrl, isNull);
      expect(showcase.authorId, 'student-a');
      expect(showcase.authorName, 'Ada Yilmaz');
      expect(showcase.createdAt, DateTime.utc(2026, 12, 1, 10).toLocal());
      expect(showcase.updatedAt, DateTime.utc(2026, 12, 2, 10).toLocal());
    });

    test('reads missing or empty links and pending timestamps as null', () {
      final showcase = Showcase.fromMap(
        'show-1',
        validShowcaseMap()
          ..remove('imageUrl')
          ..['projectUrl'] = '  '
          ..['createdAt'] = null,
      );

      expect(showcase.projectUrl, isNull);
      expect(showcase.imageUrl, isNull);
      expect(showcase.createdAt, isNull);
    });

    test('names the field of a malformed document', () {
      void expectBroken(Map<String, dynamic> map, String field) => expect(
        () => Showcase.fromMap('bad', map),
        throwsA(
          isA<FormatException>().having(
            (e) => e.message,
            'message',
            contains(field),
          ),
        ),
      );

      expectBroken(validShowcaseMap()..remove('title'), 'title');
      expectBroken(validShowcaseMap()..['description'] = ' ', 'description');
      expectBroken(validShowcaseMap()..['tags'] = 'Flutter', 'tags');
      expectBroken(validShowcaseMap()..['tags'] = ['Flutter', 3], 'tags');
      expectBroken(validShowcaseMap()..['authorId'] = '', 'authorId');
      expectBroken(validShowcaseMap()..['projectUrl'] = 42, 'projectUrl');
      expectBroken(
        validShowcaseMap()..['createdAt'] = 'yesterday',
        'createdAt',
      );
    });

    test('round-trips through toMap', () {
      final showcase = validShowcase();
      final copy = Showcase.fromMap(showcase.id, showcase.toMap());

      expect(copy.toMap(), showcase.toMap());
    });
  });

  group('Showcase input', () {
    test('normalized trims text, cleans tags and drops empty links', () {
      final showcase = validShowcase()
          .copyWith(
            title: '  Campus Nav  ',
            description: ' Routes. ',
            tags: [' Flutter ', 'flutter', '', 'Maps'],
            projectUrl: '',
            imageUrl: '  https://example.com/cover.png ',
          )
          .normalized();

      expect(showcase.title, 'Campus Nav');
      expect(showcase.description, 'Routes.');
      expect(showcase.tags, ['Flutter', 'Maps']);
      expect(showcase.projectUrl, isNull);
      expect(showcase.imageUrl, 'https://example.com/cover.png');
    });

    test('validate accepts a valid showcase', () {
      expect(validShowcase().validate(), isNull);
      expect(
        validShowcase()
            .copyWith(tags: [], projectUrl: '')
            .normalized()
            .validate(),
        isNull,
      );
    });

    test('validate reports the limits shared with the security rules', () {
      String? problem(Showcase Function(Showcase) change) =>
          change(validShowcase()).normalized().validate();

      expect(problem((s) => s.copyWith(title: ' ')), 'Title is required.');
      expect(
        problem((s) => s.copyWith(title: 'x' * (Showcase.titleMaxLength + 1))),
        'Title must be at most 80 characters.',
      );
      expect(
        problem(
          (s) => s.copyWith(
            description: 'x' * (Showcase.descriptionMaxLength + 1),
          ),
        ),
        'Description must be at most 1000 characters.',
      );
      expect(
        problem((s) => s.copyWith(tags: ['a', 'b', 'c', 'd', 'e', 'f'])),
        'Add at most 5 tags.',
      );
      expect(
        problem((s) => s.copyWith(tags: ['x' * (Showcase.tagMaxLength + 1)])),
        'Each tags entry must be at most 24 characters.',
      );
      expect(
        problem((s) => s.copyWith(projectUrl: 'javascript:alert(1)')),
        contains('Project link must be a web address'),
      );
      expect(
        problem((s) => s.copyWith(imageUrl: 'ftp://example.com/a.png')),
        contains('Image link must be a web address'),
      );
    });

    test('isOwnedBy checks the author', () {
      expect(validShowcase().isOwnedBy('student-a'), isTrue);
      expect(validShowcase().isOwnedBy('student-b'), isFalse);
      expect(validShowcase().isOwnedBy(null), isFalse);
    });
  });
}
