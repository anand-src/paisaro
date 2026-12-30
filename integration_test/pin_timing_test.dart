import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:paisaro/core/lock_crypto.dart';

/// One-off device timing for PERF-04. Not part of the shipped app.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('PIN derivation timing on this device', (tester) async {
    final salt = newSalt();
    final runs = <int>[];
    for (var i = 0; i < 3; i++) {
      final watch = Stopwatch()..start();
      final hash = await hashPin('1234', salt);
      watch.stop();
      runs.add(watch.elapsedMilliseconds);
      expect(await verifyPin('1234', salt, hash), isTrue);
    }
    // ignore: avoid_print
    print('PAISARO_PIN_TIMING hashPin 120k PBKDF2 ms=$runs');
  });

  testWidgets('frames keep flowing while the PIN is derived', (tester) async {
    final salt = newSalt();
    var done = false;
    var frames = 0;
    final pending = hashPin('1234', salt).then((_) {
      done = true;
    });
    // ~10 s guard; the derivation takes under 1 s.
    while (!done && frames < 600) {
      await tester.pump(const Duration(milliseconds: 16));
      frames++;
    }
    await pending;
    // ignore: avoid_print
    print('PAISARO_PIN_FRAMES frames_during_hash=$frames done=$done');
    expect(done, isTrue);
    // A blocked UI isolate could not pump more than a frame or two.
    expect(frames, greaterThan(10));
  });
}
