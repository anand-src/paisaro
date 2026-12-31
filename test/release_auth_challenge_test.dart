import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paisaro/app/design.dart';
import 'package:paisaro/app/lock.dart';
import 'package:paisaro/app/pin_panel.dart';
import 'package:paisaro/core/lock_session.dart';
import 'package:paisaro/l10n/app_localizations.dart';

void main() {
  testWidgets(
    'fresh security challenge reuses one gate through native dialog lifecycle',
    (tester) async {
      const storage = FlutterSecureStorage();
      await storage.write(key: 'lock_enabled', value: 'true');
      await storage.write(key: 'lock_bio', value: 'true');
      await storage.write(
        key: 'lock_hash',
        value: 'mock-not-used-for-PIN-verification',
      );
      await storage.write(key: 'lock_timeout_seconds', value: '0');
      var biometricResult = true;
      var prompts = 0;
      const channel = MethodChannel('plugins.flutter.io/local_auth');
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(channel, (call) async {
        if (call.method == 'isDeviceSupported') return true;
        if (call.method == 'getAvailableBiometrics') return ['fingerprint'];
        if (call.method == 'authenticate') {
          prompts++;
          return biometricResult;
        }
        return false;
      });
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
      bool? authorized;
      await tester.pumpWidget(
        MaterialApp(
          theme: Brand.theme(Brightness.light),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (_, child) => LockGate(child: child!),
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () async {
                  authorized = await requireAuthentication(context);
                },
                child: const Text('Protected action'),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(prompts, 1);
      expect(lockController.session.phase, LockPhase.unlocked);
      // Timeout zero requires a new prompt on return. Cancelling it must
      // not trigger another prompt when the system dialog returns focus.
      biometricResult = false;
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(prompts, 2);
      expect(lockController.session.phase, LockPhase.locked);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(prompts, 2);
      expect(find.byKey(const ValueKey('pin-field')), findsOneWidget);
      biometricResult = true;
      await tester.tap(find.byIcon(Icons.fingerprint));
      await tester.pumpAndSettle();
      expect(lockController.session.phase, LockPhase.unlocked);
      await tester.tap(find.text('Protected action'));
      await tester.pumpAndSettle();
      expect(find.byType(PinPanel), findsOneWidget);
      expect(find.byType(Dialog), findsNothing);
      // Concurrent callers must not share authorization for two operations.
      expect(await lockController.requestAuthentication(), isFalse);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      biometricResult = false;
      await tester.tap(find.byIcon(Icons.fingerprint));
      await tester.pumpAndSettle();
      expect(lockController.session.phase, LockPhase.locked);
      expect(find.byType(PinPanel), findsOneWidget);
      expect(authorized, isNull);
      await tester.ensureVisible(find.text('Cancel'));
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(authorized, isFalse);
      expect(lockController.session.phase, LockPhase.locked);
      biometricResult = true;
      await tester.tap(find.byIcon(Icons.fingerprint));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Protected action'));
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.fingerprint));
      await tester.pumpAndSettle();
      expect(authorized, isTrue);
      expect(prompts, 6);
      expect(lockController.session.phase, LockPhase.unlocked);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
}
