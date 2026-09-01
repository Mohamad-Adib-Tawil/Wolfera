import 'package:injectable/injectable.dart';
import 'package:wolfera/common/models/paginated_result.dart';
import 'package:wolfera/features/home/domain/repositories/home_repository.dart';

@lazySingleton
class GetRecommendedCarsPage {
  const GetRecommendedCarsPage(this._repository);

  final HomeRepository _repository;

  Future<PaginatedResult<Map<String, dynamic>>> call({
    required int offset,
    required int pageSize,
    String? country,
    String? city,
  }) {
    return _repository.getRecommendedCars(
      offset: offset,
      pageSize: pageSize,
      country: country,
      city: city,
    );
  }
}
