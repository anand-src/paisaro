import 'dart:convert';
import 'dart:io';

import 'package:integration_test/integration_test_driver.dart';

Future<void> main() => integrationDriver(
  responseDataCallback: (data) async {
    await File('docs/native-performance-v4.json').writeAsString(
      const JsonEncoder.withIndent('  ').convert({
        'environment': 'API 37 x86_64 Android emulator, Flutter profile, 1000 in-memory transactions',
        'scope': 'Measured Flutter FrameTiming; emulator evidence is not physical-device FPS certification',
        'measured_at': DateTime.now().toIso8601String(),
        'metrics': data,
      }),
    );
  },
);
