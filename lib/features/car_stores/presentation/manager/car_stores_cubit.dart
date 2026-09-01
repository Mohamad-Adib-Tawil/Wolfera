import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:wolfera/common/models/page_state/page_state.dart';
import 'package:wolfera/features/car_stores/data/repositories/seller_cars_repository.dart';
import 'package:wolfera/features/car_stores/domain/entities/car_publisher.dart';
import 'package:wolfera/features/car_stores/domain/entities/car_stores_filter.dart';

class CarStoresState extends Equatable {
  const CarStoresState({
    this.publishersState = const PageState.init(),
    this.filter = const CarStoresFilter(),
    this.totalCount = 0,
    this.nextOffset = 0,
    this.hasMore = true,
    this.isLoadingMore = false,
    this.isRefreshing = false,
    this.paginationError,
  });

  final PageState<List<CarPublisher>> publishersState;
  final CarStoresFilter filter;
  final int totalCount;
  final int nextOffset;
  final bool hasMore;
  final bool isLoadingMore;
  final bool isRefreshing;
  final String? paginationError;

  List<CarPublisher> get publishers =>
      publishersState.getDataWhenSuccess ?? const [];

  CarStoresState copyWith({
    PageState<List<CarPublisher>>? publishersState,
    CarStoresFilter? filter,
    int? totalCount,
    int? nextOffset,
    bool? hasMore,
    bool? isLoadingMore,
    bool? isRefreshing,
    String? paginationError,
    bool clearPaginationError = false,
  }) {
    return CarStoresState(
      publishersState: publishersState ?? this.publishersState,
      filter: filter ?? this.filter,
      totalCount: totalCount ?? this.totalCount,
      nextOffset: nextOffset ?? this.nextOffset,
      hasMore: hasMore ?? this.hasMore,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      isRefreshing: isRefreshing ?? this.isRefreshing,
      paginationError:
          clearPaginationError ? null : paginationError ?? this.paginationError,
    );
  }

  @override
  List<Object?> get props => [
        publishersState,
        filter,
        totalCount,
        nextOffset,
        hasMore,
        isLoadingMore,
        isRefreshing,
        paginationError,
      ];
}

class CarStoresCubit extends Cubit<CarStoresState> {
  CarStoresCubit({required SellerCarsRepository repository})
      : _repository = repository,
        super(const CarStoresState());

  static const int pageSize = 12;

  final SellerCarsRepository _repository;
  int _requestVersion = 0;

  Future<void> loadCarStores({bool showSkeleton = true}) async {
    final requestVersion = ++_requestVersion;
    final activeFilter = state.filter;
    final hasCachedItems = state.publishers.isNotEmpty;

    if (showSkeleton || !hasCachedItems) {
      emit(
        state.copyWith(
          publishersState: const PageState.loading(),
          totalCount: 0,
          nextOffset: 0,
          hasMore: true,
          isLoadingMore: false,
          isRefreshing: false,
          clearPaginationError: true,
        ),
      );
    } else {
      emit(
        state.copyWith(
          isRefreshing: true,
          isLoadingMore: false,
          clearPaginationError: true,
        ),
      );
    }

    try {
      final page = await _repository.fetchCarPublishers(
        offset: 0,
        limit: pageSize,
        filter: activeFilter,
      );
      if (isClosed || requestVersion != _requestVersion) return;

      emit(
        state.copyWith(
          publishersState: page.items.isEmpty
              ? const PageState.empty()
              : PageState.loaded(data: page.items),
          totalCount: page.totalCount,
          nextOffset: page.items.length,
          hasMore: page.hasMore,
          isRefreshing: false,
          clearPaginationError: true,
        ),
      );
    } catch (error) {
      if (isClosed || requestVersion != _requestVersion) return;
      if (hasCachedItems && !showSkeleton) {
        emit(
          state.copyWith(
            isRefreshing: false,
            paginationError: error.toString(),
          ),
        );
        return;
      }
      emit(
        state.copyWith(
          publishersState: PageState.error(
            exception: error is Exception ? error : Exception(error.toString()),
          ),
          isRefreshing: false,
        ),
      );
    }
  }

  Future<void> refresh() => loadCarStores(showSkeleton: false);

  Future<void> applyFilter(CarStoresFilter filter) async {
    if (filter == state.filter) return;
    emit(state.copyWith(filter: filter));
    await loadCarStores();
  }

  Future<void> loadMore() async {
    if (state.isLoadingMore || !state.hasMore || state.publishers.isEmpty) {
      return;
    }

    final requestVersion = _requestVersion;
    final currentItems = state.publishers;
    emit(
      state.copyWith(
        isLoadingMore: true,
        clearPaginationError: true,
      ),
    );

    try {
      final page = await _repository.fetchCarPublishers(
        offset: state.nextOffset,
        limit: pageSize,
        filter: state.filter,
      );
      if (isClosed || requestVersion != _requestVersion) return;

      final existingIds = currentItems.map((item) => item.id).toSet();
      final newItems = page.items
          .where((item) => existingIds.add(item.id))
          .toList(growable: false);
      emit(
        state.copyWith(
          publishersState: PageState.loaded(
            data: [...currentItems, ...newItems],
          ),
          totalCount: page.totalCount,
          nextOffset: state.nextOffset + page.items.length,
          hasMore: page.hasMore,
          isLoadingMore: false,
          clearPaginationError: true,
        ),
      );
    } catch (error) {
      if (isClosed || requestVersion != _requestVersion) return;
      emit(
        state.copyWith(
          isLoadingMore: false,
          paginationError: error.toString(),
        ),
      );
    }
  }
}
