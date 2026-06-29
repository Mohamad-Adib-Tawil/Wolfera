import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nested/nested.dart';

/// Wraps [child] in the minimal app shell required for widget/golden tests:
/// - [ScreenUtilInit] with the standard 390×844 design size
/// - [EasyLocalization] (loads real AR/EN assets)
/// - [MaterialApp] with dark theme
/// - Optional list of [BlocProvider]s injected via [providers]
Future<void> pumpApp(
  WidgetTester tester,
  Widget child, {
  List<SingleChildWidget> providers = const [],
  ThemeData? theme,
}) async {
  await EasyLocalization.ensureInitialized();

  await tester.pumpWidget(
    EasyLocalization(
      supportedLocales: const [Locale('ar'), Locale('en')],
      path: 'assets/translations',
      fallbackLocale: const Locale('en'),
      child: ScreenUtilInit(
        designSize: const Size(390, 844),
        minTextAdapt: true,
        ensureScreenSize: true,
        builder: (context, _) {
          return MaterialApp(
            theme: theme ?? ThemeData.dark(),
            localizationsDelegates: context.localizationDelegates,
            supportedLocales: context.supportedLocales,
            locale: context.locale,
            home: MultiBlocProvider(
              providers: providers,
              child: Scaffold(body: child),
            ),
          );
        },
      ),
    ),
  );

  await tester.pumpAndSettle();
}

/// Lighter version: wraps [child] in a bare [MaterialApp] without
/// localization or ScreenUtil — use for fast unit-level widget tests
/// where full app shell isn't required.
Future<void> pumpWidget(WidgetTester tester, Widget child) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: ThemeData.dark(),
      home: Scaffold(body: child),
    ),
  );
  await tester.pump();
}
