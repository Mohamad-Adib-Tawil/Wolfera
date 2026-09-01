import 'package:equatable/equatable.dart';

enum CarStoresSort {
  newest,
  carsCountHigh,
  carsCountLow,
  name,
}

extension CarStoresSortValue on CarStoresSort {
  String get queryValue => switch (this) {
        CarStoresSort.newest => 'newest',
        CarStoresSort.carsCountHigh => 'cars_desc',
        CarStoresSort.carsCountLow => 'cars_asc',
        CarStoresSort.name => 'name',
      };
}

class CarStoresFilter extends Equatable {
  const CarStoresFilter({
    this.searchQuery = '',
    this.country,
    this.city,
    this.minimumCars = 1,
    this.dealersOnly = false,
    this.sort = CarStoresSort.newest,
  });

  final String searchQuery;
  final String? country;
  final String? city;
  final int minimumCars;
  final bool dealersOnly;
  final CarStoresSort sort;

  bool get hasActiveFilters =>
      searchQuery.trim().isNotEmpty ||
      country != null ||
      city != null ||
      minimumCars > 1 ||
      dealersOnly ||
      sort != CarStoresSort.newest;

  CarStoresFilter copyWith({
    String? searchQuery,
    String? country,
    bool clearCountry = false,
    String? city,
    bool clearCity = false,
    int? minimumCars,
    bool? dealersOnly,
    CarStoresSort? sort,
  }) {
    return CarStoresFilter(
      searchQuery: searchQuery ?? this.searchQuery,
      country: clearCountry ? null : country ?? this.country,
      city: clearCity ? null : city ?? this.city,
      minimumCars: minimumCars ?? this.minimumCars,
      dealersOnly: dealersOnly ?? this.dealersOnly,
      sort: sort ?? this.sort,
    );
  }

  @override
  List<Object?> get props => [
        searchQuery,
        country,
        city,
        minimumCars,
        dealersOnly,
        sort,
      ];
}
