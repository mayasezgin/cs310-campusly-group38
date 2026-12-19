import 'package:campusly/data/sample_menus.dart';
import 'package:campusly/models/menu.dart';
import 'package:campusly/repositories/data_exception.dart';
import 'package:campusly/state/menu_provider.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes/fake_menu_repository.dart';

Menu menuOn(DateTime date) => Menu(
  date: date,
  lunch: const [MenuItem(name: 'Lentil soup', category: 'Soup')],
  dinner: const [],
);

Future<void> settle() => Future<void>.delayed(Duration.zero);

void main() {
  var now = DateTime(2026, 12, 10, 15, 30);

  setUp(() => now = DateTime(2026, 12, 10, 15, 30));

  MenuProvider createProvider(FakeMenuRepository repository) {
    final provider = MenuProvider(repository, clock: () => now);
    addTearDown(provider.dispose);
    return provider;
  }

  test('loads the menus for today and the next six days', () async {
    final repository = FakeMenuRepository([
      menuOn(DateTime(2026, 12, 9)),
      menuOn(DateTime(2026, 12, 12)),
      menuOn(DateTime(2026, 12, 10)),
      menuOn(DateTime(2026, 12, 17)),
    ]);
    final provider = createProvider(repository);

    expect(provider.isLoading, isTrue);
    await settle();

    expect(repository.lastFrom, DateTime(2026, 12, 10));
    expect(repository.lastTo, DateTime(2026, 12, 16));
    expect(provider.isLoading, isFalse);
    expect(provider.menus.map((m) => m.id), ['2026-12-10', '2026-12-12']);
    expect(provider.menuFor(DateTime(2026, 12, 12, 9))?.id, '2026-12-12');
    expect(provider.menuFor(DateTime(2026, 12, 11)), isNull);
  });

  test('watchRange reads other days without changing the week', () async {
    final repository = FakeMenuRepository([
      menuOn(DateTime(2026, 12, 10)),
      menuOn(DateTime(2026, 12, 18)),
      menuOn(DateTime(2026, 12, 25)),
    ]);
    final provider = createProvider(repository);
    await settle();

    final later = await provider
        .watchRange(DateTime(2026, 12, 17), DateTime(2026, 12, 23))
        .first;

    expect(later.map((m) => m.id), ['2026-12-18']);
    expect(repository.lastFrom, DateTime(2026, 12, 17));
    expect(repository.lastTo, DateTime(2026, 12, 23));
    // The live week, used by Home, is unchanged.
    expect(provider.menus.map((m) => m.id), ['2026-12-10']);
  });

  test('watchRange reports failures on the stream', () async {
    final repository = FakeMenuRepository()
      ..error = const DataException('No internet connection.');
    final provider = createProvider(repository);
    await settle();

    expect(
      provider.watchRange(DateTime(2026, 12, 17), DateTime(2026, 12, 23)),
      emitsError(isA<DataException>()),
    );
  });

  test('works with the existing sample menus', () async {
    final provider = createProvider(FakeMenuRepository(sampleMenus(now: now)));
    await settle();

    expect(provider.menus, hasLength(3));
    expect(provider.menuFor(now)!.lunch, isNotEmpty);
  });

  test('reports an empty state when no menu is published', () async {
    final provider = createProvider(FakeMenuRepository());
    await settle();

    expect(provider.isEmpty, isTrue);
    expect(provider.hasError, isFalse);
  });

  test('shows a readable error and retries from the current day', () async {
    final repository = FakeMenuRepository([menuOn(DateTime(2026, 12, 11))])
      ..error = const DataException('You do not have permission to do this.');
    final provider = createProvider(repository);
    await settle();

    expect(provider.hasError, isTrue);
    expect(provider.errorMessage, 'You do not have permission to do this.');
    expect(provider.isEmpty, isFalse);

    repository.error = null;
    now = DateTime(2026, 12, 11, 8);
    provider.retry();
    expect(provider.isLoading, isTrue);
    await settle();

    expect(repository.watchCount, 2);
    expect(repository.lastFrom, DateTime(2026, 12, 11));
    expect(provider.hasError, isFalse);
    expect(provider.menus.single.id, '2026-12-11');
  });
}
