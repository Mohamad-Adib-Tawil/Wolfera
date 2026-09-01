import 'package:injectable/injectable.dart';
import 'package:wolfera/core/utils/nullable.dart';
import 'package:wolfera/features/search_and_filteration/presentation/manager/search_cubit/search_cubit.dart';
import 'package:wolfera/services/supabase_service.dart';
import 'package:wolfera/core/constants/locations_data.dart';
import 'package:wolfera/common/models/paginated_result.dart';

@lazySingleton
class SearchFilterService {
  static const _summaryColumns = '''
    id,
    user_id,
    title,
    brand,
    model,
    year,
    body_type,
    engine_capacity,
    transmission,
    mileage,
    fuel_type,
    condition,
    color,
    cylinders,
    seats,
    city,
    country,
    location,
    price,
    currency,
    listing_type,
    status,
    main_image_url,
    image_urls,
    rental_price_per_day,
    rental_price_per_week,
    rental_price_per_month,
    rental_price_per_3months,
    rental_price_per_6months,
    rental_price_per_year,
    created_at
  ''';

  // دالة البحث عن السيارات من Supabase
  Future<PaginatedResult<Map<String, dynamic>>> searchCars({
    required String query,
    required SearchState filters,
    required int offset,
    required int pageSize,
  }) async {
    final normalizedQuery = query.trim();

    try {
      var queryBuilder = SupabaseService.client
          .from('cars')
          .select(normalizedQuery.isEmpty
              ? _summaryColumns
              : '$_summaryColumns, description')
          // تشمل 'active' و 'available' لدعم بيانات قديمة
          .inFilter('status', SupabaseService.publicCarStatuses)
          .eq('approval_status', SupabaseService.approvedApprovalStatus);

      // تجميع شروط OR (بحث نصي + ألوان)
      final List<String> orConditions = [];
      if (normalizedQuery.isNotEmpty) {
        final q = normalizedQuery.replaceAll(',', '');
        orConditions.addAll([
          'title.ilike.%$q%',
          'brand.ilike.%$q%',
          'model.ilike.%$q%',
        ]);
        if (normalizedQuery.length >= 4) {
          orConditions.add('description.ilike.%$q%');
        }
      }
      if (filters.seletedColors.isNotEmpty) {
        for (final c in filters.seletedColors) {
          final color = c.trim();
          if (color.isEmpty) continue;
          orConditions.add('color.ilike.%${color.replaceAll(',', '')}%');
        }
      }
      if (orConditions.isNotEmpty) {
        queryBuilder = queryBuilder.or(orConditions.join(','));
      }

      // فلتر نوع الإعلان (بيع/إيجار)
      if (filters.selectedListingType != null &&
          filters.selectedListingType!.isNotEmpty) {
        if (filters.selectedListingType == 'both') {
          // عرض السيارات التي تدعم البيع والإيجار معاً
          queryBuilder = queryBuilder.eq('listing_type', 'both');
        } else {
          // عرض السيارات للبيع أو الإيجار أو كليهما
          queryBuilder = queryBuilder
              .inFilter('listing_type', [filters.selectedListingType!, 'both']);
        }
      }

      // تطبيق الفلاتر
      if (filters.selectedCarMakersFilter.isNotEmpty) {
        final variants = <String>{};
        for (final b in filters.selectedCarMakersFilter) {
          if (b.trim().isEmpty) continue;
          variants.add(b);
          variants.add(b.toLowerCase());
          variants.add(b.toUpperCase());
          final title = b.isNotEmpty
              ? '${b[0].toUpperCase()}${b.substring(1).toLowerCase()}'
              : b;
          variants.add(title);
        }
        queryBuilder = queryBuilder.inFilter('brand', variants.toList());
      }

      // Filter by specific models if provided
      if (filters.selectedCarModelsFilter.isNotEmpty) {
        final variants = <String>{};
        for (final m in filters.selectedCarModelsFilter) {
          if (m.trim().isEmpty) continue;
          variants.add(m);
          variants.add(m.toLowerCase());
          variants.add(m.toUpperCase());
          final title = m.isNotEmpty
              ? '${m[0].toUpperCase()}${m.substring(1).toLowerCase()}'
              : m;
          variants.add(title);
        }
        queryBuilder = queryBuilder.inFilter('model', variants.toList());
      }

      if (filters.selectedTransmission != null) {
        queryBuilder =
            queryBuilder.eq('transmission', filters.selectedTransmission!);
      }

      if (filters.seletedBodyType != null) {
        queryBuilder = queryBuilder.eq('body_type', filters.seletedBodyType!);
      }

      if (filters.seletedFuelType != null) {
        queryBuilder = queryBuilder.eq('fuel_type', filters.seletedFuelType!);
      }

      if (filters.seletedCondition != null) {
        queryBuilder = queryBuilder.eq('condition', filters.seletedCondition!);
      }

      // الأسطوانات (cylinders) كرقم
      if (filters.seletedCylinders != null &&
          filters.seletedCylinders!.trim().isNotEmpty) {
        final cyl = int.tryParse(
            filters.seletedCylinders!.replaceAll(RegExp(r'[^0-9]'), ''));
        if (cyl != null) {
          queryBuilder = queryBuilder.eq('cylinders', cyl);
        }
      }

      // المقاعد (seats) كرقم
      if (filters.seletedSeatsCount != null &&
          filters.seletedSeatsCount!.trim().isNotEmpty) {
        final seats = int.tryParse(
            filters.seletedSeatsCount!.replaceAll(RegExp(r'[^0-9]'), ''));
        if (seats != null) {
          queryBuilder = queryBuilder.eq('seats', seats);
        }
      }

      // فلاتر العنوان: الدولة + المنطقة/المدينة (تُطبّق فقط إذا كان الوضع ليس Worldwide)
      if (!filters.isWorldwide) {
        // إذا تم تحديد محافظة/مدينة، فلتر حسب المحافظة فقط (لأنها أكثر تحديداً)
        if (filters.selectedRegionOrCity != null &&
            filters.selectedRegionOrCity!.trim().isNotEmpty) {
          queryBuilder = queryBuilder.eq('city', filters.selectedRegionOrCity!);
        } else {
          // إذا لم يتم تحديد محافظة، فلتر حسب الدولة فقط
          final countryName = filters.selectedCountryCode != null
              ? LocationsData.findByCode(filters.selectedCountryCode!)?.name
              : null;
          if (countryName != null && countryName != 'Worldwide') {
            queryBuilder = queryBuilder.eq('country', countryName);
          }
        }
      }

      if (filters.selectedCarMinYear != null) {
        queryBuilder = queryBuilder.gte('year', filters.selectedCarMinYear!);
      }

      if (filters.selectedCarMaxYear != null) {
        queryBuilder = queryBuilder.lte('year', filters.selectedCarMaxYear!);
      }

      if (filters.selectedCarMinKilometers != null) {
        final minKm = int.tryParse(filters.selectedCarMinKilometers!);
        if (minKm != null) {
          queryBuilder = queryBuilder.gte('mileage', minKm);
        }
      }

      if (filters.selectedCarMaxKilometers != null) {
        final maxKm = int.tryParse(filters.selectedCarMaxKilometers!);
        if (maxKm != null) {
          queryBuilder = queryBuilder.lte('mileage', maxKm);
        }
      }

      // فلاتر السعر (Budget)
      if (filters.selectedPrice != null) {
        switch (filters.selectedPrice) {
          case 'lessThan10K':
            queryBuilder = queryBuilder.lte('price', 10000);
            break;
          case 'startingFrom10K':
            queryBuilder = queryBuilder.gte('price', 10000);
            break;
          case 'startingFrom10Kto15K':
            queryBuilder = queryBuilder.gte('price', 10000).lte('price', 15000);
            break;
          case 'startingFrom15Kto20K':
            queryBuilder = queryBuilder.gte('price', 15000).lte('price', 20000);
            break;
          case 'startingFrom20Kto30K':
            queryBuilder = queryBuilder.gte('price', 20000).lte('price', 30000);
            break;
          case 'moreThan30K':
            queryBuilder = queryBuilder.gt('price', 30000);
            break;
        }
      }

      // ترتيب حسب اختيار المستخدم
      final response = await queryBuilder
          .order(
            (filters.sortBy).isNotEmpty ? filters.sortBy : 'created_at',
            ascending: filters.sortAsc,
          )
          .order('id', ascending: filters.sortAsc)
          .range(offset, offset + pageSize);
      final rows = List<Map<String, dynamic>>.from(response as List);
      final hasMore = rows.length > pageSize;
      final pageRows = hasMore ? rows.take(pageSize).toList() : rows;
      final cars = _filterCarsBySearchQuery(pageRows, normalizedQuery);
      return PaginatedResult(
        items: cars,
        nextOffset: offset + pageRows.length,
        hasMore: hasMore,
      );
    } catch (e) {
      rethrow;
    }
  }

  List<Map<String, dynamic>> _filterCarsBySearchQuery(
    List<Map<String, dynamic>> cars,
    String query,
  ) {
    final normalizedQuery = query.trim().toLowerCase();
    if (normalizedQuery.isEmpty) return cars;

    final terms = normalizedQuery
        .split(RegExp(r'\s+'))
        .where((term) => term.isNotEmpty)
        .toList(growable: false);
    if (terms.isEmpty) return cars;

    return cars.where((car) {
      final primarySearchableText = [
        car['title'],
        car['brand'],
        car['model'],
        car['year'],
      ]
          .whereType<Object>()
          .map((value) => value.toString().toLowerCase())
          .join(' ');

      final descriptionSearchableText = normalizedQuery.length >= 4
          ? car['description']?.toString().toLowerCase()
          : '';
      final searchableText =
          '$primarySearchableText ${descriptionSearchableText ?? ''}';

      return terms.every(searchableText.contains);
    }).toList(growable: false);
  }

  // Toggle Car Maker Selection Filter
  SearchState toggleMakerSelection(SearchState state, String carMaker) {
    final currentSelected = List<String>.from(state.selectedCarMakersFilter);
    if (currentSelected.contains(carMaker)) {
      currentSelected.remove(carMaker);
    } else {
      currentSelected.add(carMaker);
    }
    return state.copyWith(selectedCarMakersFilter: currentSelected);
  }

  // Toggle Car Model Selection Filter
  SearchState toggleModelSelection(SearchState state, String model) {
    final currentSelected = List<String>.from(state.selectedCarModelsFilter);
    if (currentSelected.contains(model)) {
      currentSelected.remove(model);
    } else {
      currentSelected.add(model);
    }
    return state.copyWith(selectedCarModelsFilter: currentSelected);
  }

  // Change Car Year Filter
  SearchState changeCarKilometersFilter(SearchState state,
      {String? minKilometers, String? maxKilometers}) {
    if (minKilometers != null) {
      return state.copyWith(
          selectedCarMinKilometers: Nullable.value(minKilometers));
    } else if (maxKilometers != null) {
      return state.copyWith(
          selectedCarMaxKilometers: Nullable.value(maxKilometers));
    }
    return state;
  }

  SearchState changeCarYearFilter(SearchState state,
      {int? minYear, int? maxYear}) {
    if (minYear != null) {
      return state.copyWith(selectedCarMinYear: Nullable.value(minYear));
    } else if (maxYear != null) {
      return state.copyWith(selectedCarMaxYear: Nullable.value(maxYear));
    }
    return state;
  }

  // Select Price Filter
  SearchState selectPrice(SearchState state, String? price) {
    return state.copyWith(selectedPrice: Nullable.value(price));
  }

  // Select Transmission Filter
  SearchState selectTransmission(SearchState state, String? transmissionType) {
    return state.copyWith(
        selectedTransmission: Nullable.value(transmissionType));
  }

  // Select Car Body Type Filter
  SearchState selectBodyType(SearchState state, String? bodyType) {
    return state.copyWith(seletedBodyType: Nullable.value(bodyType));
  }

  // Select Car Cylinders Filter
  SearchState selectCylinders(SearchState state, String? cylinders) {
    return state.copyWith(seletedCylinders: Nullable.value(cylinders));
  }

  // Select Car Seats Filter
  SearchState selectSeats(SearchState state, String? seatsCount) {
    return state.copyWith(seletedSeatsCount: Nullable.value(seatsCount));
  }

  // Toggle Car Color Selection Filter
  SearchState toggleColorsSelection(SearchState state, String carColor) {
    final currentSelected = List<String>.from(state.seletedColors);
    if (currentSelected.contains(carColor)) {
      currentSelected.remove(carColor);
    } else {
      currentSelected.add(carColor);
    }
    return state.copyWith(seletedColors: currentSelected);
  }

  // Select Car Condition Filter
  SearchState selectCarCondition(SearchState state, String? carCondition) {
    return state.copyWith(seletedCondition: Nullable.value(carCondition));
  }

  // Select Fuel Type Filter
  SearchState selectFuelType(SearchState state, String? fuelType) {
    return state.copyWith(seletedFuelType: Nullable.value(fuelType));
  }

  // Reset Filters
  SearchState resetMakerSelectionFilter(SearchState state) {
    return state.copyWith(selectedCarMakersFilter: []);
  }

  SearchState resetModelSelectionFilter(SearchState state) {
    return state.copyWith(selectedCarModelsFilter: []);
  }

  SearchState resetKilometersFilter(SearchState state,
      {bool? resetMinKilometers, bool? resetMaxKilometers}) {
    String? newMinKilometers =
        resetMinKilometers == true ? null : state.selectedCarMinKilometers;
    String? newMaxKilometers =
        resetMaxKilometers == true ? null : state.selectedCarMaxKilometers;
    return state.copyWith(
        selectedCarMinKilometers: Nullable.value(newMinKilometers),
        selectedCarMaxKilometers: Nullable.value(newMaxKilometers));
  }

  SearchState resetYearFilter(SearchState state,
      {bool? resetMinYear, bool? resetMaxYear}) {
    int? newMinYear = resetMinYear == true ? null : state.selectedCarMinYear;
    int? newMaxYear = resetMaxYear == true ? null : state.selectedCarMaxYear;
    return state.copyWith(
        selectedCarMinYear: Nullable.value(newMinYear),
        selectedCarMaxYear: Nullable.value(newMaxYear));
  }

  SearchState resetPriceFilter(SearchState state) {
    return state.copyWith(selectedPrice: const Nullable.value(null));
  }

  SearchState resetTransmissionFilter(SearchState state) {
    return state.copyWith(selectedTransmission: const Nullable.value(null));
  }

  SearchState resetCarBodyTypeFilter(SearchState state) {
    return state.copyWith(seletedBodyType: const Nullable.value(null));
  }

  SearchState resetFuelTypeFilter(SearchState state) {
    return state.copyWith(seletedFuelType: const Nullable.value(null));
  }

  SearchState resetCylindersFilter(SearchState state) {
    return state.copyWith(seletedCylinders: const Nullable.value(null));
  }

  SearchState resetSeatsFilter(SearchState state) {
    return state.copyWith(seletedSeatsCount: const Nullable.value(null));
  }

  SearchState resetColorFilter(SearchState state) {
    return state.copyWith(seletedColors: []);
  }

  SearchState resetConditionFilter(SearchState state) {
    return state.copyWith(seletedCondition: const Nullable.value(null));
  }

  // جلب تفاصيل سيارة واحدة مع بيانات المالك
  Future<Map<String, dynamic>?> getCarWithOwner(String carId) async {
    try {
      // 1) Fetch the car
      final car = await SupabaseService.client
          .from('cars')
          .select('*')
          .eq('id', carId)
          .maybeSingle();

      if (car == null) return null;

      // 2) Fetch owner by user_id
      final userId = car['user_id']?.toString();
      Map<String, dynamic>? owner;
      if (userId != null && userId.isNotEmpty) {
        owner = await SupabaseService.client
            .from('users')
            .select(
                'id, full_name, email, phone_number, location, city, country, is_dealer, dealer_name, rating, total_reviews')
            .eq('id', userId)
            .maybeSingle();
      }

      if (owner != null) {
        return {
          ...car,
          'owner': owner,
        };
      }
      return car;
    } catch (e) {
      // Error fetching car with owner: $e
      return null;
    }
  }

  // جلب سيارات مشابهة بناءً على معايير محددة
  Future<List<Map<String, dynamic>>> getSimilarCars({
    required String currentCarId,
    String? brand,
    String? country,
    String? city,
    double? minPrice,
    double? maxPrice,
    int limit = 4,
  }) async {
    try {
      var queryBuilder = SupabaseService.client
          .from('cars')
          .select(_summaryColumns)
          .neq('id', currentCarId) // استبعاد السيارة الحالية
          .inFilter('status',
              SupabaseService.publicCarStatuses) // فقط السيارات المنشورة
          .eq('approval_status', SupabaseService.approvedApprovalStatus);

      // فلترة حسب الماركة
      if (brand != null && brand.isNotEmpty) {
        queryBuilder = queryBuilder.eq('brand', brand);
      }

      // فلترة حسب الموقع (الدولة أو المدينة)
      if (country != null && country.isNotEmpty) {
        queryBuilder = queryBuilder.eq('country', country);
      }
      if (city != null && city.isNotEmpty) {
        queryBuilder = queryBuilder.eq('city', city);
      }

      // فلترة حسب نطاق السعر (±20% من السعر الأصلي)
      if (minPrice != null && maxPrice != null) {
        queryBuilder =
            queryBuilder.gte('price', minPrice).lte('price', maxPrice);
      }

      final response =
          await queryBuilder.order('created_at', ascending: false).limit(limit);

      return (response as List).cast<Map<String, dynamic>>();
    } catch (e) {
      // Error fetching similar cars: $e
      return [];
    }
  }
}
