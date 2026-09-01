import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wolfera/features/car_stores/data/repositories/seller_cars_repository.dart';
import 'package:wolfera/features/car_stores/domain/entities/car_publisher.dart';
import 'package:wolfera/features/car_stores/domain/entities/car_publishers_page.dart';
import 'package:wolfera/features/car_stores/domain/entities/car_stores_filter.dart';
import 'package:wolfera/features/car_stores/presentation/manager/car_stores_cubit.dart';

class _MockSellerCarsRepository extends Mock implements SellerCarsRepository {}

void main() {
  late _MockSellerCarsRepository repository;
  late CarStoresCubit cubit;

  const firstPublisher = CarPublisher(
    id: 'seller-1',
    name: 'First store',
    carsCount: 6,
  );
  const secondPublisher = CarPublisher(
    id: 'seller-2',
    name: 'Second store',
    carsCount: 3,
  );

  setUpAll(() {
    registerFallbackValue(const CarStoresFilter());
  });

  setUp(() {
    repository = _MockSellerCarsRepository();
    cubit = CarStoresCubit(repository: repository);
  });

  tearDown(() => cubit.close());

  test('loads only the first page and exposes pagination metadata', () async {
    when(
      () => repository.fetchCarPublishers(
        offset: 0,
        limit: CarStoresCubit.pageSize,
        filter: const CarStoresFilter(),
      ),
    ).thenAnswer(
      (_) async => const CarPublishersPage(
        items: [firstPublisher],
        totalCount: 2,
        hasMore: true,
      ),
    );

    await cubit.loadCarStores();

    expect(cubit.state.publishers, const [firstPublisher]);
    expect(cubit.state.totalCount, 2);
    expect(cubit.state.hasMore, isTrue);
    verify(
      () => repository.fetchCarPublishers(
        offset: 0,
        limit: CarStoresCubit.pageSize,
        filter: const CarStoresFilter(),
      ),
    ).called(1);
  });

  test('appends the next page without replacing existing stores', () async {
    when(
      () => repository.fetchCarPublishers(
        offset: 0,
        limit: any(named: 'limit'),
        filter: any(named: 'filter'),
      ),
    ).thenAnswer(
      (_) async => const CarPublishersPage(
        items: [firstPublisher],
        totalCount: 2,
        hasMore: true,
      ),
    );
    when(
      () => repository.fetchCarPublishers(
        offset: 1,
        limit: any(named: 'limit'),
        filter: any(named: 'filter'),
      ),
    ).thenAnswer(
      (_) async => const CarPublishersPage(
        items: [secondPublisher],
        totalCount: 2,
        hasMore: false,
      ),
    );

    await cubit.loadCarStores();
    await cubit.loadMore();

    expect(
      cubit.state.publishers,
      const [firstPublisher, secondPublisher],
    );
    expect(cubit.state.hasMore, isFalse);
    expect(cubit.state.isLoadingMore, isFalse);
  });

  test('applying a filter resets pagination and queries from offset zero',
      () async {
    const filter = CarStoresFilter(
      country: 'United Arab Emirates',
      city: 'Dubai',
      minimumCars: 5,
      dealersOnly: true,
      sort: CarStoresSort.carsCountHigh,
    );
    when(
      () => repository.fetchCarPublishers(
        offset: 0,
        limit: any(named: 'limit'),
        filter: filter,
      ),
    ).thenAnswer(
      (_) async => const CarPublishersPage(
        items: [firstPublisher],
        totalCount: 1,
        hasMore: false,
      ),
    );

    await cubit.applyFilter(filter);

    expect(cubit.state.filter, filter);
    expect(cubit.state.publishers, const [firstPublisher]);
    verify(
      () => repository.fetchCarPublishers(
        offset: 0,
        limit: CarStoresCubit.pageSize,
        filter: filter,
      ),
    ).called(1);
  });
}
