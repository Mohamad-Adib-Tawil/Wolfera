import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wolfera/features/app/domin/repositories/prefs_repository.dart';
import 'package:wolfera/features/search_and_filteration/presentation/manager/search_cubit/search_cubit.dart';
import 'package:wolfera/services/search_and_filters_service.dart';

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

    // Default stub: searchCars returns empty list
    when(() => mockSearchService.searchCars(
          query: any(named: 'query'),
          filters: any(named: 'filters'),
        )).thenAnswer((_) async => []);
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
      // Constructor triggers _loadAddressFromPrefs → async search — wait for it to settle
      await Future.delayed(const Duration(milliseconds: 50));
      expect(cubit.state.searchResults, isEmpty);
      expect(cubit.state.isSearching, isFalse);
      expect(cubit.state.isWorldwide, isTrue);
      await cubit.close();
    });

    test('searchQuery is empty in initial state', () async {
      final cubit = buildCubit();
      expect(cubit.state.searchQuery,
          isEmpty); // synchronous — safe to check immediately
      await Future.delayed(
          const Duration(milliseconds: 50)); // wait for constructor search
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
      await Future.delayed(
          const Duration(milliseconds: 50)); // wait for constructor search
      await cubit.close();
    });
  });
}
