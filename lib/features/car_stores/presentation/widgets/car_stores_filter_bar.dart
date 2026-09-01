import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:wolfera/core/config/theme/colors_app.dart';
import 'package:wolfera/core/constants/locations_data.dart';
import 'package:wolfera/core/utils/car_value_translator.dart';
import 'package:wolfera/core/utils/responsive_padding.dart';
import 'package:wolfera/features/car_stores/domain/entities/car_stores_filter.dart';

class CarStoresFilterBar extends StatefulWidget {
  const CarStoresFilterBar({
    super.key,
    required this.filter,
    required this.totalCount,
    required this.onChanged,
  });

  final CarStoresFilter filter;
  final int totalCount;
  final ValueChanged<CarStoresFilter> onChanged;

  @override
  State<CarStoresFilterBar> createState() => _CarStoresFilterBarState();
}

class _CarStoresFilterBarState extends State<CarStoresFilterBar> {
  late final TextEditingController _searchController;
  Timer? _searchDebounce;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController(text: widget.filter.searchQuery);
  }

  @override
  void didUpdateWidget(covariant CarStoresFilterBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.filter.searchQuery != _searchController.text) {
      _searchController.value = TextEditingValue(
        text: widget.filter.searchQuery,
        selection: TextSelection.collapsed(
          offset: widget.filter.searchQuery.length,
        ),
      );
    }
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.dark.shade700.withValues(alpha: 0.96),
        border: Border(
          bottom: BorderSide(
            color: AppColors.white.withValues(alpha: 0.07),
          ),
        ),
      ),
      child: Padding(
        padding: HWEdgeInsets.only(top: 8, bottom: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: HWEdgeInsetsDirectional.only(start: 14, end: 14),
              child: _SearchField(
                controller: _searchController,
                onChanged: _onSearchChanged,
                onClear: _clearSearch,
              ),
            ),
            10.verticalSpace,
            SizedBox(
              height: 38.h,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: HWEdgeInsetsDirectional.only(start: 14, end: 14),
                children: [
                  _StoreFilterChip(
                    icon: Icons.public_rounded,
                    label: _countryLabel(),
                    isActive: widget.filter.country != null,
                    onTap: _selectCountry,
                  ),
                  8.horizontalSpace,
                  _StoreFilterChip(
                    icon: Icons.location_city_rounded,
                    label: _cityLabel(),
                    isActive: widget.filter.city != null,
                    onTap: _selectCity,
                  ),
                  8.horizontalSpace,
                  _StoreFilterChip(
                    icon: Icons.directions_car_filled_rounded,
                    label: widget.filter.minimumCars > 1
                        ? '${widget.filter.minimumCars}+ ${'cars'.tr()}'
                        : 'cars_count'.tr(),
                    isActive: widget.filter.minimumCars > 1,
                    onTap: _selectMinimumCars,
                  ),
                  8.horizontalSpace,
                  _StoreFilterChip(
                    icon: Icons.swap_vert_rounded,
                    label: _sortLabel(widget.filter.sort),
                    isActive: widget.filter.sort != CarStoresSort.newest,
                    onTap: _selectSort,
                  ),
                  8.horizontalSpace,
                  _StoreFilterChip(
                    icon: Icons.verified_rounded,
                    label: 'verified_dealers'.tr(),
                    isActive: widget.filter.dealersOnly,
                    onTap: () => widget.onChanged(
                      widget.filter.copyWith(
                        dealersOnly: !widget.filter.dealersOnly,
                      ),
                    ),
                  ),
                  if (widget.filter.hasActiveFilters) ...[
                    8.horizontalSpace,
                    _StoreFilterChip(
                      icon: Icons.restart_alt_rounded,
                      label: 'clear_filters'.tr(),
                      isDestructive: true,
                      onTap: () => widget.onChanged(const CarStoresFilter()),
                    ),
                  ],
                ],
              ),
            ),
            if (widget.totalCount > 0) ...[
              9.verticalSpace,
              Padding(
                padding: HWEdgeInsetsDirectional.only(start: 16, end: 16),
                child: Text(
                  'stores_results_count'.tr(args: ['${widget.totalCount}']),
                  style: TextStyle(
                    color: AppColors.grey,
                    fontSize: 12.sp,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  void _onSearchChanged(String value) {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 350), () {
      widget.onChanged(widget.filter.copyWith(searchQuery: value.trim()));
    });
  }

  void _clearSearch() {
    _searchDebounce?.cancel();
    _searchController.clear();
    widget.onChanged(widget.filter.copyWith(searchQuery: ''));
  }

  String _countryLabel() {
    final country = LocationsData.findByName(widget.filter.country);
    return country?.translatedName ?? 'Country'.tr();
  }

  String _cityLabel() {
    final city = widget.filter.city;
    if (city == null) return 'city'.tr();
    return CarValueTranslator.translateCity(
      city,
      country: widget.filter.country,
    );
  }

  Future<void> _selectCountry() async {
    final allCountries = LocationsData.countries;
    final country = await _showOptionsSheet<CountryOption>(
      title: 'filter_by_country'.tr(),
      values: allCountries,
      selected:
          LocationsData.findByName(widget.filter.country) ?? allCountries.first,
      labelBuilder: (country) => country.code == LocationsData.worldwideCode
          ? 'all_countries'.tr()
          : country.translatedName,
    );
    if (!mounted || country == null) return;
    final isAll = country.code == LocationsData.worldwideCode;
    widget.onChanged(
      widget.filter.copyWith(
        country: isAll ? null : country.name,
        clearCountry: isAll,
        clearCity: true,
      ),
    );
  }

  Future<void> _selectCity() async {
    var country = LocationsData.findByName(widget.filter.country);
    if (country == null) {
      await _selectCountry();
      country = LocationsData.findByName(widget.filter.country);
      return;
    }
    final city = await _showOptionsSheet<String>(
      title: 'filter_by_city'.tr(),
      values: ['', ...country.secondLevel],
      selected: widget.filter.city ?? '',
      labelBuilder: (value) => value.isEmpty
          ? 'all_cities'.tr()
          : CarValueTranslator.translateCity(value, country: country!.name),
    );
    if (!mounted || city == null) return;
    widget.onChanged(
      widget.filter.copyWith(
        city: city,
        clearCity: city.isEmpty,
      ),
    );
  }

  Future<void> _selectMinimumCars() async {
    final minimum = await _showOptionsSheet<int>(
      title: 'minimum_cars'.tr(),
      values: const [1, 3, 5, 10],
      selected: widget.filter.minimumCars,
      labelBuilder: (value) => value == 1
          ? 'any_cars_count'.tr()
          : 'cars_or_more'.tr(args: ['$value']),
    );
    if (!mounted || minimum == null) return;
    widget.onChanged(widget.filter.copyWith(minimumCars: minimum));
  }

  Future<void> _selectSort() async {
    final sort = await _showOptionsSheet<CarStoresSort>(
      title: 'sort_by'.tr(),
      values: CarStoresSort.values,
      selected: widget.filter.sort,
      labelBuilder: _sortLabel,
    );
    if (!mounted || sort == null) return;
    widget.onChanged(widget.filter.copyWith(sort: sort));
  }

  String _sortLabel(CarStoresSort sort) => switch (sort) {
        CarStoresSort.newest => 'newest'.tr(),
        CarStoresSort.carsCountHigh => 'most_cars'.tr(),
        CarStoresSort.carsCountLow => 'fewest_cars'.tr(),
        CarStoresSort.name => 'store_name'.tr(),
      };

  Future<T?> _showOptionsSheet<T>({
    required String title,
    required List<T> values,
    required T selected,
    required String Function(T value) labelBuilder,
  }) async {
    final result = await showModalBottomSheet<T>(
      context: context,
      backgroundColor: AppColors.dark.shade700,
      showDragHandle: true,
      isScrollControlled: true,
      constraints: BoxConstraints(maxHeight: 0.72.sh),
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: HWEdgeInsets.only(left: 20, right: 20, bottom: 8),
              child: Text(
                title,
                style: TextStyle(
                  color: AppColors.white,
                  fontSize: 18.sp,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            Flexible(
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: values.length,
                itemBuilder: (context, index) {
                  final value = values[index];
                  final isSelected = value == selected;
                  return ListTile(
                    onTap: () => Navigator.of(sheetContext).pop(value),
                    title: Text(
                      labelBuilder(value),
                      style: TextStyle(
                        color: isSelected ? AppColors.orange : AppColors.white,
                        fontWeight:
                            isSelected ? FontWeight.w700 : FontWeight.w500,
                      ),
                    ),
                    trailing: isSelected
                        ? const Icon(
                            Icons.check_circle_rounded,
                            color: AppColors.orange,
                          )
                        : null,
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
    return result;
  }
}

class _SearchField extends StatelessWidget {
  const _SearchField({
    required this.controller,
    required this.onChanged,
    required this.onClear,
  });

  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<TextEditingValue>(
      valueListenable: controller,
      builder: (context, value, _) => TextField(
        controller: controller,
        onChanged: onChanged,
        textInputAction: TextInputAction.search,
        style: TextStyle(color: AppColors.white, fontSize: 14.sp),
        decoration: InputDecoration(
          hintText: 'search_car_stores'.tr(),
          hintStyle: TextStyle(color: AppColors.grey, fontSize: 14.sp),
          prefixIcon: const Icon(Icons.search_rounded, color: AppColors.grey),
          suffixIcon: value.text.isEmpty
              ? null
              : IconButton(
                  onPressed: onClear,
                  icon: const Icon(Icons.close_rounded, color: AppColors.grey),
                ),
          filled: true,
          fillColor: AppColors.dark.shade600,
          contentPadding: HWEdgeInsets.symmetric(horizontal: 14, vertical: 12),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(13.r),
            borderSide: BorderSide.none,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(13.r),
            borderSide: BorderSide(
              color: AppColors.white.withValues(alpha: 0.07),
            ),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(13.r),
            borderSide: const BorderSide(color: AppColors.orange),
          ),
        ),
      ),
    );
  }
}

class _StoreFilterChip extends StatelessWidget {
  const _StoreFilterChip({
    required this.icon,
    required this.label,
    required this.onTap,
    this.isActive = false,
    this.isDestructive = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool isActive;
  final bool isDestructive;

  @override
  Widget build(BuildContext context) {
    final foreground = isDestructive
        ? AppColors.red
        : isActive
            ? AppColors.orange
            : AppColors.whiteLess;
    return Material(
      color: isDestructive
          ? AppColors.red.withValues(alpha: 0.08)
          : isActive
              ? AppColors.orange.withValues(alpha: 0.13)
              : AppColors.dark.shade600,
      borderRadius: BorderRadius.circular(20.r),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20.r),
        child: Container(
          padding: HWEdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20.r),
            border: Border.all(
              color: foreground.withValues(alpha: isActive ? 0.55 : 0.16),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 16.r, color: foreground),
              6.horizontalSpace,
              Text(
                label,
                style: TextStyle(
                  color: foreground,
                  fontSize: 12.sp,
                  fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
