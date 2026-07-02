import 'dart:io' show Platform;
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:wolfera/core/utils/extensions/build_context.dart';

class LoadingIndicator extends StatelessWidget {
  const LoadingIndicator({
    Key? key,
    this.color,
    this.dimension,
  }) : super(key: key);

  final Color? color;
  final double? dimension;

  @override
  Widget build(BuildContext context) {
    final isAndroid = !kIsWeb && Platform.isAndroid;
    return SizedBox.square(
      dimension: dimension ?? 16.r,
      child: isAndroid
          ? CircularProgressIndicator(
              backgroundColor: color ??
                  context.theme.colorScheme.primary.withValues(alpha: 0.6),
              strokeWidth: 1.8,
              valueColor: AlwaysStoppedAnimation<Color>(
                  color != null ? context.colorScheme.primary : Colors.white70),
            )
          : CupertinoActivityIndicator(
              color:
                  color ?? context.colorScheme.primary.withValues(alpha: 0.6)),
    );
  }
}
