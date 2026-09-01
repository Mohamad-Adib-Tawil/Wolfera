import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wolfera/common/models/paginated_result.dart';
import 'package:wolfera/common/models/page_state/page_state.dart';
import 'package:wolfera/features/app/domin/repositories/prefs_repository.dart';
import 'package:wolfera/features/home/domain/usecases/get_recommended_cars_page.dart';
import 'package:wolfera/features/home/presentation/manager/home_cubit/home_cubit.dart';

import '../../helpers/mocks.dart';

class _MockGetRecommendedCarsPage extends Mock
    implements GetRecommendedCarsPage {}

void main() {
  late _MockGetRecommendedCarsPage useCase;
  late MockPrefsRepository prefsRepository;

  setUp(() {
    useCase = _MockGetRecommendedCarsPage();
    prefsRepository = MockPrefsRepository();
    when(() => prefsRepository.isWorldwide).thenReturn(true);
    when(() => prefsRepository.selectedCountryCode).thenReturn(null);
    when(() => prefsRepository.selectedRegionOrCity).thenReturn(null);
    GetIt.I.registerSingleton<PrefsRepository>(prefsRepository);
  });

  tearDown(() async {
    await GetIt.I.reset();
  });

  test('loads the initial recommended page', () async {
    when(() => useCase(
          offset: 0,
          pageSize: HomeCubit.recommendedPageSize,
          country: null,
          city: null,
        )).thenAnswer(
      (_) async => const PaginatedResult(
        items: [
          {'id': '1'},
          {'id': '2'},
        ],
        nextOffset: 2,
        hasMore: true,
      ),
    );
    final cubit = HomeCubit(useCase);

    await cubit.getHomeData();

    expect(
      cubit.state.carsState.getDataWhenSuccess?.map((car) => car['id']),
      ['1', '2'],
    );
    expect(cubit.state.recommendedNextOffset, 2);
    expect(cubit.state.recommendedHasMore, isTrue);
    await cubit.close();
  });

  test('deduplicates overlapping recommended pages', () async {
    when(() => useCase(
          offset: 0,
          pageSize: HomeCubit.recommendedPageSize,
          country: null,
          city: null,
        )).thenAnswer(
      (_) async => const PaginatedResult(
        items: [
          {'id': '1'},
          {'id': '2'},
        ],
        nextOffset: 2,
        hasMore: true,
      ),
    );
    when(() => useCase(
          offset: 2,
          pageSize: HomeCubit.recommendedPageSize,
          country: null,
          city: null,
        )).thenAnswer(
      (_) async => const PaginatedResult(
        items: [
          {'id': '2'},
          {'id': '3'},
        ],
        nextOffset: 4,
        hasMore: false,
      ),
    );
    final cubit = HomeCubit(useCase);

    await cubit.getHomeData();
    await cubit.loadMoreRecommended();

    expect(
      cubit.state.carsState.getDataWhenSuccess?.map((car) => car['id']),
      ['1', '2', '3'],
    );
    expect(cubit.state.recommendedHasMore, isFalse);
    await cubit.close();
  });

  test('keeps recommended data when loading more fails', () async {
    when(() => useCase(
          offset: 0,
          pageSize: HomeCubit.recommendedPageSize,
          country: null,
          city: null,
        )).thenAnswer(
      (_) async => const PaginatedResult(
        items: [
          {'id': '1'},
        ],
        nextOffset: 1,
        hasMore: true,
      ),
    );
    when(() => useCase(
          offset: 1,
          pageSize: HomeCubit.recommendedPageSize,
          country: null,
          city: null,
        )).thenThrow(Exception('offline'));
    final cubit = HomeCubit(useCase);

    await cubit.getHomeData();
    await cubit.loadMoreRecommended();

    expect(cubit.state.carsState.getDataWhenSuccess?.single['id'], '1');
    expect(cubit.state.recommendedLoadMoreError, contains('offline'));
    await cubit.close();
  });

  test('coalesces concurrent recommended load-more requests', () async {
    when(() => useCase(
          offset: 0,
          pageSize: HomeCubit.recommendedPageSize,
          country: null,
          city: null,
        )).thenAnswer(
      (_) async => const PaginatedResult(
        items: [
          {'id': '1'},
        ],
        nextOffset: 1,
        hasMore: true,
      ),
    );
    final nextPage = Completer<PaginatedResult<Map<String, dynamic>>>();
    when(() => useCase(
          offset: 1,
          pageSize: HomeCubit.recommendedPageSize,
          country: null,
          city: null,
        )).thenAnswer((_) => nextPage.future);
    final cubit = HomeCubit(useCase);

    await cubit.getHomeData();
    final firstRequest = cubit.loadMoreRecommended();
    final duplicateRequest = cubit.loadMoreRecommended();
    nextPage.complete(
      const PaginatedResult(
        items: [
          {'id': '2'},
        ],
        nextOffset: 2,
        hasMore: false,
      ),
    );
    await Future.wait([firstRequest, duplicateRequest]);

    verify(() => useCase(
          offset: 1,
          pageSize: HomeCubit.recommendedPageSize,
          country: null,
          city: null,
        )).called(1);
    await cubit.close();
  });

  test('refresh replaces the page and resets the offset', () async {
    var call = 0;
    when(() => useCase(
          offset: 0,
          pageSize: HomeCubit.recommendedPageSize,
          country: null,
          city: null,
        )).thenAnswer((_) async {
      call++;
      return PaginatedResult(
        items: [
          {'id': call.toString()},
        ],
        nextOffset: 1,
        hasMore: false,
      );
    });
    final cubit = HomeCubit(useCase);

    await cubit.getHomeData();
    await cubit.getHomeData(forceRefresh: true);

    expect(cubit.state.carsState.getDataWhenSuccess?.single['id'], '2');
    expect(cubit.state.recommendedNextOffset, 1);
    await cubit.close();
  });
}
