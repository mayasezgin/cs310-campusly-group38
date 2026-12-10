import 'package:campusly/models/event.dart';
import 'package:campusly/repositories/data_exception.dart';
import 'package:campusly/repositories/firestore_support.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_test/flutter_test.dart';

import 'event_model_test.dart' show validEventMap;

FirebaseException firestoreError(String code) =>
    FirebaseException(plugin: 'cloud_firestore', code: code);

void main() {
  test('parseDocuments skips malformed documents and keeps the rest', () {
    final events = parseDocuments('events', [
      ('good-1', validEventMap()),
      ('no-title', validEventMap()..remove('title')),
      ('bad-category', validEventMap()..['category'] = 'concert'),
      ('good-2', validEventMap()..['title'] = 'Game Night'),
    ], Event.fromMap);

    expect(events.map((e) => e.id), ['good-1', 'good-2']);
  });

  group('toDataException', () {
    test('turns Firestore codes into readable messages', () {
      final denied = toDataException(firestoreError('permission-denied'));
      final offline = toDataException(firestoreError('unavailable'));

      expect(denied.code, 'permission-denied');
      expect(denied.message, 'You do not have permission to do this.');
      expect(offline.message, contains('Check your connection'));
    });

    test('uses a generic message for unknown errors', () {
      expect(
        toDataException(firestoreError('internal')).message,
        'Something went wrong. Please try again.',
      );
      expect(
        toDataException(StateError('boom')).message,
        'Something went wrong. Please try again.',
      );
    });

    test('passes DataExceptions through', () {
      const error = DataException('Already readable.');
      expect(toDataException(error), same(error));
    });
  });

  test('guardFirestore rethrows Firestore failures as DataExceptions', () {
    expect(
      guardFirestore<void>(() async => throw firestoreError('not-found')),
      throwsA(isA<DataException>().having((e) => e.code, 'code', 'not-found')),
    );
  });

  test('guardFirestoreStream re-emits errors as DataExceptions', () {
    expect(
      guardFirestoreStream(
        Stream<int>.error(firestoreError('permission-denied')),
      ),
      emitsError(
        isA<DataException>().having((e) => e.code, 'code', 'permission-denied'),
      ),
    );
  });
}
