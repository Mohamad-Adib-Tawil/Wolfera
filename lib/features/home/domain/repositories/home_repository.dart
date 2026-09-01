import 'package:wolfera/common/models/paginated_result.dart';

abstract class HomeRepository {
  Future<PaginatedResult<Map<String, dynamic>>> getRecommendedCars({
    required int offset,
    required int pageSize,
    String? country,
    String? city,
  });
}
