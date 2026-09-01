import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:wolfera/core/config/routing/router.dart';
import 'package:wolfera/core/config/theme/colors_app.dart';
import 'package:wolfera/core/config/theme/typography.dart';
import 'package:wolfera/core/utils/extensions/build_context.dart';
import 'package:wolfera/core/utils/responsive_padding.dart';
import 'package:wolfera/features/app/presentation/widgets/app_svg_picture.dart';
import 'package:wolfera/features/app/presentation/widgets/app_text.dart';
import 'package:wolfera/features/app/presentation/widgets/custom_appbar.dart';
import 'package:wolfera/features/app/presentation/widgets/refresh_list_widget.dart';
import 'package:wolfera/features/car_stores/data/repositories/seller_cars_repository.dart';
import 'package:wolfera/features/car_stores/domain/entities/car_publisher.dart';
import 'package:wolfera/features/car_stores/presentation/manager/car_stores_cubit.dart';
import 'package:wolfera/features/car_stores/presentation/widgets/car_store_card.dart';
import 'package:wolfera/features/car_stores/presentation/widgets/car_stores_filter_bar.dart';
import 'package:wolfera/features/car_stores/presentation/widgets/car_stores_skeleton.dart';
import 'package:wolfera/generated/assets.dart';

class CarStoresPage extends StatefulWidget {
  const CarStoresPage({super.key});

  @override
  State<CarStoresPage> createState() => _CarStoresPageState();
}

class _CarStoresPageState extends State<CarStoresPage>
    with AutomaticKeepAliveClientMixin {
  late final CarStoresCubit _cubit;

  @override
  void initState() {
    super.initState();
    _cubit = CarStoresCubit(repository: SellerCarsRepository())
      ..loadCarStores();
  }

  @override
  void dispose() {
    _cubit.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return BlocProvider.value(
      value: _cubit,
      child: Scaffold(
        appBar: const CustomAppbar(
          text: 'car_stores_title',
          automaticallyImplyLeading: false,
        ),
        body: BlocBuilder<CarStoresCubit, CarStoresState>(
          builder: (context, state) {
            return Column(
              children: [
                CarStoresFilterBar(
                  filter: state.filter,
                  totalCount: state.totalCount,
                  onChanged: _cubit.applyFilter,
                ),
                Expanded(
                  child: RefreshListWidget(
                    onRefresh: _cubit.refresh,
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 280),
                      reverseDuration: const Duration(milliseconds: 180),
                      switchInCurve: Curves.easeOutCubic,
                      transitionBuilder: (child, animation) => FadeTransition(
                        opacity: animation,
                        child: child,
                      ),
                      child: state.publishersState.when(
                        init: () => const _LoadingStoresState(
                          key: ValueKey('stores-loading'),
                        ),
                        loading: () => const _LoadingStoresState(
                          key: ValueKey('stores-loading'),
                        ),
                        loaded: (publishers) => _CarStoresList(
                          key: const ValueKey('stores-loaded'),
                          publishers: publishers,
                          hasMore: state.hasMore,
                          isLoadingMore: state.isLoadingMore,
                          paginationError: state.paginationError,
                          onLoadMore: _cubit.loadMore,
                          onRetry: _cubit.loadMore,
                          onTapPublisher: _openPublisherCars,
                        ),
                        empty: () => const _ScrollableState(
                          key: ValueKey('stores-empty'),
                          child: _EmptyStoresState(),
                        ),
                        error: (_) => _ScrollableState(
                          key: const ValueKey('stores-error'),
                          child: _ErrorStoresState(
                            onRetry: () => _cubit.loadCarStores(),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  void _openPublisherCars(CarPublisher publisher) {
    GRouter.router.pushNamed(
      GRouter.config.chatsRoutes.sellerProfile,
      extra: {
        'seller_id': publisher.id,
        'seller_name': publisher.name,
        'seller_avatar': publisher.avatarUrl,
      },
    );
  }

  @override
  bool get wantKeepAlive => true;
}

class _LoadingStoresState extends StatelessWidget {
  const _LoadingStoresState({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView(
      key: const PageStorageKey('car-stores-loading-list'),
      physics: const AlwaysScrollableScrollPhysics(),
      padding: HWEdgeInsets.only(top: 12, bottom: 92),
      children: const [CarStoresSkeleton()],
    );
  }
}

class _CarStoresList extends StatelessWidget {
  const _CarStoresList({
    super.key,
    required this.publishers,
    required this.hasMore,
    required this.isLoadingMore,
    required this.paginationError,
    required this.onLoadMore,
    required this.onRetry,
    required this.onTapPublisher,
  });

  final List<CarPublisher> publishers;
  final bool hasMore;
  final bool isLoadingMore;
  final String? paginationError;
  final VoidCallback onLoadMore;
  final VoidCallback onRetry;
  final ValueChanged<CarPublisher> onTapPublisher;

  @override
  Widget build(BuildContext context) {
    return NotificationListener<ScrollNotification>(
      onNotification: (notification) {
        if (notification.metrics.extentAfter < 520) onLoadMore();
        return false;
      },
      child: ListView.builder(
        key: const PageStorageKey('car-stores-list'),
        physics: const AlwaysScrollableScrollPhysics(),
        cacheExtent: 720,
        padding: HWEdgeInsets.only(top: 12, bottom: 92),
        itemCount: publishers.length + 1,
        itemBuilder: (context, index) {
          if (index == publishers.length) {
            return _PaginationFooter(
              isLoading: isLoadingMore,
              hasMore: hasMore,
              hasError: paginationError != null,
              onRetry: onRetry,
            );
          }
          final publisher = publishers[index];
          return _FadeInStoreCard(
            key: ValueKey(publisher.id),
            publisher: publisher,
            onTap: () => onTapPublisher(publisher),
          );
        },
      ),
    );
  }
}

class _FadeInStoreCard extends StatefulWidget {
  const _FadeInStoreCard({
    super.key,
    required this.publisher,
    required this.onTap,
  });

  final CarPublisher publisher;
  final VoidCallback onTap;

  @override
  State<_FadeInStoreCard> createState() => _FadeInStoreCardState();
}

class _FadeInStoreCardState extends State<_FadeInStoreCard> {
  bool _visible = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() => _visible = true);
    });
  }

  @override
  Widget build(BuildContext context) {
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    return RepaintBoundary(
      child: AnimatedOpacity(
        opacity: _visible || disableAnimations ? 1 : 0,
        duration: const Duration(milliseconds: 240),
        curve: Curves.easeOut,
        child: AnimatedSlide(
          offset: _visible || disableAnimations
              ? Offset.zero
              : const Offset(0, 0.025),
          duration: const Duration(milliseconds: 240),
          curve: Curves.easeOutCubic,
          child: CarStoreCard(
            publisher: widget.publisher,
            onTap: widget.onTap,
          ),
        ),
      ),
    );
  }
}

class _PaginationFooter extends StatelessWidget {
  const _PaginationFooter({
    required this.isLoading,
    required this.hasMore,
    required this.hasError,
    required this.onRetry,
  });

  final bool isLoading;
  final bool hasMore;
  final bool hasError;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const CarStoresSkeleton(itemCount: 2);
    }
    if (hasError) {
      return Padding(
        padding: HWEdgeInsets.only(left: 24, right: 24, top: 4, bottom: 14),
        child: OutlinedButton.icon(
          onPressed: onRetry,
          icon: const Icon(Icons.refresh_rounded),
          label: Text('retry_loading_more'.tr()),
          style: OutlinedButton.styleFrom(foregroundColor: AppColors.orange),
        ),
      );
    }
    return SizedBox(height: hasMore ? 18.h : 6.h);
  }
}

class _ScrollableState extends StatelessWidget {
  const _ScrollableState({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: HWEdgeInsets.only(left: 24, right: 24, bottom: 92),
      children: [
        SizedBox(height: MediaQuery.sizeOf(context).height * 0.17),
        Center(child: child),
      ],
    );
  }
}

class _EmptyStoresState extends StatelessWidget {
  const _EmptyStoresState();

  @override
  Widget build(BuildContext context) {
    return const _StoresMessageState(
      icon: Assets.svgCarDealer,
      title: 'car_stores_empty_title',
      subtitle: 'car_stores_empty_subtitle',
    );
  }
}

class _ErrorStoresState extends StatelessWidget {
  const _ErrorStoresState({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return _StoresMessageState(
      icon: Assets.svgInfoRect,
      title: 'failed_to_load_car_stores',
      subtitle: 'tryAgain',
      onRetry: onRetry,
    );
  }
}

class _StoresMessageState extends StatelessWidget {
  const _StoresMessageState({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.onRetry,
  });

  final String icon;
  final String title;
  final String subtitle;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 74.w,
          height: 74.w,
          decoration: BoxDecoration(
            color: AppColors.orange.withValues(alpha: 0.12),
            shape: BoxShape.circle,
          ),
          child: Center(
            child: AppSvgPicture(
              icon,
              width: 34.w,
              height: 34.h,
              color: AppColors.orange,
            ),
          ),
        ),
        18.verticalSpace,
        AppText(
          title,
          textAlign: TextAlign.center,
          style:
              context.textTheme.titleMedium!.s18.b.withColor(AppColors.white),
        ),
        8.verticalSpace,
        AppText(
          subtitle,
          textAlign: TextAlign.center,
          style: context.textTheme.bodyMedium!.s14.withColor(AppColors.grey),
        ),
        if (onRetry != null) ...[
          16.verticalSpace,
          FilledButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh_rounded),
            label: Text('tryAgain'.tr()),
            style: FilledButton.styleFrom(backgroundColor: AppColors.orange),
          ),
        ],
      ],
    );
  }
}
