import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:wolfera/features/car_stores/domain/entities/car_publisher.dart';
import 'package:wolfera/features/car_stores/domain/entities/car_publishers_page.dart';
import 'package:wolfera/features/car_stores/domain/entities/car_stores_filter.dart';
import 'package:wolfera/services/app_settings_service.dart';
import 'package:wolfera/services/supabase_service.dart';

class SellerCarsRepository {
  SellerCarsRepository({SupabaseClient? client})
      : _client = client ?? SupabaseService.client;

  final SupabaseClient _client;

  Future<List<Map<String, dynamic>>> fetchSellerCars(String sellerId) async {
    final data = await _client
        .from('cars')
        .select('*')
        .eq('user_id', sellerId)
        .eq('approval_status', SupabaseService.approvedApprovalStatus)
        .order('created_at', ascending: false);

    final cars = List<Map<String, dynamic>>.from(data as List);
    return AppSettingsService.instance.filterCars(cars);
  }

  Future<CarPublishersPage> fetchCarPublishers({
    required int offset,
    required int limit,
    required CarStoresFilter filter,
  }) async {
    try {
      final data = await _client.rpc(
        'get_car_stores_page',
        params: {
          'p_offset': offset,
          'p_limit': limit,
          'p_search': filter.searchQuery.trim(),
          'p_country': filter.country,
          'p_city': filter.city,
          'p_min_cars': filter.minimumCars,
          'p_dealers_only': filter.dealersOnly,
          'p_sort': filter.sort.queryValue,
          'p_hide_syria': AppSettingsService.instance.isSyriaHidden,
        },
      );

      final rows = List<Map<String, dynamic>>.from(data as List);
      final totalCount = rows.isEmpty ? 0 : _asInt(rows.first['total_count']);
      final items = rows.map(_mapRpcPublisher).toList(growable: false);
      return CarPublishersPage(
        items: items,
        totalCount: totalCount,
        hasMore: offset + items.length < totalCount,
      );
    } on PostgrestException catch (error) {
      // Keeps older environments usable until migration 016 is deployed.
      if (error.code != 'PGRST202') rethrow;
      return _fetchCarPublishersFallback(
        offset: offset,
        limit: limit,
        filter: filter,
      );
    }
  }

  Future<CarPublishersPage> _fetchCarPublishersFallback({
    required int offset,
    required int limit,
    required CarStoresFilter filter,
  }) async {
    final publishers = await _fetchAllCarPublishers();
    final search = filter.searchQuery.trim().toLowerCase();
    final filtered = publishers.where((publisher) {
      if (search.isNotEmpty && !publisher.name.toLowerCase().contains(search)) {
        return false;
      }
      if (filter.country != null &&
          publisher.country?.toLowerCase() != filter.country!.toLowerCase()) {
        return false;
      }
      if (filter.city != null &&
          publisher.city?.toLowerCase() != filter.city!.toLowerCase()) {
        return false;
      }
      if (publisher.carsCount < filter.minimumCars) return false;
      if (filter.dealersOnly && !publisher.isDealer) return false;
      return true;
    }).toList();

    filtered.sort((first, second) => switch (filter.sort) {
          CarStoresSort.carsCountHigh =>
            second.carsCount.compareTo(first.carsCount),
          CarStoresSort.carsCountLow =>
            first.carsCount.compareTo(second.carsCount),
          CarStoresSort.name =>
            first.name.toLowerCase().compareTo(second.name.toLowerCase()),
          CarStoresSort.newest => _compareLatest(first, second),
        });

    final safeOffset = offset.clamp(0, filtered.length);
    final end = (safeOffset + limit).clamp(safeOffset, filtered.length);
    return CarPublishersPage(
      items: filtered.sublist(safeOffset, end),
      totalCount: filtered.length,
      hasMore: end < filtered.length,
    );
  }

  Future<List<CarPublisher>> _fetchAllCarPublishers() async {
    final data = await _client
        .from('cars')
        .select('*')
        .eq('approval_status', SupabaseService.approvedApprovalStatus)
        .order('created_at', ascending: false);

    final cars = AppSettingsService.instance
        .filterCars(List<Map<String, dynamic>>.from(data as List))
        .where(_isPublishedCar)
        .toList();
    final groupedCars = _groupCarsBySeller(cars);
    if (groupedCars.isEmpty) return const [];

    final users = await _fetchUsersByIds(groupedCars.keys.toList());

    final publishers = groupedCars.entries
        .map(
          (entry) => _mapPublisher(
            sellerId: entry.key,
            cars: entry.value,
            user: users[entry.key],
          ),
        )
        .toList();

    publishers.sort((a, b) {
      final aDate = a.latestPublishedAt;
      final bDate = b.latestPublishedAt;
      if (aDate == null && bDate == null) return 0;
      if (aDate == null) return 1;
      if (bDate == null) return -1;
      return bDate.compareTo(aDate);
    });

    return publishers;
  }

  CarPublisher _mapRpcPublisher(Map<String, dynamic> row) {
    final rawImages = row['preview_image_urls'];
    final previewImages = rawImages is List
        ? rawImages
            .map((value) => value?.toString().trim())
            .whereType<String>()
            .where((value) => value.isNotEmpty)
            .toList(growable: false)
        : const <String>[];

    return CarPublisher(
      id: row['seller_id'].toString(),
      name: _firstNonEmpty([row['display_name']]) ?? 'seller',
      avatarUrl: _firstNonEmpty([row['avatar_url']]),
      city: _firstNonEmpty([row['city']]),
      country: _firstNonEmpty([row['country']]),
      isDealer: row['is_dealer'] == true,
      carsCount: _asInt(row['cars_count']),
      previewImageUrls: previewImages,
      latestCarTitle: _firstNonEmpty([row['latest_car_title']]),
      latestPublishedAt: DateTime.tryParse(
        row['latest_published_at']?.toString() ?? '',
      ),
    );
  }

  int _asInt(Object? value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }

  int _compareLatest(CarPublisher first, CarPublisher second) {
    final firstDate = first.latestPublishedAt;
    final secondDate = second.latestPublishedAt;
    if (firstDate == null && secondDate == null) return 0;
    if (firstDate == null) return 1;
    if (secondDate == null) return -1;
    return secondDate.compareTo(firstDate);
  }

  Map<String, List<Map<String, dynamic>>> _groupCarsBySeller(
    List<Map<String, dynamic>> cars,
  ) {
    final groupedCars = <String, List<Map<String, dynamic>>>{};
    for (final car in cars) {
      final sellerId = car['user_id']?.toString();
      if (sellerId == null || sellerId.isEmpty) continue;
      groupedCars
          .putIfAbsent(sellerId, () => <Map<String, dynamic>>[])
          .add(car);
    }
    return groupedCars;
  }

  Future<Map<String, Map<String, dynamic>>> _fetchUsersByIds(
    List<String> userIds,
  ) async {
    if (userIds.isEmpty) return const {};

    try {
      final data =
          await _client.from('users').select('*').inFilter('id', userIds);

      final users = List<Map<String, dynamic>>.from(data as List);
      return {
        for (final user in users)
          if (user['id'] != null) user['id'].toString(): user,
      };
    } catch (_) {
      return const {};
    }
  }

  bool _isPublishedCar(Map<String, dynamic> car) {
    final status = car['status']?.toString().trim().toLowerCase();
    return status == null || status == 'active' || status == 'available';
  }

  CarPublisher _mapPublisher({
    required String sellerId,
    required List<Map<String, dynamic>> cars,
    required Map<String, dynamic>? user,
  }) {
    final latestCar = cars.first;
    final displayName = _firstNonEmpty([
      user?['dealer_name'],
      user?['full_name'],
      latestCar['seller_name'],
    ]);
    final avatarUrl = _firstNonEmpty([
      user?['avatar_url'],
      latestCar['seller_avatar'],
    ]);

    return CarPublisher(
      id: sellerId,
      name: displayName ?? 'seller',
      avatarUrl: avatarUrl,
      city: _firstNonEmpty([user?['city'], latestCar['city']]),
      country: _firstNonEmpty([user?['country'], latestCar['country']]),
      isDealer: user?['is_dealer'] == true,
      carsCount: cars.length,
      previewImageUrls: cars
          .map(_resolveCarImage)
          .whereType<String>()
          .where((image) => image.isNotEmpty)
          .take(3)
          .toList(),
      latestCarTitle: _resolveCarTitle(latestCar),
      latestPublishedAt: DateTime.tryParse(
        latestCar['created_at']?.toString() ?? '',
      ),
    );
  }

  String? _resolveCarImage(Map<String, dynamic> car) {
    final imageUrls = car['image_urls'];
    if (imageUrls is List && imageUrls.isNotEmpty) {
      final first = imageUrls.first?.toString();
      if (first != null && first.trim().isNotEmpty) return first;
    }

    return _firstNonEmpty([car['main_image_url']]);
  }

  String? _resolveCarTitle(Map<String, dynamic> car) {
    final explicitTitle = _firstNonEmpty([car['title']]);
    if (explicitTitle != null) return explicitTitle;

    final titleParts = [
      car['year']?.toString(),
      car['brand']?.toString(),
      car['model']?.toString(),
    ].where((part) => part != null && part.trim().isNotEmpty);

    final title = titleParts.join(' ');
    return title.isEmpty ? null : title;
  }

  String? _firstNonEmpty(List<Object?> values) {
    for (final value in values) {
      final text = value?.toString().trim();
      if (text != null && text.isNotEmpty) return text;
    }
    return null;
  }
}
