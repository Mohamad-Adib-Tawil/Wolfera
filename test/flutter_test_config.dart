import 'dart:async';

import 'package:flutter_test/flutter_test.dart';

Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  TestWidgetsFlutterBinding.ensureInitialized();
  // Note: alchemist is incompatible with Flutter 3.41+ (missing Canvas.clipRSuperellipse).
  // Golden tests use plain matchesGoldenFile() from flutter_test instead.
  return testMain();
}
