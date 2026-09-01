import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:wolfera/core/config/theme/colors_app.dart';

class CarImageViewer extends StatelessWidget {
  final String imagePath;
  const CarImageViewer({
    super.key,
    this.width = 350,
    this.height = 176,
    this.isSelected = false,
    required this.imagePath,
    this.heroTag,
  });
  final double width;
  final double height;
  final bool isSelected;
  final String? heroTag;

  @override
  Widget build(BuildContext context) {
    // Check if image is a network URL or local asset
    final isNetworkImage =
        imagePath.startsWith('http://') || imagePath.startsWith('https://');
    final pixelRatio = MediaQuery.devicePixelRatioOf(context);
    final cacheWidth = (width.w * pixelRatio).round();
    final cacheHeight = (height.h * pixelRatio).round();

    final imageWidget = Container(
      alignment: Alignment.center,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10).r,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(10).r,
        child: isNetworkImage
            ? CachedNetworkImage(
                imageUrl: imagePath,
                width: width.w,
                height: height.h,
                fit: BoxFit.cover,
                memCacheWidth: cacheWidth,
                memCacheHeight: cacheHeight,
                maxWidthDiskCache: cacheWidth,
                maxHeightDiskCache: cacheHeight,
                placeholder: (_, __) => Container(
                  width: width.w,
                  height: height.h,
                  color: AppColors.greyStroke,
                  child: const Center(child: CircularProgressIndicator()),
                ),
                errorWidget: (_, __, ___) => Container(
                  width: width.w,
                  height: height.h,
                  color: AppColors.greyStroke,
                  child: const Icon(Icons.error, color: Colors.red),
                ),
              )
            : Image.asset(
                imagePath,
                width: width.w,
                height: height.h,
                fit: BoxFit.cover,
              ),
      ),
    );
    if (heroTag != null && heroTag!.isNotEmpty) {
      return Hero(tag: heroTag!, child: imageWidget);
    }
    return imageWidget;
  }
}
