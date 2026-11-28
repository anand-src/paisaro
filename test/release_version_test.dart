import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:paisaro/app/app_version.dart';

void main() {
  test('in-app version agrees with the Android bundle version source', () {
    final source = File('pubspec.yaml').readAsStringSync();
    expect(
      RegExp(
        r'^version:\s*(\S+)',
        multiLine: true,
      ).firstMatch(source)!.group(1),
      appVersion,
    );
    expect(int.parse(appVersion.split('+').last), greaterThan(1));
  });
}
