import 'package:cloud_firestore/cloud_firestore.dart' show Timestamp;

/// One dish on a cafeteria menu, stored as a map inside a menu document.
class MenuItem {
  const MenuItem({required this.name, required this.category});

  /// Throws a [FormatException] when `name` or `category` is missing or not
  /// a non-empty string.
  factory MenuItem.fromMap(Map<String, dynamic> map) => MenuItem(
    name: _readText(map, 'name'),
    category: _readText(map, 'category'),
  );

  final String name;
  final String category;

  Map<String, dynamic> toMap() => {'name': name, 'category': category};

  static String _readText(Map<String, dynamic> map, String field) {
    final value = map[field];
    if (value is! String || value.trim().isEmpty) {
      throw FormatException('Field "$field" must be a non-empty string.');
    }
    return value;
  }
}

/// The cafeteria menu for one day, stored in the `menus` collection.
///
/// The document ID is the day formatted as `yyyy-MM-dd` (see [idFor]).
class Menu {
  Menu({
    required this.date,
    required List<MenuItem> lunch,
    required List<MenuItem> dinner,
  }) : lunch = List.unmodifiable(lunch),
       dinner = List.unmodifiable(dinner);

  /// Reads a menu from a Firestore document.
  ///
  /// The calendar day comes from the document ID rather than the `date`
  /// timestamp, so the menu shows on the right day whatever time of day or
  /// time zone the timestamp was entered with. The `date` field must still be
  /// a timestamp, because the data contract requires it.
  ///
  /// Throws a [FormatException] naming the problem when the ID is not a valid
  /// `yyyy-MM-dd` date or a field is missing or malformed.
  factory Menu.fromMap(String id, Map<String, dynamic> map) {
    final day = dateFromId(id);
    if (day == null) {
      throw FormatException('Menu ID "$id" is not a yyyy-MM-dd date.');
    }
    final date = map['date'];
    if (date is! Timestamp && date is! DateTime) {
      throw FormatException('Field "date" must be a timestamp, got $date.');
    }
    return Menu(
      date: day,
      lunch: _readItems(map, 'lunch'),
      dinner: _readItems(map, 'dinner'),
    );
  }

  final DateTime date;
  final List<MenuItem> lunch;
  final List<MenuItem> dinner;

  /// The Firestore document ID of this menu.
  String get id => idFor(date);

  /// Firestore fields. `date` is stored as local midnight of the menu's day.
  Map<String, dynamic> toMap() => {
    'date': Timestamp.fromDate(DateTime(date.year, date.month, date.day)),
    'lunch': [for (final item in lunch) item.toMap()],
    'dinner': [for (final item in dinner) item.toMap()],
  };

  /// The document ID for the menu of [date], for example `2026-12-14`.
  static String idFor(DateTime date) {
    String two(int value) => value.toString().padLeft(2, '0');
    return '${date.year.toString().padLeft(4, '0')}-'
        '${two(date.month)}-${two(date.day)}';
  }

  /// The local calendar day of a menu document ID, or null if [id] is not a
  /// valid `yyyy-MM-dd` date.
  static DateTime? dateFromId(String id) {
    final match = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(id);
    if (match == null) return null;
    final date = DateTime(
      int.parse(match[1]!),
      int.parse(match[2]!),
      int.parse(match[3]!),
    );
    // Rejects impossible days such as 2026-02-30, which DateTime rolls over.
    return idFor(date) == id ? date : null;
  }

  static List<MenuItem> _readItems(Map<String, dynamic> map, String field) {
    final value = map[field];
    if (value is! List) {
      throw FormatException('Field "$field" must be a list, got $value.');
    }
    final items = <MenuItem>[];
    for (var i = 0; i < value.length; i++) {
      final item = value[i];
      // Nested maps can arrive as Map<Object?, Object?> from the platform.
      if (item is! Map || item.keys.any((key) => key is! String)) {
        throw FormatException('Item $field[$i] must be a map, got $item.');
      }
      try {
        items.add(MenuItem.fromMap(Map<String, dynamic>.from(item)));
      } on FormatException catch (e) {
        throw FormatException('Item $field[$i]: ${e.message}');
      }
    }
    return items;
  }
}
