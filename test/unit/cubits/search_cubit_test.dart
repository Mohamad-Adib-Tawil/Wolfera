import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wolfera/common/models/paginated_result.dart';
import 'package:wolfera/features/app/domin/repositories/prefs_repository.dart';
import 'package:wolfera/features/search_and_filteration/presentation/manager/search_cubit/search_cubit.dart';

import '../../helpers/mocks.dart';

void main() {
  late MockSearchFilterService mockSearchService;
  late MockPrefsRepository mockPrefsRepo;

  setUp(() {
    registerFallbackValues();
    mockSearchService = MockSearchFilterService();
    mockPrefsRepo = MockPrefsRepository();

    // Register PrefsRepository mock in GetIt (SearchCubit reads it in constructor)
    if (GetIt.I.isRegistered<PrefsRepository>()) {
      GetIt.I.unregister<PrefsRepository>();
    }
    GetIt.I.registerSingleton<PrefsRepository>(mockPrefsRepo);

    // Default prefs stubs
    when(() => mockPrefsRepo.isWorldwide).thenReturn(true);
    when(() => mockPrefsRepo.selectedCountryCode).thenReturn(null);
    when(() => mockPrefsRepo.selectedRegionOrCity).thenReturn(null);
    when(() => mockPrefsRepo.setWorldwide(any())).thenAnswer((_) async => true);
    when(() => mockPrefsRepo.setSelectedCountryCode(any()))
        .thenAnswer((_) async => true);
    when(() => mockPrefsRepo.setSelectedRegionOrCity(any()))
        .thenAnswer((_) async => true);

    // Default stub: searchCars returns an empty first page.
    when(() => mockSearchService.searchCars(
          query: any(named: 'query'),
          filters: any(named: 'filters'),
          offset: any(named: 'offset'),
          pageSize: any(named: 'pageSize'),
        )).thenAnswer(
      (_) async => const PaginatedResult<Map<String, dynamic>>(
        items: [],
        nextOffset: 0,
        hasMore: false,
      ),
    );
  });

  tearDown(() async {
    if (GetIt.I.isRegistered<PrefsRepository>()) {
      GetIt.I.unregister<PrefsRepository>();
    }
  });

  SearchCubit buildCubit() => SearchCubit(mockSearchService);

  group('SearchCubit — initial state', () {
    test('starts with worldwide mode and empty results', () async {
      final cubit = buildCubit();
      expect(cubit.state.searchResults, isEmpty);
      expect(cubit.state.isSearching, isFalse);
      expect(cubit.state.isWorldwide, isTrue);
      await cubit.close();
    });

    test('searchQuery is empty in initial state', () async {
      final cubit = buildCubit();
      expect(cubit.state.searchQuery,
          isEmpty); // synchronous — safe to check immediately
      await cubit.close();
    });
  });

  group('SearchCubit — selectListingType', () {
    test('emits state with selectedListingType = rent', () async {
      final cubit = buildCubit();
      await Future.delayed(
          Duration.zero); // let constructor-triggered search settle

      final states = <SearchState>[];
      final sub = cubit.stream.listen(states.add);

      cubit.selectListingType('rent');
      await Future.delayed(const Duration(milliseconds: 10));

      // At minimum one emit with the updated listing type
      final withListingType =
          states.where((s) => s.selectedListingType == 'rent');
      expect(withListingType, isNotEmpty);

      await sub.cancel();
      await cubit.close();
    });

    test('selectListingType null clears the filter', () async {
      final cubit = buildCubit();
      await Future.delayed(Duration.zero);

      cubit.selectListingType('rent');
      await Future.delayed(const Duration(milliseconds: 10));
      cubit.selectListingType(null);
      await Future.delayed(const Duration(milliseconds: 10));

      expect(cubit.state.selectedListingType, isNull);
      await cubit.close();
    });
  });

  group('SearchCubit — resetAllFilters', () {
    test('clears all active filters', () async {
      final cubit = buildCubit();
      await Future.delayed(Duration.zero);

      cubit.selectListingType('rent');
      await Future.delayed(const Duration(milliseconds: 10));
      cubit.resetAllFilters();
      await Future.delayed(const Duration(milliseconds: 10));

      expect(cubit.state.selectedListingType, isNull);
      expect(cubit.state.selectedCarMakersFilter, isEmpty);
      expect(cubit.state.seletedColors, isEmpty);
      await cubit.close();
    });
  });

  group('SearchCubit — setWorldwide', () {
    test('sets isWorldwide to false and updates prefs', () async {
      final cubit = buildCubit();
      await Future.delayed(Duration.zero);

      cubit.setWorldwide(false);
      await Future.delayed(const Duration(milliseconds: 10));

      expect(cubit.state.isWorldwide, isFalse);
      verify(() => mockPrefsRepo.setWorldwide(false))
          .called(greaterThanOrEqualTo(1));
      await cubit.close();
    });
  });

  group('SearchCubit — filter count', () {
    test('getActiveFilterCount returns 0 for initial state', () async {
      final cubit = buildCubit();
      expect(cubit.getActiveFilterCount(), 0); // synchronous
      await cubit.close();
    });
  });

  group('SearchCubit — pagination', () {
    test('loads the first page and exposes the next offset', () async {
      final cubit = buildCubit();
      when(() => mockSearchService.searchCars(
            query: '',
            filters: any(named: 'filters'),
            offset: 0,
            pageSize: SearchCubit.pageSize,
          )).thenAnswer(
        (_) async => const PaginatedResult(
          items: [
            {'id': '1'},
            {'id': '2'},
          ],
          nextOffset: 2,
          hasMore: true,
        ),
      );

      await cubit.searchCars();

      expect(cubit.state.searchResults.map((car) => car['id']), ['1', '2']);
      expect(cubit.state.nextOffset, 2);
      expect(cubit.state.hasMore, isTrue);
      await cubit.close();
    });

    test('merges the next page without duplicate ids', () async {
      final cubit = buildCubit();
      when(() => mockSearchService.searchCars(
            query: '',
            filters: any(named: 'filters'),
            offset: 0,
            pageSize: SearchCubit.pageSize,
          )).thenAnswer(
        (_) async => const PaginatedResult(
          items: [
            {'id': '1'},
            {'id': '2'},
          ],
          nextOffset: 2,
          hasMore: true,
        ),
      );
      when(() => mockSearchService.searchCars(
            query: '',
            filters: any(named: 'filters'),
            offset: 2,
            pageSize: SearchCubit.pageSize,
          )).thenAnswer(
        (_) async => const PaginatedResult(
          items: [
            {'id': '2'},
            {'id': '3'},
          ],
          nextOffset: 4,
          hasMore: false,
        ),
      );

      await cubit.searchCars();
      await cubit.loadMore();

      expect(
        cubit.state.searchResults.map((car) => car['id']),
        ['1', '2', '3'],
      );
      expect(cubit.state.hasMore, isFalse);
      await cubit.close();
    });

    test('keeps current data when loading more fails', () async {
      final cubit = buildCubit();
      when(() => mockSearchService.searchCars(
            query: '',
            filters: any(named: 'filters'),
            offset: 0,
            pageSize: SearchCubit.pageSize,
          )).thenAnswer(
        (_) async => const PaginatedResult(
          items: [
            {'id': '1'},
          ],
          nextOffset: 1,
          hasMore: true,
        ),
      );
      when(() => mockSearchService.searchCars(
            query: '',
            filters: any(named: 'filters'),
            offset: 1,
            pageSize: SearchCubit.pageSize,
          )).thenThrow(Exception('offline'));

      await cubit.searchCars();
      await cubit.loadMore();

      expect(cubit.state.searchResults.single['id'], '1');
      expect(cubit.state.loadMoreError, contains('offline'));
      expect(cubit.state.isLoadingMore, isFalse);
      await cubit.close();
    });

    test('coalesces concurrent load-more requests', () async {
      final cubit = buildCubit();
      when(() => mockSearchService.searchCars(
            query: '',
            filters: any(named: 'filters'),
            offset: 0,
            pageSize: SearchCubit.pageSize,
          )).thenAnswer(
        (_) async => const PaginatedResult(
          items: [
            {'id': '1'},
          ],
          nextOffset: 1,
          hasMore: true,
        ),
      );
      final nextPage = Completer<PaginatedResult<Map<String, dynamic>>>();
      when(() => mockSearchService.searchCars(
            query: '',
            filters: any(named: 'filters'),
            offset: 1,
            pageSize: SearchCubit.pageSize,
          )).thenAnswer((_) => nextPage.future);

      await cubit.searchCars();
      final firstRequest = cubit.loadMore();
      final duplicateRequest = cubit.loadMore();
      nextPage.complete(
        const PaginatedResult(
          items: [
            {'id': '2'},
          ],
          nextOffset: 2,
          hasMore: false,
        ),
      );
      await Future.wait([firstRequest, duplicateRequest]);

      verify(() => mockSearchService.searchCars(
            query: '',
            filters: any(named: 'filters'),
            offset: 1,
            pageSize: SearchCubit.pageSize,
          )).called(1);
      await cubit.close();
    });

    test('does not request another page after end-of-list', () async {
      final cubit = buildCubit();
      await cubit.searchCars();
      await cubit.loadMore();
      await cubit.loadMore();

      verify(() => mockSearchService.searchCars(
            query: '',
            filters: any(named: 'filters'),
            offset: any(named: 'offset'),
            pageSize: SearchCubit.pageSize,
          )).called(1);
      await cubit.close();
    });
  });
}
