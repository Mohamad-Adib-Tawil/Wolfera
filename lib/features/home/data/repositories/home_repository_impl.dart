import 'package:injectable/injectable.dart';
import 'package:wolfera/common/models/paginated_result.dart';
import 'package:wolfera/features/home/data/datasources/home_remote_data_source.dart';
import 'package:wolfera/features/home/domain/repositories/home_repository.dart';

@LazySingleton(as: HomeRepository)
class HomeRepositoryImpl implements HomeRepository {
  const HomeRepositoryImpl(this._remoteDataSource);

  final HomeRemoteDataSource _remoteDataSource;

  @override
  Future<PaginatedResult<Map<String, dynamic>>> getRecommendedCars({
    required int offset,
    required int pageSize,
    String? country,
    String? city,
  }) {
    return _remoteDataSource.getRecommendedCars(
      offset: offset,
      pageSize: pageSize,
      country: country,
      city: city,
    );
  }
}
