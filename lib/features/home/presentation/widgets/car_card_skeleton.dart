import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:wolfera/core/config/theme/colors_app.dart';
import 'package:wolfera/features/app/presentation/widgets/shimmer_loading.dart';

class CarCardSkeleton extends StatelessWidget {
  const CarCardSkeleton({super.key, this.fullWidth = false});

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
          Container(
            height: 140.h,
            width: double.infinity,
            decoration: BoxDecoration(
              color: AppColors.greyStroke.withValues(alpha: 0.30),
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
                _SkeletonBar(
                  width: fullWidth ? 180.w : 140.w,
                  height: 12.h,
                ),
                8.verticalSpace,
                Row(
                  children: [
                    _SkeletonBar(width: 80.w, height: 10.h),
                    10.horizontalSpace,
                    _SkeletonBar(width: 60.w, height: 10.h),
                    const Spacer(),
                    _SkeletonBar(width: 70.w, height: 12.h),
                  ],
                ),
                8.verticalSpace,
                _SkeletonBar(width: 120.w, height: 10.h),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class FadingCarCardSkeleton extends StatefulWidget {
  const FadingCarCardSkeleton({super.key, this.fullWidth = false});

  final bool fullWidth;

  @override
  State<FadingCarCardSkeleton> createState() => _FadingCarCardSkeletonState();
}

class _FadingCarCardSkeletonState extends State<FadingCarCardSkeleton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _opacity;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 850),
    )..repeat(reverse: true);
    _opacity = Tween<double>(begin: 0.55, end: 1).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: FadeTransition(
        opacity: _opacity,
        child: Shimmer(
          linearGradient: LinearGradient(
            colors: [
              AppColors.primary.withValues(alpha: 0.08),
              AppColors.primary.withValues(alpha: 0.18),
              AppColors.primary.withValues(alpha: 0.08),
            ],
            stops: const [0.1, 0.3, 0.4],
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
          ),
          child: ShimmerLoading(
            isLoading: true,
            child: CarCardSkeleton(fullWidth: widget.fullWidth),
          ),
        ),
      ),
    );
  }
}

class _SkeletonBar extends StatelessWidget {
  const _SkeletonBar({required this.width, required this.height});

  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: AppColors.greyStroke.withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(6.r),
      ),
    );
  }
}
