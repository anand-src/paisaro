import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Unit tests get an isolated empty credential vault, not a production fail-open
/// path. Dedicated authentication tests may override the channel per scenario.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() {
    final values = <String, String>{};
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.it_nomads.com/flutter_secure_storage'),
          (call) async {
            final args = Map<Object?, Object?>.from(
              call.arguments as Map? ?? {},
            );
            final key = args['key'] as String?;
            switch (call.method) {
              case 'read':
                return values[key];
              case 'write':
                values[key!] = args['value'] as String;
                return null;
              case 'delete':
                values.remove(key);
                return null;
              case 'deleteAll':
                values.clear();
                return null;
              case 'readAll':
                return Map.of(values);
              case 'containsKey':
                return values.containsKey(key);
            }
            return null;
          },
        );
  });
  await testMain();
}
