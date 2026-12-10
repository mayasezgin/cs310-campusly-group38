import 'package:campusly/models/menu.dart';
import 'package:campusly/repositories/menu_repository.dart';

/// In-memory [MenuRepository] for tests, so they don't need Firebase.
class FakeMenuRepository implements MenuRepository {
  FakeMenuRepository([Iterable<Menu> menus = const []]) : _menus = [...menus];

  final List<Menu> _menus;

  /// When set, every stream and request fails with it.
  Object? error;

  /// The range of the latest [watchMenus] call.
  DateTime? lastFrom;
  DateTime? lastTo;
  int watchCount = 0;

  List<Menu> _inRange(DateTime? from, DateTime? to) =>
      _menus
          .where(
            (menu) =>
                (from == null || menu.id.compareTo(Menu.idFor(from)) >= 0) &&
                (to == null || menu.id.compareTo(Menu.idFor(to)) <= 0),
          )
          .toList()
        ..sort((a, b) => a.date.compareTo(b.date));

  @override
  Stream<List<Menu>> watchMenus({DateTime? from, DateTime? to}) async* {
    watchCount++;
    lastFrom = from;
    lastTo = to;
    if (error != null) throw error!;
    yield _inRange(from, to);
  }

  @override
  Future<Menu?> getMenuForDate(DateTime date) async {
    if (error != null) throw error!;
    final matches = _inRange(date, date);
    return matches.isEmpty ? null : matches.first;
  }

  @override
  Future<List<Menu>> getMenusInRange(DateTime from, DateTime to) async {
    if (error != null) throw error!;
    return _inRange(from, to);
  }
}
