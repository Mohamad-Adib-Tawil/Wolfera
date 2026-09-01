import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';
import 'package:wolfera/common/models/page_state/page_state.dart';
import 'package:wolfera/services/supabase_service.dart';
import 'package:wolfera/services/app_settings_service.dart';
import 'package:get_it/get_it.dart';
import 'package:wolfera/features/app/domin/repositories/prefs_repository.dart';
import 'package:wolfera/core/constants/locations_data.dart';
import 'package:wolfera/features/home/domain/usecases/get_recommended_cars_page.dart';

part 'home_state.dart';

@lazySingleton
class HomeCubit extends Cubit<HomeState> {
  HomeCubit(this._getRecommendedCarsPage) : super(const HomeState());

  static const recommendedPageSize = 10;
  static const _cacheTtl = Duration(minutes: 2);

  final GetRecommendedCarsPage _getRecommendedCarsPage;
  int _recommendedRequestGeneration = 0;
  DateTime? _recommendedFetchedAt;

  void getRentalCars() async {
    print('\n🚗 HomeCubit: Fetching RENTAL cars from Supabase...');
    emit(state.copyWith(rentalCarsState: const PageState.loading()));
    List<Map<String, dynamic>> rentalCars = [];

    // Primary query
    try {
      final primary = await SupabaseService.client
          .from('cars')
          .select('*')
          .inFilter('listing_type', ['rent', 'both'])
          .inFilter('status', SupabaseService.publicCarStatuses)
          .eq('approval_status', SupabaseService.approvedApprovalStatus)
          .order('created_at', ascending: false)
          .limit(20);
      rentalCars = (primary as List).cast<Map<String, dynamic>>();
      // تطبيق فلترة سوريا
      rentalCars = AppSettingsService.instance.filterCars(rentalCars);
      print(
          '✅ HomeCubit: Primary query returned ${rentalCars.length} cars (after Syria filter)');
    } catch (e) {
      print('⚠️ HomeCubit: Primary rental query failed: $e');
    }

    // Fallback if primary failed or returned empty
    if (rentalCars.isEmpty) {
      try {
        print('ℹ️ HomeCubit: Trying fallback rental fetch...');
        final fallback = await SupabaseService.client
            .from('cars')
            .select('*')
            .eq('approval_status', SupabaseService.approvedApprovalStatus)
            .order('created_at', ascending: false)
            .limit(50);
        final list = (fallback as List).cast<Map<String, dynamic>>();
        rentalCars = list
            .where((c) {
              final lt = c['listing_type']?.toString().toLowerCase();
              final anyRental = c['rental_price_per_day'] != null ||
                  c['rental_price_per_week'] != null ||
                  c['rental_price_per_month'] != null ||
                  c['rental_price_per_3months'] != null ||
                  c['rental_price_per_6months'] != null ||
                  c['rental_price_per_year'] != null;
              final status = c['status']?.toString().toLowerCase();
              final isActive =
                  status == null || status == 'active' || status == 'available';
              return isActive && (lt == 'rent' || lt == 'both' || anyRental);
            })
            .take(20)
            .toList();
        // تطبيق فلترة سوريا على النتائج البديلة
        rentalCars = AppSettingsService.instance.filterCars(rentalCars);
        print(
            '✅ HomeCubit: Fallback produced ${rentalCars.length} cars (after Syria filter)');
      } catch (e) {
        print('❌ HomeCubit: Fallback rental fetch failed: $e');
        emit(state.copyWith(
            rentalCarsState: PageState.error(
                exception: e is Exception ? e : Exception(e.toString()))));
        return;
      }
    }

    emit(state.copyWith(rentalCarsState: PageState.loaded(data: rentalCars)));
  }

  Future<void> getHomeData({bool forceRefresh = false}) async {
    if (isClosed ||
        state.isRecommendedLoading ||
        state.isRecommendedRefreshing) {
      return;
    }

    final cachedCars = state.carsState.getDataWhenSuccess;
    final cacheIsFresh = _recommendedFetchedAt != null &&
        DateTime.now().difference(_recommendedFetchedAt!) < _cacheTtl;
    if (!forceRefresh && cachedCars != null && cacheIsFresh) return;

    final requestGeneration = ++_recommendedRequestGeneration;
    final isRefresh = cachedCars != null;
    emit(state.copyWith(
      carsState: isRefresh ? state.carsState : const PageState.loading(),
      isRecommendedLoading: !isRefresh,
      isRecommendedRefreshing: isRefresh,
      recommendedLoadMoreError: null,
    ));

    try {
      await AppSettingsService.instance.initialize();
      final location = _selectedLocation();
      final page = await _getRecommendedCarsPage(
        offset: 0,
        pageSize: recommendedPageSize,
        country: location.$1,
        city: location.$2,
      );
      if (isClosed || requestGeneration != _recommendedRequestGeneration) {
        return;
      }

      final cars = _deduplicate(
        AppSettingsService.instance.filterCars(page.items),
      );
      _recommendedFetchedAt = DateTime.now();
      emit(state.copyWith(
        carsState: PageState.loaded(data: cars),
        isRecommendedLoading: false,
        isRecommendedRefreshing: false,
        recommendedHasMore: page.hasMore,
        recommendedNextOffset: page.nextOffset,
        recommendedLoadMoreError: null,
      ));
    } catch (e) {
      if (isClosed || requestGeneration != _recommendedRequestGeneration) {
        return;
      }
      emit(state.copyWith(
        carsState: isRefresh
            ? state.carsState
            : PageState.error(
                exception: e is Exception ? e : Exception(e.toString()),
              ),
        isRecommendedLoading: false,
        isRecommendedRefreshing: false,
      ));
    }
  }

  Future<void> loadMoreRecommended() async {
    if (isClosed ||
        state.isRecommendedLoadingMore ||
        state.isRecommendedLoading ||
        state.isRecommendedRefreshing ||
        !state.recommendedHasMore) {
      return;
    }

    final currentCars = state.carsState.getDataWhenSuccess ?? const [];
    final requestGeneration = _recommendedRequestGeneration;
    emit(state.copyWith(
      isRecommendedLoadingMore: true,
      recommendedLoadMoreError: null,
    ));

    try {
      await AppSettingsService.instance.initialize();
      final location = _selectedLocation();
      final page = await _getRecommendedCarsPage(
        offset: state.recommendedNextOffset,
        pageSize: recommendedPageSize,
        country: location.$1,
        city: location.$2,
      );
      if (isClosed || requestGeneration != _recommendedRequestGeneration) {
        return;
      }

      final merged = _deduplicate([
        ...currentCars,
        ...AppSettingsService.instance.filterCars(page.items),
      ]);
      emit(state.copyWith(
        carsState: PageState.loaded(data: merged),
        isRecommendedLoadingMore: false,
        recommendedHasMore: page.hasMore,
        recommendedNextOffset: page.nextOffset,
        recommendedLoadMoreError: null,
      ));
    } catch (error) {
      if (isClosed || requestGeneration != _recommendedRequestGeneration) {
        return;
      }
      emit(state.copyWith(
        isRecommendedLoadingMore: false,
        recommendedLoadMoreError: error.toString(),
      ));
    }
  }

  (String?, String?) _selectedLocation() {
    try {
      final prefs = GetIt.I<PrefsRepository>();
      if (prefs.isWorldwide) return (null, null);
      final region = prefs.selectedRegionOrCity;
      if (region != null && region.isNotEmpty) return (null, region);
      final code = prefs.selectedCountryCode;
      return (code == null ? null : LocationsData.findByCode(code)?.name, null);
    } catch (_) {
      return (null, null);
    }
  }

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

  // favoriteCarToggle(CarViewModel car) async {
  //   try {
  //     car.isFavorite.value = !car.isFavorite.value;

  //     final result = await _favoriteCarToggleUsecase(
  //         FavoriteCarToggleParams(
  //             carId: car.car.id.toString()));

  //     result.fold(
  //       (exception, message) {
  //         car.isFavorite.value = !car.isFavorite.value;
  //       },
  //       (value) => null,
  //     );
  //   } catch (e) {
  //     car.isFavorite.value = !car.isFavorite.value;
  //   }
  // }

  // favoriteItemToggle(ItemViewModel item) async {
  //   try {
  //     item.isFavorite.value = !item.isFavorite.value;

  //     final result = await _favoriteItemToggleUsecase(
  //         FavoriteItemToggleParams(itemId: item.item.id.toString()));

  //     result.fold(
  //       (exception, message) {
  //         item.isFavorite.value = !item.isFavorite.value;
  //       },
  //       (value) => null,
  //     );
  //   } catch (e) {
  //     item.isFavorite.value = !item.isFavorite.value;
  //   }
  // }
  // void getRecommendedcars(int page) async {
  //   final result = await _getRecommendedcarsUsecase(
  //       GetRecommendedcarsParams(page: page));

  //   result.fold(
  //     (exception, message) =>
  //         recommendedcarsController.error = exception,
  //     (value) {
  //       final hasReachedMax =
  //           HelperFunctions.instance.hasReachedMax(value.data);
  //       if (hasReachedMax) {
  //         recommendedcarsController.appendLastPage(value.data ?? []);
  //       } else {
  //         final nextPage =
  //             (recommendedcarsController.nextPageKey ?? 1) + 1;
  //         recommendedcarsController.appendPage(
  //             value.data ?? [], nextPage);
  //       }
  //       emit(state.copyWith(
  //           carsState: PageState.loaded(data: value.data ?? [])));
  //     },
  //   );
  // }
}
