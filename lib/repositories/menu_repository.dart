import '../models/menu.dart';

/// Reads cafeteria menus. Menus are published by staff in the Firebase
/// Console, so the app only reads them.
///
/// The app uses [FirestoreMenuRepository]; tests can pass an in-memory fake.
/// Failures are reported as [DataException]s.
abstract class MenuRepository {
  /// Menus ordered by date, in real time. [from] and [to] are inclusive
  /// calendar days; leave either out for an open-ended range.
  Stream<List<Menu>> watchMenus({DateTime? from, DateTime? to});

  /// The menu for the calendar day of [date], or null if none is published.
  Future<Menu?> getMenuForDate(DateTime date);

  /// Menus from [from] to [to] (inclusive calendar days), ordered by date.
  Future<List<Menu>> getMenusInRange(DateTime from, DateTime to);
}
