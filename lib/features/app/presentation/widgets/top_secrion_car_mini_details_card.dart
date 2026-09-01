import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:wolfera/core/config/theme/colors_app.dart';
import 'package:wolfera/features/app/presentation/widgets/favorate_icon_widget.dart';
import 'package:wolfera/generated/assets.dart';

class TopSecrionCarMiniDetailsCard extends StatelessWidget {
  const TopSecrionCarMiniDetailsCard({
    super.key,
    required this.isFaviorateIcon,
    this.image,
    this.carData,
  });
  final String? image;
  final bool isFaviorateIcon;
  final Map<String, dynamic>? carData;

  @override
  Widget build(BuildContext context) {
    final isNetworkImage = image != null &&
        (image!.startsWith('http://') || image!.startsWith('https://'));
    return ClipRRect(
      borderRadius: BorderRadius.only(
        topLeft: Radius.circular(12.r),
        topRight: Radius.circular(12.r),
      ),
      child: SizedBox(
        height: 120.h,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final pixelRatio = MediaQuery.devicePixelRatioOf(context);
            final cacheWidth = (constraints.maxWidth * pixelRatio).round();
            final cacheHeight = (constraints.maxHeight * pixelRatio).round();
            return Stack(
              fit: StackFit.expand,
              children: [
                if (isNetworkImage)
                  CachedNetworkImage(
                    imageUrl: image!,
                    fit: BoxFit.cover,
                    memCacheWidth: cacheWidth,
                    memCacheHeight: cacheHeight,
                    maxWidthDiskCache: cacheWidth,
                    maxHeightDiskCache: cacheHeight,
                    placeholder: (_, __) => ColoredBox(
                      color: AppColors.grey.withValues(alpha: 0.2),
                    ),
                    errorWidget: (_, __, ___) => Image.asset(
                      Assets.imagesCar2,
                      fit: BoxFit.cover,
                    ),
                  )
                else
                  Image.asset(
                    image ?? Assets.imagesCar2,
                    fit: BoxFit.cover,
                  ),
                Align(
                  alignment: AlignmentDirectional.topEnd,
                  child: isFaviorateIcon
                      ? FavorateIconWidget(
                          carData: carData ?? const <String, dynamic>{},
                        )
                      : const SizedBox.shrink(),
                ),
                Align(
                  alignment: Alignment.bottomCenter,
                  child: Container(height: 1.5.w, color: AppColors.grey),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
