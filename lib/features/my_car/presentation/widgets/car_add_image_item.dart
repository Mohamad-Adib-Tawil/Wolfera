import 'dart:io' show File;
import 'dart:typed_data';

import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:reactive_forms/reactive_forms.dart';
import 'package:wolfera/core/config/theme/colors_app.dart';
import 'package:wolfera/core/config/theme/typography.dart';
import 'package:wolfera/core/utils/extensions/build_context.dart';
import 'package:wolfera/core/utils/responsive_padding.dart';
import 'package:wolfera/features/app/presentation/widgets/app_svg_picture.dart';
import 'package:wolfera/features/app/presentation/widgets/app_text.dart';
import 'package:wolfera/generated/assets.dart';
import 'package:wolfera/generated/locale_keys.g.dart';
import 'package:wolfera/services/nsfw_moderation_service.dart';

class CarAddImageItem extends StatefulWidget {
  const CarAddImageItem({
    super.key,
    required this.text,
    required this.formControlName,
  });
  final String text;
  final String formControlName;

  @override
  State<CarAddImageItem> createState() => _CarAddImageItemState();
}

class _CarAddImageItemState extends State<CarAddImageItem> {
  // Cache decoded bytes for display (avoids re-reading on every build on web).
  Uint8List? _cachedBytes;

  @override
  Widget build(BuildContext context) {
    return ReactiveFormField<XFile?, XFile?>(
      formControlName: widget.formControlName,
      builder: (field) {
        final control = field.control;
        return GestureDetector(
          onTap: () {
            if (kIsWeb) {
              // Web: no camera, go straight to gallery
              _pickImage(source: ImageSource.gallery, control: control);
            } else {
              showCupertinoModalPopup(
                context: context,
                builder: (context) {
                  return CupertinoActionSheet(
                    title: const AppText(LocaleKeys.photoOptions),
                    actions: [
                      CupertinoActionSheetAction(
                        child: AppText(
                          LocaleKeys.chooseAnImageFromTheGallery,
                          style:
                              (context.textTheme.bodyLarge ?? const TextStyle())
                                  .b
                                  .withColor(AppColors.white),
                        ),
                        onPressed: () {
                          _pickImage(
                              source: ImageSource.gallery, control: control);
                        },
                      ),
                      CupertinoActionSheetAction(
                        child: AppText(
                          LocaleKeys.takePictureFromTheCamera,
                          style:
                              (context.textTheme.bodyLarge ?? const TextStyle())
                                  .b
                                  .withColor(AppColors.white),
                        ),
                        onPressed: () {
                          _pickImage(
                              source: ImageSource.camera, control: control);
                        },
                      ),
                    ],
                    cancelButton: CupertinoActionSheetAction(
                      isDestructiveAction: true,
                      onPressed: () => Navigator.pop(context),
                      child: const AppText(LocaleKeys.cancel),
                    ),
                  );
                },
              );
            }
          },
          child: SizedBox(
            width: 150.w,
            child: Column(
              children: [
                Container(
                  width: 150.w,
                  height: 100.h,
                  decoration: BoxDecoration(
                    color: control.value == null
                        ? AppColors.grey.withValues(alpha: .2)
                        : null,
                    border: control.touched && control.invalid
                        ? Border.all(color: AppColors.red)
                        : null,
                    borderRadius: BorderRadius.circular(10.r),
                  ),
                  child: control.value == null
                      ? Stack(
                          children: [
                            Positioned(
                              top: 10,
                              right: 10,
                              child: CircleAvatar(
                                backgroundColor: AppColors.orange,
                                radius: 10.r,
                                child:
                                    const AppSvgPicture(Assets.svgPlusAdd),
                              ),
                            )
                          ],
                        )
                      : ClipRRect(
                          borderRadius: BorderRadius.circular(10.r),
                          child: _buildImagePreview(control.value!),
                        ),
                ),
                10.verticalSpace,
                Padding(
                  padding: HWEdgeInsets.symmetric(horizontal: 5),
                  child: AppText(
                    widget.text,
                    maxLines: 2,
                    style:
                        (context.textTheme.bodyMedium ?? const TextStyle())
                            .m
                            .s14
                            .withColor(AppColors.white),
                    textAlign: TextAlign.center,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildImagePreview(XFile xfile) {
    if (kIsWeb) {
      // On web, XFile.path is a blob URL that works with Image.network
      return Image.network(
        xfile.path,
        fit: BoxFit.cover,
        width: double.infinity,
        height: double.infinity,
      );
    }
    // On mobile/desktop use FileImage for efficiency
    return Image.file(
      File(xfile.path),
      fit: BoxFit.cover,
      width: double.infinity,
      height: double.infinity,
    );
  }

  Future<void> _pickImage({
    required ImageSource source,
    required FormControl<XFile?> control,
  }) async {
    final xfile = await ImagePicker().pickImage(source: source);
    if (xfile == null) return;

    if (mounted && !kIsWeb) Navigator.pop(context);

    // Reject GIF files
    if (xfile.path.toLowerCase().endsWith('.gif')) {
      EasyLoading.showError('GIF images are not supported');
      return;
    }

    XFile result;
    if (kIsWeb) {
      // Web: no compression available, use XFile directly
      result = xfile;
    } else {
      // Mobile/Desktop: compress to JPEG
      final compressed = await _compressToJpeg(xfile);
      result = compressed ?? xfile;
    }

    // NSFW moderation (fail-open on web since model not available there)
    try {
      final bytes = await result.readAsBytes();
      final allowed = await NsfwModerationService.isImageAllowed(bytes);
      if (!allowed) {
        EasyLoading.showError('nsfw_image_rejected'.tr());
        EasyLoading.showInfo('nsfw_image_try_another'.tr());
        return;
      }
    } catch (_) {
      // Fail-open
    }

    if (mounted) {
      _cachedBytes = null; // clear cache when image changes
    }
    control.updateValue(result);
  }

  Future<XFile?> _compressToJpeg(XFile xfile) async {
    try {
      final bytes = await xfile.readAsBytes();
      const mb = 1024 * 1024;
      final size = bytes.length;

      final tmpDir = await getTemporaryDirectory();
      final targetPath =
          '${tmpDir.path}/wolfera_${DateTime.now().millisecondsSinceEpoch}.jpg';

      int quality = 85;
      if (size > 5 * mb) quality = 60;
      else if (size > 2 * mb) quality = 70;

      final compressed = await FlutterImageCompress.compressAndGetFile(
        xfile.path,
        targetPath,
        quality: quality,
        format: CompressFormat.jpeg,
        keepExif: true,
      );
      return compressed;
    } catch (_) {
      return null;
    }
  }
}
