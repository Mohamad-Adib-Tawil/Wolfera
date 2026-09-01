import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:wolfera/core/config/theme/colors_app.dart';
import 'package:wolfera/core/utils/money_formatter.dart';
import 'package:wolfera/core/constants/currencies.dart';
import 'package:get_it/get_it.dart';
import 'package:wolfera/features/app/domin/repositories/prefs_repository.dart';
import 'package:wolfera/features/app/presentation/widgets/app_text.dart';
import 'package:wolfera/features/home/presentation/widgets/car_mini_details_card_widget.dart';
import 'package:wolfera/features/app/presentation/widgets/shimmer_loading.dart';
import 'package:wolfera/features/search_and_filteration/presentation/manager/search_cubit/search_cubit.dart';
import 'package:wolfera/core/utils/car_value_translator.dart';

class SearchResultsVerticalList extends StatefulWidget {
  const SearchResultsVerticalList({
    super.key,
    required this.searchCubit,
    this.bottomPadding = 0,
  });

  final SearchCubit searchCubit;
  final double bottomPadding;

  @override
  State<SearchResultsVerticalList> createState() =>
      _SearchResultsVerticalListState();
}

class _SkeletonCarMiniCard extends StatelessWidget {
  const _SkeletonCarMiniCard({this.fullWidth = false});

  final bool fullWidth;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 215.h,
      width: fullWidth ? double.infinity : 320.w,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(color: AppColors.greyStroke, width: 1.5.r),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // صورة السيارة (Placeholder)
          Container(
            height: 140.h,
            width: double.infinity,
            decoration: BoxDecoration(
              color: AppColors.greyStroke.withOpacity(0.3),
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(12.r),
                topRight: Radius.circular(12.r),
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 8.h),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _bar(width: fullWidth ? 180.w : 140.w, height: 12.h),
                8.verticalSpace,
                Row(
                  children: [
                    _bar(width: 80.w, height: 10.h),
                    10.horizontalSpace,
                    _bar(width: 60.w, height: 10.h),
                    const Spacer(),
                    _bar(width: 70.w, height: 12.h),
                  ],
                ),
                8.verticalSpace,
                _bar(width: 120.w, height: 10.h),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _bar({required double width, required double height}) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: AppColors.greyStroke.withOpacity(0.35),
        borderRadius: BorderRadius.circular(6.r),
      ),
    );
  }
}

class _SearchResultsVerticalListState extends State<SearchResultsVerticalList> {
  @override
  Widget build(BuildContext context) {
    return BlocBuilder<SearchCubit, SearchState>(
      bloc: widget.searchCubit,
      builder: (context, state) {
        Widget content;
        if (state.isSearching) {
          // سكلتون احترافي أثناء التحميل
          content = SliverToBoxAdapter(
            child: Shimmer(
              linearGradient: LinearGradient(
                colors: [
                  AppColors.primary.withOpacity(0.08),
                  AppColors.primary.withOpacity(0.16),
                  AppColors.primary.withOpacity(0.08),
                ],
                stops: const [0.1, 0.3, 0.4],
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
              ),
              child: Padding(
                padding: EdgeInsets.only(bottom: widget.bottomPadding),
                child: Column(
                  children: List.generate(4, (index) {
                    return Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: 12.w,
                        vertical: 6.h,
                      ),
                      child: const ShimmerLoading(
                        isLoading: true,
                        child: _SkeletonCarMiniCard(fullWidth: true),
                      ),
                    );
                  }),
                ),
              ),
            ),
          );
        } else if (state.searchError != null && state.searchError!.isNotEmpty) {
          content = SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.only(top: 12.h, bottom: widget.bottomPadding),
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AppText(state.searchError!, translation: false),
                    TextButton(
                      onPressed: widget.searchCubit.searchCars,
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              ),
            ),
          );
        } else {
          final list = state.searchResults;
          if (list.isEmpty) {
            content = SliverToBoxAdapter(
              child: Padding(
                padding:
                    EdgeInsets.only(top: 12.h, bottom: widget.bottomPadding),
                child: const Center(
                  child: AppText('no_cars_found'),
                ),
              ),
            );
          } else {
            content = SliverMainAxisGroup(
              slivers: [
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(
                    12.w,
                    8.h,
                    12.w,
                    widget.bottomPadding,
                  ),
                  sliver: SliverList.builder(
                    itemCount: list.length,
                    itemBuilder: (context, index) {
                      final car = list[index];

                      final imageUrls =
                          (car['image_urls'] as List?)?.cast<dynamic>() ??
                              const [];
                      final mainImage = car['main_image_url']?.toString();
                      final imageUrl = imageUrls.isNotEmpty
                          ? imageUrls.first?.toString()
                          : mainImage;

                      final titleParts = [
                        car['year']?.toString(),
                        car['brand']?.toString(),
                        car['model']?.toString(),
                      ];
                      final title = titleParts
                          .where((e) => e != null && e.isNotEmpty)
                          .join(' ');
                      final rawSpec1 = car['body_type']?.toString();
                      final spec1 = rawSpec1 != null
                          ? CarValueTranslator.translateBodyType(rawSpec1)
                          : car['engine_capacity']?.toString();
                      final rawSpec2 = car['transmission']?.toString();
                      final spec2 = rawSpec2 != null
                          ? CarValueTranslator.translateTransmission(rawSpec2)
                          : null;
                      final mileageVal = car['mileage']?.toString();
                      // Pass raw mileage only; BottomSectionCarMiniDetailsCard appends the localized unit
                      final mileage =
                          (mileageVal != null && mileageVal.isNotEmpty)
                              ? mileageVal
                              : null;
                      final rawFuel = car['fuel_type']?.toString();
                      final fuel = rawFuel != null
                          ? CarValueTranslator.translateFuelType(rawFuel)
                          : null;
                      // Build translated location: prefer city + translated country, else translated parts
                      final city = car['city']?.toString();
                      final countryRaw = car['country']?.toString();
                      final locationRaw = car['location']?.toString();
                      String? location;
                      if (city != null &&
                          city.isNotEmpty &&
                          countryRaw != null &&
                          countryRaw.isNotEmpty) {
                        final c =
                            CarValueTranslator.translateCountry(countryRaw);
                        final tCity = CarValueTranslator.translateCity(city,
                            country: countryRaw);
                        location =
                            '${tCity.isNotEmpty ? tCity : city}, ${c != '-' ? c : countryRaw}';
                      } else if (countryRaw != null && countryRaw.isNotEmpty) {
                        final c =
                            CarValueTranslator.translateCountry(countryRaw);
                        location = c != '-' ? c : countryRaw;
                      } else if (city != null && city.isNotEmpty) {
                        final tCity = CarValueTranslator.translateCity(city,
                            country: countryRaw);
                        location = tCity.isNotEmpty ? tCity : city;
                      } else if (locationRaw != null &&
                          locationRaw.isNotEmpty) {
                        // Treat generic 'location' as a possible city/region first
                        final tCity = CarValueTranslator.translateCity(
                            locationRaw,
                            country: countryRaw);
                        if (countryRaw != null && countryRaw.isNotEmpty) {
                          final c =
                              CarValueTranslator.translateCountry(countryRaw);
                          location =
                              '${tCity.isNotEmpty ? tCity : locationRaw}, ${c != '-' ? c : countryRaw}';
                        } else {
                          location = tCity.isNotEmpty ? tCity : locationRaw;
                        }
                      }
                      final priceVal = car['price']?.toString();
                      // Resolve display currency symbol: car's own symbol OR user's preferred/location default
                      final prefs = GetIt.I<PrefsRepository>();
                      final preferredCode = prefs.selectedCurrencyCode;
                      final defaultCode = prefs.isWorldwide
                          ? 'USD'
                          : CurrenciesData.codeForCountry(
                              prefs.selectedCountryCode);
                      final fallbackSymbol = (CurrenciesData.findByCode(
                                  preferredCode ?? defaultCode) ??
                              CurrenciesData.defaultCurrency())
                          .symbol;
                      final carCurrencyRaw = car['currency']?.toString();
                      final currency =
                          (carCurrencyRaw != null && carCurrencyRaw.isNotEmpty)
                              ? carCurrencyRaw
                              : fallbackSymbol;
                      final lt = car['listing_type']?.toString().toLowerCase();
                      String? price;
                      if (lt == 'rent' || lt == 'both') {
                        final candidates = [
                          ['rental_price_per_day', 'day'],
                          ['rental_price_per_week', 'week'],
                          ['rental_price_per_month', 'month'],
                          ['rental_price_per_3months', '3 months'],
                          ['rental_price_per_6months', '6 months'],
                          ['rental_price_per_year', 'year'],
                        ];
                        for (final c in candidates) {
                          final raw = car[c[0]];
                          if (raw != null) {
                            final num? v =
                                raw is num ? raw : num.tryParse(raw.toString());
                            if (v != null) {
                              final compact =
                                  MoneyFormatter.compact(v, symbol: currency);
                              final period = c[1];
                              price = compact != null
                                  ? '$compact / ${period.tr()}'
                                  : null;
                              break;
                            }
                          }
                        }
                        if (price == null && lt == 'both') {
                          price = MoneyFormatter.compactFromString(priceVal,
                              symbol: currency);
                        }
                      } else {
                        price = MoneyFormatter.compactFromString(priceVal,
                            symbol: currency);
                      }

                      return Padding(
                        key: ValueKey(car['id']?.toString() ?? index),
                        padding: EdgeInsets.only(
                          bottom: index == list.length - 1 ? 0 : 12.h,
                        ),
                        child: RepaintBoundary(
                          child: CarMiniDetailsCardWidget(
                            fullWidth: true,
                            image: imageUrl,
                            title: title.isNotEmpty ? title : null,
                            spec1: spec1,
                            spec2: spec2,
                            mileage: mileage,
                            fuel: fuel,
                            location: location,
                            price: price,
                            carData: car,
                          ),
                        ),
                      );
                    },
                  ),
                ),
                if (state.isLoadingMore || state.loadMoreError != null)
                  SliverToBoxAdapter(
                    child: SizedBox(
                      height: 72.h,
                      child: Center(
                        child: state.isLoadingMore
                            ? const SizedBox.square(
                                dimension: 24,
                                child:
                                    CircularProgressIndicator(strokeWidth: 2),
                              )
                            : TextButton.icon(
                                onPressed: widget.searchCubit.retryLoadMore,
                                icon: const Icon(Icons.refresh),
                                label: const Text('Retry loading more'),
                              ),
                      ),
                    ),
                  ),
              ],
            );
          }
        }
        return content;
      },
    );
  }
}
