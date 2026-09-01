import 'package:injectable/injectable.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:wolfera/common/models/paginated_result.dart';
import 'package:wolfera/services/supabase_service.dart';

@lazySingleton
class HomeRemoteDataSource {
  HomeRemoteDataSource() : _client = SupabaseService.client;

  HomeRemoteDataSource.withClient(this._client);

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

  final SupabaseClient _client;

  Future<PaginatedResult<Map<String, dynamic>>> getRecommendedCars({
    required int offset,
    required int pageSize,
    String? country,
    String? city,
  }) async {
    var query = _client
        .from('cars')
        .select(_summaryColumns)
        .eq('is_featured', true)
        .eq('approval_status', SupabaseService.approvedApprovalStatus)
        .inFilter('status', SupabaseService.publicCarStatuses);

    if (city != null && city.isNotEmpty) {
      query = query.eq('city', city);
    } else if (country != null && country.isNotEmpty) {
      query = query.eq('country', country);
    }

    final response = await query
        .order('created_at', ascending: false)
        .order('id', ascending: false)
        .range(offset, offset + pageSize);
    final rows = List<Map<String, dynamic>>.from(response as List);
    final hasMore = rows.length > pageSize;
    final items = hasMore ? rows.take(pageSize).toList() : rows;

    return PaginatedResult(
      items: items,
      nextOffset: offset + items.length,
      hasMore: hasMore,
    );
  }
}
