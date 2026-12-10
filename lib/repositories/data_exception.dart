/// A failure while reading or writing app data, with a message that can be
/// shown to the user.
///
/// Repositories throw it (and emit it on their streams) instead of Firebase
/// errors, so screens and providers never depend on Firebase types.
class DataException implements Exception {
  const DataException(this.message, {this.code});

  final String message;

  /// The Firestore error code, such as `permission-denied`, when there is one.
  final String? code;

  @override
  String toString() => message;
}
