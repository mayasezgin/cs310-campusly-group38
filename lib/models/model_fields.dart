import 'package:cloud_firestore/cloud_firestore.dart' show Timestamp;

// Typed field readers and input clean-up shared by the Community models
// (Showcase, Collaboration, CollaborationRequest).
//
// Each reader throws a [FormatException] naming the field when it is missing
// or has the wrong type, so a malformed document is reported (and skipped by
// parseDocuments) instead of being filled with made-up values.

String readText(
  Map<String, dynamic> map,
  String field, {
  bool allowEmpty = false,
}) {
  final value = map[field];
  if (value is! String) {
    throw FormatException('Field "$field" must be a string, got $value.');
  }
  if (!allowEmpty && value.trim().isEmpty) {
    throw FormatException('Field "$field" must not be empty.');
  }
  return value;
}

/// Reads an optional string. Empty strings are read as null.
String? readOptionalText(Map<String, dynamic> map, String field) {
  final value = map[field];
  if (value == null) return null;
  if (value is! String) {
    throw FormatException('Field "$field" must be a string or null.');
  }
  return value.trim().isEmpty ? null : value;
}

List<String> readTextList(Map<String, dynamic> map, String field) {
  final value = map[field];
  if (value is! List) {
    throw FormatException('Field "$field" must be a list, got $value.');
  }
  for (final item in value) {
    if (item is! String) {
      throw FormatException('Field "$field" must only contain strings.');
    }
  }
  return List.unmodifiable(value.cast<String>());
}

int readInt(Map<String, dynamic> map, String field) {
  final value = map[field];
  if (value is! int) {
    throw FormatException('Field "$field" must be an integer, got $value.');
  }
  return value;
}

/// Reads a timestamp set by the server. Null while a write that uses
/// `FieldValue.serverTimestamp()` is still pending on this device.
DateTime? readOptionalDate(Map<String, dynamic> map, String field) {
  final value = map[field];
  if (value == null) return null;
  if (value is Timestamp) return value.toDate();
  if (value is DateTime) return value.toLocal();
  throw FormatException('Field "$field" must be a timestamp, got $value.');
}

/// Reads an enum stored by its [Enum.name], for example `"open"`.
T readEnum<T extends Enum>(
  Map<String, dynamic> map,
  String field,
  List<T> values,
) {
  final value = map[field];
  for (final item in values) {
    if (item.name == value) return item;
  }
  throw FormatException('Field "$field" has unknown value $value.');
}

Timestamp? timestampOrNull(DateTime? date) =>
    date == null ? null : Timestamp.fromDate(date);

/// Trims [values], drops empty ones and repeats (ignoring case), and keeps
/// the original order. Used for tags and skills.
List<String> cleanTextList(Iterable<String> values) {
  final seen = <String>{};
  final cleaned = <String>[];
  for (final value in values) {
    final trimmed = value.trim();
    if (trimmed.isEmpty || !seen.add(trimmed.toLowerCase())) continue;
    cleaned.add(trimmed);
  }
  return List.unmodifiable(cleaned);
}

/// Trims [value] and turns an empty string into null.
String? cleanOptionalText(String? value) {
  final trimmed = value?.trim();
  return trimmed == null || trimmed.isEmpty ? null : trimmed;
}

final _webLink = RegExp(r'^https?://\S+$');

/// The first problem with a required text field, or null. The limits match
/// firestore.rules.
String? textProblem(String value, String label, int maxLength) {
  if (value.trim().isEmpty) return '$label is required.';
  if (value.length > maxLength) {
    return '$label must be at most $maxLength characters.';
  }
  return null;
}

/// The first problem with a list of short texts (tags or skills), or null.
String? textListProblem(
  List<String> values,
  String label, {
  required int maxItems,
  required int maxLength,
}) {
  if (values.length > maxItems) {
    return 'Add at most $maxItems ${label.toLowerCase()}.';
  }
  for (final value in values) {
    if (value.trim().isEmpty) return '$label must not be empty.';
    if (value.length > maxLength) {
      return 'Each ${label.toLowerCase()} entry must be at most $maxLength '
          'characters.';
    }
  }
  return null;
}

/// The first problem with an optional web link, or null.
String? linkProblem(String? value, String label, {int maxLength = 2048}) {
  if (value == null) return null;
  if (value.length > maxLength || !_webLink.hasMatch(value)) {
    return '$label must be a web address starting with http:// or https://.';
  }
  return null;
}
