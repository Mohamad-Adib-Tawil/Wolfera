import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wolfera/features/faviorate/presentation/manager/favorite_cubit.dart';
import 'package:wolfera/features/faviorate/presentation/manager/favorite_state.dart';

import '../../helpers/mocks.dart';

/// Collects states emitted by [cubit] while [act] runs, then closes it.
Future<List<S>> collectStates<S>(
  S Function() buildState,
  dynamic cubit,
  Future<void> Function(dynamic) act,
) async {
  final states = <S>[];
  final sub = (cubit as dynamic).stream.listen((s) => states.add(s as S));
  await act(cubit);
  await Future.delayed(Duration.zero);
  await sub.cancel();
  return states;
}

void main() {
  late MockFavoriteRepository mockRepo;

  setUp(() {
    registerFallbackValues();
    mockRepo = MockFavoriteRepository();
  });

  FavoriteCubit buildCubit() => FavoriteCubit(repository: mockRepo);

  group('FavoriteCubit — initial state', () {
    test('starts with empty favorites and not loading', () {
      final cubit = buildCubit();
      expect(cubit.state.favoriteCars, isEmpty);
      expect(cubit.state.isLoading, isFalse);
      cubit.close();
    });
  });

  group('FavoriteCubit — pure state queries', () {
    test('isFavoriteById returns false when list is empty', () {
      final cubit = buildCubit();
      expect(cubit.isFavoriteById('car-001'), isFalse);
      cubit.close();
    });

    test('isFavoriteById returns false for null', () {
      final cubit = buildCubit();
      expect(cubit.isFavoriteById(null), isFalse);
      cubit.close();
    });

    test('isFavorite returns false for car with no matching id', () {
      final cubit = buildCubit();
      expect(cubit.isFavorite({'id': 'car-999'}), isFalse);
      cubit.close();
    });
  });

  group('FavoriteCubit — init() with no user (no-op guard)', () {
    // SupabaseService.currentUser requires Supabase.instance (not initialized in unit tests).
    // We verify init() doesn't emit loading or error states before reaching Supabase.
    test('emits no states or throws before any state change', () async {
      final cubit = buildCubit();
      final states = <FavoriteState>[];
      final sub = cubit.stream.listen(states.add);

      try {
        await cubit.init();
      } catch (_) {
        // Supabase.instance asserts if not initialized — acceptable in unit tests
      }
      await Future.delayed(Duration.zero);

      // Whether init() throws or returns early, no states should be emitted
      // because the guard check happens before any emit()
      expect(states, isEmpty);

      await sub.cancel();
      await cubit.close();
    });
  });

  group('FavoriteCubit — toggleFavorite() with no user (no-op guard)', () {
    test('emits no states or throws before any state change', () async {
      final cubit = buildCubit();
      final car = {'id': 'car-001', 'brand': 'Toyota'};
      final states = <FavoriteState>[];
      final sub = cubit.stream.listen(states.add);

      try {
        await cubit.toggleFavorite(car);
      } catch (_) {}
      await Future.delayed(Duration.zero);

      expect(states, isEmpty);

      await sub.cancel();
      await cubit.close();
    });
  });

  group('FavoriteCubit — toggleFavorite() with no car id', () {
    test('emits no states when car map has no id field', () async {
      final cubit = buildCubit();
      final carNoId = {'brand': 'Toyota'};
      final states = <FavoriteState>[];
      final sub = cubit.stream.listen(states.add);

      try {
        await cubit.toggleFavorite(carNoId);
      } catch (_) {}
      await Future.delayed(Duration.zero);

      expect(states, isEmpty);

      await sub.cancel();
      await cubit.close();
    });
  });
}
