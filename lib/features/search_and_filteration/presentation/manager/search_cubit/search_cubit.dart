import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';
import 'package:wolfera/core/utils/debouncer.dart';
import 'package:reactive_forms/reactive_forms.dart';
import 'package:wolfera/core/utils/nullable.dart';
import 'package:wolfera/services/search_and_filters_service.dart';
import 'package:wolfera/services/app_settings_service.dart';
import 'package:wolfera/core/constants/locations_data.dart';
import 'package:get_it/get_it.dart';
import 'package:wolfera/features/app/domin/repositories/prefs_repository.dart';

part 'search_state.dart';

@lazySingleton
class SearchCubit extends Cubit<SearchState> {
  static const pageSize = 12;

  final SearchFilterService _searchFilterService;
  final form = FormGroup({"searchCars": FormControl()});
  late StreamSubscription carsSearchStream;
  final Debounce debounce = Debounce();
  int _requestGeneration = 0;

  SearchCubit(
    this._searchFilterService,
  ) : super(SearchState.initial()) {
    _initStreams();
    _loadAddressFromPrefs();
  }

  @override
  Future<void> close() async {
    debounce.dispose();
    await carsSearchStream.cancel();
    return super.close();
  }

  void _initStreams() {
    carsSearchStream = form.control('searchCars').valueChanges.listen(
      (event) {
        final query = event?.toString() ?? '';
        onSearchQueryChanged(query);
      },
      onError: _handleError,
    );
  }

  void onSearchQueryChanged(String? query) {
    final normalizedQuery = query?.trim() ?? '';
    debounce.run(() {
      searchCars(normalizedQuery);
    });
  }

  Future<void> searchCars([String? query]) async {
    await _loadFirstPage(query: query, keepCurrentResults: false);
  }

  Future<void> refresh() async {
    await _loadFirstPage(
      query: state.searchQuery,
      keepCurrentResults: true,
    );
  }

  Future<void> _loadFirstPage({
    String? query,
    required bool keepCurrentResults,
  }) async {
    if (isClosed) return;
    final requestGeneration = ++_requestGeneration;
    final searchQuery = (query ?? state.searchQuery).trim();

    emit(state.copyWith(
      isSearching: !keepCurrentResults,
      isRefreshing: keepCurrentResults,
      isLoadingMore: false,
      hasMore: true,
      nextOffset: 0,
      searchQuery: searchQuery,
      searchResults: keepCurrentResults
          ? state.searchResults
          : const <Map<String, dynamic>>[],
      searchError: const Nullable.value(null),
      loadMoreError: const Nullable.value(null),
    ));

    try {
      await AppSettingsService.instance.initialize();
      final page = await _searchFilterService.searchCars(
        query: searchQuery,
        filters: state,
        offset: 0,
        pageSize: pageSize,
      );
      if (isClosed || requestGeneration != _requestGeneration) return;

      final results = _deduplicate(
        AppSettingsService.instance.filterCars(page.items),
      );
      emit(state.copyWith(
        isSearching: false,
        isRefreshing: false,
        searchResults: results,
        hasMore: page.hasMore,
        nextOffset: page.nextOffset,
        searchError: const Nullable.value(null),
      ));
    } catch (e) {
      if (isClosed || requestGeneration != _requestGeneration) return;
      emit(state.copyWith(
        isSearching: false,
        isRefreshing: false,
        searchError: Nullable.value(e.toString()),
      ));
    }
  }

  Future<void> loadMore() async {
    if (isClosed ||
        state.isSearching ||
        state.isRefreshing ||
        state.isLoadingMore ||
        !state.hasMore) {
      return;
    }

    final requestGeneration = _requestGeneration;
    emit(state.copyWith(
      isLoadingMore: true,
      loadMoreError: const Nullable.value(null),
    ));

    try {
      await AppSettingsService.instance.initialize();
      final page = await _searchFilterService.searchCars(
        query: state.searchQuery,
        filters: state,
        offset: state.nextOffset,
        pageSize: pageSize,
      );
      if (isClosed || requestGeneration != _requestGeneration) return;

      final merged = _deduplicate([
        ...state.searchResults,
        ...AppSettingsService.instance.filterCars(page.items),
      ]);
      emit(state.copyWith(
        isLoadingMore: false,
        searchResults: merged,
        hasMore: page.hasMore,
        nextOffset: page.nextOffset,
        loadMoreError: const Nullable.value(null),
      ));
    } catch (error) {
      if (isClosed || requestGeneration != _requestGeneration) return;
      emit(state.copyWith(
        isLoadingMore: false,
        loadMoreError: Nullable.value(error.toString()),
      ));
    }
  }

  Future<void> retryLoadMore() => loadMore();

  List<Map<String, dynamic>> _deduplicate(
    Iterable<Map<String, dynamic>> cars,
  ) {
    final byId = <String, Map<String, dynamic>>{};
    for (final car in cars) {
      final id = car['id']?.toString();
      if (id == null || id.isEmpty) continue;
      byId[id] = car;
    }
    return byId.values.toList(growable: false);
  }

  // Apply filter changes through the same debounce used by the text query so
  // a quick sequence of selections produces one network request.
  void _applyFiltersAndSearch() {
    debounce.run(() {
      unawaited(searchCars());
    });
  }

  // ===================== Address Filters =====================
  void _loadAddressFromPrefs() {
    try {
      final prefs = GetIt.I<PrefsRepository>();
      final isWw = prefs.isWorldwide;
      final code = prefs.selectedCountryCode;
      final region = prefs.selectedRegionOrCity;
      emit(state.copyWith(
        isWorldwide: isWw,
        selectedCountryCode: Nullable.value(isWw ? null : code),
        selectedRegionOrCity: Nullable.value(isWw ? null : region),
      ));
    } catch (_) {}
  }

  void setWorldwide(bool value) {
    // persist
    try {
      GetIt.I<PrefsRepository>().setWorldwide(value);
    } catch (_) {}
    if (value) {
      try {
        GetIt.I<PrefsRepository>().setSelectedCountryCode(null);
        GetIt.I<PrefsRepository>().setSelectedRegionOrCity(null);
      } catch (_) {}
    }
    emit(state.copyWith(
      isWorldwide: value,
      selectedCountryCode: const Nullable.value(null),
      selectedRegionOrCity: const Nullable.value(null),
    ));
    _applyFiltersAndSearch();
  }

  void selectCountryByName(String? countryName) {
    if (countryName == null) return;
    if (countryName == 'Worldwide') {
      setWorldwide(true);
      return;
    }
    final co = LocationsData.findByName(countryName);
    // persist
    try {
      GetIt.I<PrefsRepository>().setWorldwide(false);
      GetIt.I<PrefsRepository>().setSelectedCountryCode(co?.code);
      GetIt.I<PrefsRepository>().setSelectedRegionOrCity(null);
    } catch (_) {}
    emit(state.copyWith(
      isWorldwide: false,
      selectedCountryCode: Nullable.value(co?.code),
      selectedRegionOrCity: const Nullable.value(null),
    ));
    _applyFiltersAndSearch();
  }

  void selectRegionOrCity(String? value) {
    try {
      GetIt.I<PrefsRepository>().setSelectedRegionOrCity(value);
    } catch (_) {}
    emit(state.copyWith(selectedRegionOrCity: Nullable.value(value)));
    _applyFiltersAndSearch();
  }

  void resetAllFilters() {
    emit(state.resetAllFilters());
    _applyFiltersAndSearch();
  }

  int getActiveFilterCount() {
    return state.activeFilterCount();
  }

  void toggleMakerSelection(String carMaker) {
    final updatedState =
        _searchFilterService.toggleMakerSelection(state, carMaker);
    emit(updatedState);
    _applyFiltersAndSearch();
  }

  void toggleModelSelection(String model) {
    final updatedState =
        _searchFilterService.toggleModelSelection(state, model);
    emit(updatedState);
    _applyFiltersAndSearch();
  }

  void setModelsSelection(List<String> models) {
    emit(state.copyWith(selectedCarModelsFilter: models));
    _applyFiltersAndSearch();
  }

  void changeCarKilometersFilter(
      {String? minKilometers, String? maxKilometers}) {
    final updatedState = _searchFilterService.changeCarKilometersFilter(state,
        minKilometers: minKilometers, maxKilometers: maxKilometers);
    emit(updatedState);
    _applyFiltersAndSearch();
  }

  void changeCarYearFilter({int? minYear, int? maxYear}) {
    final updatedState = _searchFilterService.changeCarYearFilter(state,
        minYear: minYear, maxYear: maxYear);
    emit(updatedState);
    _applyFiltersAndSearch();
  }

  void selectPrice(String? price) {
    final updatedState = _searchFilterService.selectPrice(state, price);
    emit(updatedState);
    _applyFiltersAndSearch();
  }

  void selectListingType(String? listingType) {
    emit(state.copyWith(selectedListingType: Nullable.value(listingType)));
    _applyFiltersAndSearch();
  }

  void selectTransmission(String? transmissionType) {
    final updatedState =
        _searchFilterService.selectTransmission(state, transmissionType);
    emit(updatedState);
    _applyFiltersAndSearch();
  }

  void selectBodyType(String? bodyType) {
    final updatedState = _searchFilterService.selectBodyType(state, bodyType);
    emit(updatedState);
    _applyFiltersAndSearch();
  }

  void selectCylinders(String? cylinders) {
    final updatedState = _searchFilterService.selectCylinders(state, cylinders);
    emit(updatedState);
    _applyFiltersAndSearch();
  }

  void selectSeats(String? seatsCount) {
    final updatedState = _searchFilterService.selectSeats(state, seatsCount);
    emit(updatedState);
    _applyFiltersAndSearch();
  }

  void toggleColorsSelection(String carColor) {
    final updatedState =
        _searchFilterService.toggleColorsSelection(state, carColor);
    emit(updatedState);
    _applyFiltersAndSearch();
  }

  void selectCarCondition(String? carCondition) {
    final updatedState =
        _searchFilterService.selectCarCondition(state, carCondition);
    emit(updatedState);
    _applyFiltersAndSearch();
  }

  void selectFuelType(String? fuelType) {
    final updatedState = _searchFilterService.selectFuelType(state, fuelType);
    emit(updatedState);
    _applyFiltersAndSearch();
  }

  // ===================== Sorting =====================
  void setSort(String sortBy, bool asc) {
    emit(state.copyWith(sortBy: sortBy, sortAsc: asc));
    _applyFiltersAndSearch();
  }

  // Reset Filters Section
  void resetMakerSelectionFilter() {
    final updatedState = _searchFilterService.resetMakerSelectionFilter(state);
    emit(updatedState);
    _applyFiltersAndSearch();
  }

  void resetModelSelectionFilter() {
    final updatedState = _searchFilterService.resetModelSelectionFilter(state);
    emit(updatedState);
    _applyFiltersAndSearch();
  }

  void resetKilometersFilter(
      {bool? resetMinKilometers, bool? resetMaxKilometers}) {
    final updatedState = _searchFilterService.resetKilometersFilter(state,
        resetMinKilometers: resetMinKilometers,
        resetMaxKilometers: resetMaxKilometers);
    emit(updatedState);
    _applyFiltersAndSearch();
  }

  void resetYearFilter({bool? resetMinYear, bool? resetMaxYear}) {
    final updatedState = _searchFilterService.resetYearFilter(state,
        resetMinYear: resetMinYear, resetMaxYear: resetMaxYear);
    emit(updatedState);
    _applyFiltersAndSearch();
  }

  void resetPriceFilter() {
    final updatedState = _searchFilterService.resetPriceFilter(state);
    emit(updatedState);
    _applyFiltersAndSearch();
  }

  void resetTransmissionFilter() {
    final updatedState = _searchFilterService.resetTransmissionFilter(state);
    emit(updatedState);
    _applyFiltersAndSearch();
  }

  void resetCarBodyTypeFilter() {
    final updatedState = _searchFilterService.resetCarBodyTypeFilter(state);
    emit(updatedState);
    _applyFiltersAndSearch();
  }

  void resetFuelTypeFilter() {
    final updatedState = _searchFilterService.resetFuelTypeFilter(state);
    emit(updatedState);
    _applyFiltersAndSearch();
  }

  void resetCylindersFilter() {
    final updatedState = _searchFilterService.resetCylindersFilter(state);
    emit(updatedState);
    _applyFiltersAndSearch();
  }

  void resetSeatsFilter() {
    final updatedState = _searchFilterService.resetSeatsFilter(state);
    emit(updatedState);
    _applyFiltersAndSearch();
  }

  void resetColorFilter() {
    final updatedState = _searchFilterService.resetColorFilter(state);
    emit(updatedState);
    _applyFiltersAndSearch();
  }

  void resetConditionFilter() {
    final updatedState = _searchFilterService.resetConditionFilter(state);
    emit(updatedState);
    _applyFiltersAndSearch();
  }

  void _handleError(error) {
    debugPrint('Search stream error: $error');
  }
}
