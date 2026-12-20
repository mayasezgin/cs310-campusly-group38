import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/menu.dart';
import '../repositories/data_exception.dart';
import '../repositories/menu_repository.dart';

/// Shared cafeteria menus, provided with Provider.
///
/// Listens in real time to the menus from today through the next [days] - 1
/// days, matching the week shown on the Menu screen.
class MenuProvider extends ChangeNotifier {
  MenuProvider(this._repository, {DateTime Function()? clock, this.days = 7})
    : _clock = clock ?? DateTime.now {
    _listen();
  }

  final MenuRepository _repository;
  final DateTime Function() _clock;

  /// How many days, starting today, are loaded.
  final int days;

  StreamSubscription<List<Menu>>? _subscription;

  List<Menu> _menus = const [];
  bool _isLoading = true;
  String? _errorMessage;

  /// Loaded menus ordered by date. Days without a published menu are absent.
  List<Menu> get menus => _menus;

  /// The loaded menu for the calendar day of [date], or null.
  Menu? menuFor(DateTime date) {
    for (final menu in _menus) {
      if (menu.date.year == date.year &&
          menu.date.month == date.month &&
          menu.date.day == date.day) {
        return menu;
      }
    }
    return null;
  }

  /// True until the first result (or error) arrives, and again after [retry].
  bool get isLoading => _isLoading;

  /// A readable message when loading failed, otherwise null.
  String? get errorMessage => _errorMessage;

  bool get hasError => _errorMessage != null;

  /// True when loading finished without an error and no menu is published.
  bool get isEmpty => !_isLoading && !hasError && _menus.isEmpty;

  /// Menus from [from] to [to] (inclusive calendar days), in real time.
  ///
  /// For days outside the loaded week, such as a later week picked on the
  /// Dining calendar. It uses the same date query as the week, and does not
  /// change [menus], so Home keeps showing today's menu. Failures arrive as
  /// [DataException]s on the stream.
  Stream<List<Menu>> watchRange(DateTime from, DateTime to) =>
      _repository.watchMenus(from: from, to: to);

  /// Starts listening again from the current day, for example after an
  /// error.
  void retry() {
    _listen();
    notifyListeners();
  }

  void _listen() {
    _subscription?.cancel();
    _isLoading = true;
    _errorMessage = null;
    final now = _clock();
    final today = DateTime(now.year, now.month, now.day);
    final lastDay = DateTime(today.year, today.month, today.day + days - 1);
    _subscription = _repository
        .watchMenus(from: today, to: lastDay)
        .listen(
          (menus) {
            _menus = List.unmodifiable(
              [...menus]..sort((a, b) => a.date.compareTo(b.date)),
            );
            _isLoading = false;
            _errorMessage = null;
            notifyListeners();
          },
          onError: (Object error) {
            _isLoading = false;
            _errorMessage = error is DataException
                ? error.message
                : 'Could not load the cafeteria menu. Please try again.';
            notifyListeners();
          },
        );
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
