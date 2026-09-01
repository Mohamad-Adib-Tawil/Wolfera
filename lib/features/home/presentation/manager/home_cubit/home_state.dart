part of 'home_cubit.dart';

@immutable
class HomeState {
  const HomeState({
    this.carsState = const PageState.init(),
    this.rentalCarsState = const PageState.init(),
    this.isRecommendedLoading = false,
    this.isRecommendedRefreshing = false,
    this.isRecommendedLoadingMore = false,
    this.recommendedHasMore = true,
    this.recommendedNextOffset = 0,
    this.recommendedLoadMoreError,
  });

  final PageState<List<Map<String, dynamic>>> carsState;
  final PageState<List<Map<String, dynamic>>> rentalCarsState;
  final bool isRecommendedLoading;
  final bool isRecommendedRefreshing;
  final bool isRecommendedLoadingMore;
  final bool recommendedHasMore;
  final int recommendedNextOffset;
  final String? recommendedLoadMoreError;

  List<Object?> get props => [
        carsState,
        rentalCarsState,
        isRecommendedLoading,
        isRecommendedRefreshing,
        isRecommendedLoadingMore,
        recommendedHasMore,
        recommendedNextOffset,
        recommendedLoadMoreError,
      ];

  HomeState copyWith({
    PageState<List<Map<String, dynamic>>>? carsState,
    PageState<List<Map<String, dynamic>>>? rentalCarsState,
    bool? isRecommendedLoading,
    bool? isRecommendedRefreshing,
    bool? isRecommendedLoadingMore,
    bool? recommendedHasMore,
    int? recommendedNextOffset,
    Object? recommendedLoadMoreError = _unset,
  }) {
    return HomeState(
      carsState: carsState ?? this.carsState,
      rentalCarsState: rentalCarsState ?? this.rentalCarsState,
      isRecommendedLoading: isRecommendedLoading ?? this.isRecommendedLoading,
      isRecommendedRefreshing:
          isRecommendedRefreshing ?? this.isRecommendedRefreshing,
      isRecommendedLoadingMore:
          isRecommendedLoadingMore ?? this.isRecommendedLoadingMore,
      recommendedHasMore: recommendedHasMore ?? this.recommendedHasMore,
      recommendedNextOffset:
          recommendedNextOffset ?? this.recommendedNextOffset,
      recommendedLoadMoreError: identical(recommendedLoadMoreError, _unset)
          ? this.recommendedLoadMoreError
          : recommendedLoadMoreError as String?,
    );
  }
}

const _unset = Object();
