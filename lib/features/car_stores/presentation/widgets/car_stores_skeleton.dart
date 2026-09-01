import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:shimmer/shimmer.dart';
import 'package:wolfera/core/config/theme/colors_app.dart';
import 'package:wolfera/core/utils/responsive_padding.dart';

class CarStoresSkeleton extends StatelessWidget {
  const CarStoresSkeleton({
    super.key,
    this.itemCount = 4,
  });

  final int itemCount;

  @override
  Widget build(BuildContext context) {
    return Shimmer.fromColors(
      baseColor: AppColors.dark.shade600,
      highlightColor: AppColors.dark.shade400,
      period: const Duration(milliseconds: 1150),
      child: Column(
        children: List.generate(
          itemCount,
          (_) => Padding(
            padding: HWEdgeInsetsDirectional.only(
              start: 14,
              end: 14,
              bottom: 12,
            ),
            child: const _StoreCardPlaceholder(),
          ),
        ),
      ),
    );
  }
}

class _StoreCardPlaceholder extends StatelessWidget {
  const _StoreCardPlaceholder();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 142.h,
      padding: HWEdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.dark.shade600,
        borderRadius: BorderRadius.circular(10.r),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 60.w,
                height: 60.w,
                decoration: const BoxDecoration(
                  color: AppColors.white,
                  shape: BoxShape.circle,
                ),
              ),
              14.horizontalSpace,
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const _Line(widthFactor: 0.62, height: 15),
                    10.verticalSpace,
                    const _Line(widthFactor: 0.42, height: 11),
                    8.verticalSpace,
                    const _Line(widthFactor: 0.54, height: 10),
                  ],
                ),
              ),
              12.horizontalSpace,
              Container(
                width: 34.w,
                height: 34.w,
                decoration: BoxDecoration(
                  color: AppColors.white,
                  borderRadius: BorderRadius.circular(8.r),
                ),
              ),
            ],
          ),
          15.verticalSpace,
          Row(
            children: [
              const Expanded(child: _Line(widthFactor: 0.7, height: 11)),
              22.horizontalSpace,
              ...List.generate(
                3,
                (_) => Padding(
                  padding: HWEdgeInsetsDirectional.only(start: 4),
                  child: Container(
                    width: 35.w,
                    height: 35.w,
                    decoration: BoxDecoration(
                      color: AppColors.white,
                      borderRadius: BorderRadius.circular(7.r),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Line extends StatelessWidget {
  const _Line({required this.widthFactor, required this.height});

  final double widthFactor;
  final double height;

  @override
  Widget build(BuildContext context) {
    return FractionallySizedBox(
      widthFactor: widthFactor,
      child: Container(
        height: height.h,
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(20.r),
        ),
      ),
    );
  }
}
