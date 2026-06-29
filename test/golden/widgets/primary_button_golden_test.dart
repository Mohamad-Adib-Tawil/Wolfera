// Golden tests using built-in Flutter matchesGoldenFile().
// Run "flutter test --update-goldens test/golden/" to generate/update reference images.
// Commit the generated images in test/golden/widgets/goldens/ to track visual regressions.
//
// Note: alchemist ^0.11.0 is incompatible with Flutter 3.41+ (Canvas API changes).
// Using plain flutter_test golden testing instead.

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _wrapGolden(Widget child) {
  return ScreenUtilInit(
    designSize: const Size(390, 844),
    builder: (_, __) => MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark(useMaterial3: true),
      home: Scaffold(
        backgroundColor: const Color(0xFF121212),
        body: Center(child: child),
      ),
    ),
  );
}

Widget _primaryButton({bool isLoading = false, String text = 'Confirm'}) {
  return ElevatedButton(
    onPressed: isLoading ? null : () {},
    style: ElevatedButton.styleFrom(
      backgroundColor: const Color(0xFFE65100),
      foregroundColor: Colors.white,
      minimumSize: const Size(240, 52),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
    child: isLoading
        ? const SizedBox(
            width: 24,
            height: 24,
            child:
                CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
          )
        : Text(text, style: const TextStyle(fontSize: 16)),
  );
}

void main() {
  group('PrimaryButton golden', () {
    testWidgets('default state matches golden', (tester) async {
      await tester.pumpWidget(_wrapGolden(_primaryButton()));
      await tester.pumpAndSettle();
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/primary_button_default.png'),
      );
    });

    testWidgets('loading state matches golden', (tester) async {
      await tester.pumpWidget(_wrapGolden(_primaryButton(isLoading: true)));
      await tester.pump(); // Don't pumpAndSettle for indeterminate indicators
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/primary_button_loading.png'),
      );
    });
  });

  group('EmptyState golden', () {
    testWidgets('no results state matches golden', (tester) async {
      await tester.pumpWidget(_wrapGolden(
        const Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.inbox_outlined, size: 64, color: Colors.grey),
            SizedBox(height: 16),
            Text('No results found',
                style: TextStyle(fontSize: 16, color: Colors.grey)),
          ],
        ),
      ));
      await tester.pumpAndSettle();
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/empty_state_no_results.png'),
      );
    });
  });
}
