import 'dart:convert';
import 'dart:io';

import 'package:integration_test/integration_test_driver.dart';

Future<void> main() => integrationDriver(
  responseDataCallback: (data) async {
    final directory = Directory('docs/verification/experience-upgrade')
      ..createSync(recursive: true);
    File('${directory.path}/native-frames.json')
        .writeAsStringSync(const JsonEncoder.withIndent('  ').convert(data));
  },
);
