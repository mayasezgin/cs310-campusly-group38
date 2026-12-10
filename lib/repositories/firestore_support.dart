import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import 'data_exception.dart';

/// Turns a Firestore error code into a message that can be shown to users.
String dataErrorMessage(String code) {
  switch (code) {
    case 'permission-denied':
      return 'You do not have permission to do this.';
    case 'unauthenticated':
      return 'Please log in again and try once more.';
    case 'not-found':
      return 'This item no longer exists.';
    case 'unavailable':
    case 'deadline-exceeded':
      return 'Cannot reach the server. Check your connection and try again.';
    case 'invalid-data':
      return 'This item has invalid data.';
    default:
      return 'Something went wrong. Please try again.';
  }
}

/// Converts any error into a [DataException].
DataException toDataException(Object error) {
  if (error is DataException) return error;
  if (error is FirebaseException) {
    return DataException(dataErrorMessage(error.code), code: error.code);
  }
  return DataException(dataErrorMessage('unknown'));
}

/// Runs a Firestore call and rethrows its failure as a [DataException].
Future<T> guardFirestore<T>(Future<T> Function() action) async {
  try {
    return await action();
  } on FirebaseException catch (e) {
    throw toDataException(e);
  }
}

/// Re-emits errors on [stream] as [DataException]s.
Stream<T> guardFirestoreStream<T>(Stream<T> stream) => stream.transform(
  StreamTransformer<T, T>.fromHandlers(
    handleError: (error, stackTrace, sink) =>
        sink.addError(toDataException(error), stackTrace),
  ),
);

/// Parses query results with [parse], leaving out documents that break the
/// data contract.
///
/// Each document left out is logged with its path and the reason, so one
/// malformed document neither crashes the app nor hides every other one.
List<T> parseDocuments<T>(
  String collection,
  Iterable<(String, Map<String, dynamic>)> docs,
  T Function(String id, Map<String, dynamic> data) parse,
) {
  final results = <T>[];
  for (final (id, data) in docs) {
    try {
      results.add(parse(id, data));
    } on FormatException catch (e) {
      debugPrint('Skipped malformed document $collection/$id: ${e.message}');
    }
  }
  return results;
}

/// Parses a single document, reporting a malformed one as a [DataException]
/// with code `invalid-data`. Returns null if the document doesn't exist.
T? parseDocument<T>(
  DocumentSnapshot<Map<String, dynamic>> doc,
  T Function(String id, Map<String, dynamic> data) parse,
) {
  final data = doc.data();
  if (data == null) return null;
  try {
    return parse(doc.id, data);
  } on FormatException catch (e) {
    debugPrint('Malformed document ${doc.reference.path}: ${e.message}');
    throw DataException(dataErrorMessage('invalid-data'), code: 'invalid-data');
  }
}
