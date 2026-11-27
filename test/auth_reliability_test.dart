import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paisaro/app/design.dart';
import 'package:paisaro/app/lock.dart';
import 'package:paisaro/app/pin_panel.dart';
import 'package:paisaro/core/lock_crypto.dart';
import 'package:paisaro/l10n/app_localizations.dart';

void main() {
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  const secure = MethodChannel('plugins.it_nomads.com/flutter_secure_storage');
  const biometrics = MethodChannel('plugins.flutter.io/local_auth');
  late Map<String, String> vault;
  setUp(() {
    vault = {};
    messenger.setMockMethodCallHandler(secure, (call) async {
      final args = call.arguments as Map;
      final key = args['key'];
      switch (call.method) {
        case 'readAll':
          return Map.of(vault);
        case 'read':
          return vault[key];
        case 'write':
          vault[key as String] = args['value'] as String;
          return null;
        case 'delete':
          vault.remove(key);
          return null;
      }
      return null;
    });
    lockController.authenticating = false;
  });
  tearDown(() {
    messenger.setMockMethodCallHandler(biometrics, null);
  });
  test(
    'new PIN bundle is hashed and legacy salted credentials still verify',
    () async {
      await storePin('284619');
      expect(vault['lock_credential_v2'], isNot(contains('284619')));
      expect(await verifyStoredPin('284619'), isTrue);
      expect(await verifyStoredPin('111111'), isFalse);
      final salt = newSalt();
      vault.remove('lock_credential_v2');
      vault['lock_salt'] = salt;
      vault['lock_hash'] = await hashPin('5728', salt);
      expect(await verifyStoredPin('5728'), isTrue);
    },
  );
  test('failed-attempt throttling is persisted in secure storage', () async {
    await storePin('5728');
    for (var i = 0; i < 5; i++) {
      expect(await verifyStoredPin('0000'), isFalse);
    }
    expect(vault['lock_attempts'], contains('until'));
    await expectLater(verifyStoredPin('5728'), throwsA(isA<PinThrottled>()));
  });
  test('storage failure and malformed security values cannot disable lock silently', () async {
    vault['lock_enabled'] = 'invalid';
    await expectLater(loadLockConfig(), throwsStateError);
    messenger.setMockMethodCallHandler(
      secure,
      (_) async => throw PlatformException(code: 'vault_unavailable'),
    );
    await expectLater(loadLockConfig(), throwsA(isA<PlatformException>()));
  });
  test('legacy timeout and 30-second policy retain exact durations', () async {
    vault['lock_timeout'] = '30';
    expect((await loadLockConfig()).timeout, const Duration(minutes: 30));
    await saveLockConfig(timeoutSeconds: 30);
    expect((await loadLockConfig()).timeout, const Duration(seconds: 30));
  });
  test(
    'concurrent biometric requests prompt once and cancellation resets guard',
    () async {
      final result = Completer<bool>();
      var prompts = 0;
      messenger.setMockMethodCallHandler(biometrics, (call) async {
        if (call.method == 'isDeviceSupported') return true;
        if (call.method == 'getAvailableBiometrics') return ['fingerprint'];
        if (call.method == 'authenticate') {
          prompts++;
          return result.future;
        }
        return false;
      });
      final first = authenticateBiometric('Unlock Paisaro');
      expect(await authenticateBiometric('Unlock Paisaro'), isFalse);
      // Complete the mock system dialog without a platform fingerprint claim.
      result.complete(false);
      expect(await first, isFalse);
      expect(prompts, 1);
      expect(lockController.authenticating, isFalse);
      expect(await authenticateBiometric('Unlock Paisaro'), isFalse);
      expect(prompts, 2);
    },
  );
  test('no enrolled fingerprint never launches authentication', () async {
    var prompts = 0;
    messenger.setMockMethodCallHandler(biometrics, (call) async {
      if (call.method == 'isDeviceSupported') return true;
      if (call.method == 'getAvailableBiometrics') return <String>[];
      prompts++;
      return false;
    });
    expect(await authenticateBiometric('Unlock Paisaro'), isFalse);
    expect(prompts, 0);
  });
  testWidgets(
    'lock gate preserves navigator and blocks underlying interaction',
    (tester) async {
      var presses = 0;
      final navigator = GlobalKey<NavigatorState>();
      await tester.pumpWidget(
        MaterialApp(
          navigatorKey: navigator,
          theme: Brand.theme(Brightness.light),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (context, child) => LockGate(child: child!),
          home: Scaffold(
            body: TextButton(
              onPressed: () => presses++,
              child: const Text('Private action'),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      navigator.currentState!.push(
        MaterialPageRoute<void>(
          builder: (_) => const Scaffold(body: Text('Retained route')),
        ),
      );
      await tester.pumpAndSettle();
      vault['lock_enabled'] = 'true';
      vault['lock_hash'] = 'legacy-fixture';
      lockController.reload();
      await tester.pumpAndSettle();
      lockController.lockNow();
      await tester.pumpAndSettle();
      expect(find.byType(PinPanel), findsOneWidget);
      expect(find.text('Retained route'), findsOneWidget);
      expect(navigator.currentState!.canPop(), isTrue);
      expect(presses, 0);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
  for (final width in [320.0, 360.0, 393.0, 412.0]) {
    for (final dark in [false, true]) {
      testWidgets('masked PIN layout $width dark=$dark at 2x', (tester) async {
        tester.view.physicalSize = Size(width, 700);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        await tester.pumpWidget(
          MaterialApp(
            theme: Brand.theme(dark ? Brightness.dark : Brightness.light),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: const TextScaler.linear(2)),
              child: child!,
            ),
            home: PinPanel(
              length: 4,
              onDigit: (_) {},
              onDelete: () {},
              onUnlock: () {},
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.byType(TextField), findsNothing);
      });
    }
  }
}
