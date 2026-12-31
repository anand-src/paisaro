import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:local_auth/local_auth.dart';
import 'package:paisaro_glass/paisaro_glass.dart';

import '../core/lock_crypto.dart';
import '../core/lock_session.dart';
import '../l10n/app_localizations.dart';
import 'pin_panel.dart';

const _storage = FlutterSecureStorage();
const _enabledKey = 'lock_enabled',
    _saltKey = 'lock_salt',
    _hashKey = 'lock_hash',
    _bioKey = 'lock_bio',
    _timeoutKey = 'lock_timeout',
    _secondsKey = 'lock_timeout_seconds',
    _credentialKey = 'lock_credential_v2',
    _attemptKey = 'lock_attempts';

class LockConfig {
  const LockConfig({
    this.enabled = false,
    this.biometric = false,
    this.hasPin = false,
    this.timeoutMinutes = 1,
    this.timeoutSeconds,
  });
  final bool enabled, biometric, hasPin;
  final int timeoutMinutes;
  final int? timeoutSeconds;
  Duration get timeout =>
      Duration(seconds: timeoutSeconds ?? timeoutMinutes * 60);
}

Future<LockConfig> loadLockConfig() async {
  final values = await _storage.readAll().timeout(const Duration(seconds: 8));
  for (final key in [_enabledKey, _bioKey]) {
    if (values[key] != null &&
        values[key] != 'true' &&
        values[key] != 'false') {
      throw StateError('Invalid security configuration');
    }
  }
  final credential = values[_credentialKey];
  if (credential != null) {
    final parsed = jsonDecode(credential);
    if (parsed is! Map ||
        parsed['salt'] is! String ||
        parsed['hash'] is! String) {
      throw StateError('Credential unavailable');
    }
  }
  return LockConfig(
    enabled: values[_enabledKey] == 'true',
    biometric: values[_bioKey] == 'true',
    hasPin: credential != null || (values[_hashKey]?.isNotEmpty ?? false),
    timeoutMinutes: int.tryParse(values[_timeoutKey] ?? '') ?? 1,
    timeoutSeconds: int.tryParse(values[_secondsKey] ?? ''),
  );
}

class LockController {
  final requests = ValueNotifier<int>(0), changes = ValueNotifier<int>(0);
  final session = LockSession();
  bool authenticating = false;
  int gates = 0;
  Completer<bool>? _challenge;
  bool get challengePending => _challenge != null;
  Future<bool> requestAuthentication() {
    if (gates != 1 || challengePending) return Future.value(false);
    _challenge = Completer<bool>();
    final result = _challenge!.future;
    session.lock(force: true);
    requests.value++;
    return result;
  }

  void completeChallenge(bool success) {
    final pending = _challenge;
    _challenge = null;
    pending?.complete(success);
  }

  void cancelChallenge() {
    session.lock(force: true);
    completeChallenge(false);
    requests.value++;
  }

  void lockNow() => requests.value++;
  void reload() => changes.value++;
}

final lockController = LockController();

Future<void> saveLockConfig({
  bool? enabled,
  bool? biometric,
  int? timeoutMinutes,
  int? timeoutSeconds,
}) async {
  if (enabled != null) {
    await _storage.write(key: _enabledKey, value: '$enabled');
  }
  if (biometric != null) {
    await _storage.write(key: _bioKey, value: '$biometric');
  }
  if (timeoutMinutes != null) {
    await _storage.write(key: _timeoutKey, value: '$timeoutMinutes');
    await _storage.delete(key: _secondsKey);
  }
  if (timeoutSeconds != null) {
    if (![0, 30, 60, 300, 900, 1800].contains(timeoutSeconds)) {
      throw ArgumentError('Invalid timeout');
    }
    await _storage.write(key: _secondsKey, value: '$timeoutSeconds');
  }
  lockController.reload();
}

Future<void> storePin(String pin) async {
  if (!validPin(pin)) throw const FormatException();
  final salt = newSalt();
  final hash = await hashPin(pin, salt);
  await _storage.write(
    key: _credentialKey,
    value: jsonEncode({'salt': salt, 'hash': hash}),
  );
  await _storage.write(key: _enabledKey, value: 'true');
  await _storage.delete(key: _attemptKey);
  lockController.reload();
}

Future<void> clearLock() async {
  for (final key in [
    _enabledKey,
    _saltKey,
    _hashKey,
    _bioKey,
    _timeoutKey,
    _secondsKey,
    _credentialKey,
    _attemptKey,
  ]) {
    await _storage.delete(key: key);
  }
  lockController.reload();
}

class PinThrottled implements Exception {}

final _attempts = PinAttemptPolicy();
Future<bool> verifyStoredPin(String pin) async {
  final now = DateTime.now();
  final saved = await _storage.read(key: _attemptKey);
  if (saved != null) {
    final data = jsonDecode(saved) as Map;
    _attempts.failures = data['failures'] as int;
    _attempts.blockedUntil = data['until'] == null
        ? null
        : DateTime.fromMillisecondsSinceEpoch(data['until'] as int);
  } else {
    _attempts.clear();
  }
  if (_attempts.blocked(now)) throw PinThrottled();
  final bundle = await _storage.read(key: _credentialKey);
  String? salt, hash;
  if (bundle != null) {
    final data = jsonDecode(bundle) as Map;
    salt = data['salt'] as String;
    hash = data['hash'] as String;
  } else {
    salt = await _storage.read(key: _saltKey);
    hash = await _storage.read(key: _hashKey);
  }
  final ok =
      validPin(pin) &&
      salt != null &&
      hash != null &&
      await verifyPin(pin, salt, hash);
  if (ok) {
    _attempts.clear();
    await _storage.delete(key: _attemptKey);
  } else {
    _attempts.failed(now);
    await _storage.write(
      key: _attemptKey,
      value: jsonEncode({
        'failures': _attempts.failures,
        'until': _attempts.blockedUntil?.millisecondsSinceEpoch,
      }),
    );
  }
  return ok;
}

Future<bool> authenticateBiometric(String reason) async {
  if (lockController.authenticating) return false;
  lockController.authenticating = true;
  try {
    final auth = LocalAuthentication();
    if (!await auth.isDeviceSupported() ||
        !await auth.canCheckBiometrics ||
        (await auth.getAvailableBiometrics()).isEmpty) {
      return false;
    }
    return await auth.authenticate(
      localizedReason: reason,
      biometricOnly: true,
      persistAcrossBackgrounding: false,
    );
  } finally {
    lockController.authenticating = false;
  }
}

/// Fresh authentication for destructive actions and credential changes, never
/// inferred merely from being on a Settings screen.
Future<bool> requireAuthentication(
  BuildContext context, {
  bool force = false,
}) async {
  final config = await loadLockConfig();
  if (!config.enabled && !force) return true;
  if (!context.mounted) return false;
  if (!config.hasPin && !config.biometric) return false;
  // Reuse the root gate instead of putting a second PIN dialog behind it.
  // Only this fresh challenge can authorize its waiting settings/data action.
  return lockController.requestAuthentication();
}

class LockGate extends StatefulWidget {
  const LockGate({super.key, required this.child});
  final Widget child;
  @override
  State<LockGate> createState() => _LockGateState();
}

class _LockGateState extends State<LockGate> with WidgetsBindingObserver {
  final session = lockController.session;
  LockConfig config = const LockConfig();
  String pin = '';
  String? error;
  int generation = 0;
  bool _autoPromptPending = true;

  // A native prompt itself causes lifecycle transitions. Consume the request
  // before launching it so a cancellation always leaves the PIN accessible.
  void _maybePrompt() {
    if (!_autoPromptPending ||
        !session.foreground ||
        session.phase != LockPhase.locked ||
        !config.enabled ||
        !config.biometric ||
        lockController.challengePending) {
      return;
    }
    _autoPromptPending = false;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted ||
          !session.foreground ||
          !config.enabled ||
          !config.biometric ||
          session.phase != LockPhase.locked ||
          lockController.challengePending ||
          pin.isNotEmpty) {
        return;
      }
      unawaited(_check(true));
    });
  }

  @override
  void initState() {
    super.initState();
    lockController.gates++;
    WidgetsBinding.instance.addObserver(this);
    lockController.requests.addListener(_lock);
    lockController.changes.addListener(_reload);
    session.start();
    final lifecycle = WidgetsBinding.instance.lifecycleState;
    if (lifecycle != null && lifecycle != AppLifecycleState.resumed) {
      session.inactive();
    }
    _load(initial: true);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    lockController.requests.removeListener(_lock);
    lockController.changes.removeListener(_reload);
    lockController.gates--;
    lockController.completeChallenge(false);
    super.dispose();
  }

  void _reload() {
    _load();
  }

  Future<void> _load({bool initial = false}) async {
    final version = ++generation;
    try {
      final value = await loadLockConfig();
      if (!mounted || version != generation) return;
      if (value.enabled && !value.hasPin && !value.biometric) {
        throw StateError('Credential unavailable');
      }
      setState(() {
        config = value;
        session.configure(
          enabled: value.enabled,
          timeout: value.timeout,
          initial: initial,
        );
        error = null;
      });
      if (initial) _maybePrompt();
    } catch (_) {
      if (mounted && version == generation) {
        setState(() => session.failClosed());
        lockController.completeChallenge(false);
      }
    }
  }

  void _lock() {
    FocusManager.instance.primaryFocus?.unfocus();
    if (mounted) {
      setState(() {
        session.lock(force: lockController.challengePending);
        pin = '';
        error = null;
      });
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!mounted) return;
    if (!kReleaseMode) {
      debugPrint(
        'Paisaro lock: lifecycle $state '
        'phase=${session.phase.name} protected=${session.protected}',
      );
    }
    setState(() {
      if (state == AppLifecycleState.resumed) {
        session.resume();
        if (session.phase == LockPhase.unlocked) {
          lockController.completeChallenge(true);
        }
      } else if (state == AppLifecycleState.paused ||
          state == AppLifecycleState.hidden) {
        if (!session.checking && !lockController.challengePending) {
          _autoPromptPending = true;
        }
        pin = '';
        session.background();
      } else {
        session.inactive();
      }
    });
    if (state == AppLifecycleState.resumed) _maybePrompt();
    if (session.protected) FocusManager.instance.primaryFocus?.unfocus();
  }

  Future<void> _check(bool biometric) async {
    if (!session.beginAuthentication(biometric: biometric)) return;
    _autoPromptPending = false;
    final ticket = session.authenticationTicket!;
    setState(() => error = null);
    try {
      final ok = biometric
          ? await authenticateBiometric(
              AppLocalizations.of(context).useBiometrics,
            )
          : await verifyStoredPin(pin);
      if (!mounted) return;
      setState(() {
        if (!session.finishAuthentication(ok, ticket: ticket)) return;
        if (ok && session.foreground) lockController.completeChallenge(true);
        pin = '';
        if (!ok) {
          error = biometric
              ? AppLocalizations.of(context).bioUnavailableHelp
              : AppLocalizations.of(context).incorrectPin;
        }
      });
    } on PinThrottled {
      if (mounted) {
        setState(() {
          if (!session.finishAuthentication(false, ticket: ticket)) return;
          error = AppLocalizations.of(context).lockThrottled;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          if (!session.finishAuthentication(false, ticket: ticket)) return;
          // A cancelled or failed biometric is not a storage failure: say so
          // and keep the PIN available.
          error = biometric
              ? AppLocalizations.of(context).bioUnavailableHelp
              : AppLocalizations.of(context).lockStorageError;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    final blocked = session.protected;
    return Stack(
      fit: StackFit.expand,
      children: [
        ExcludeSemantics(
          excluding: blocked,
          child: IgnorePointer(
            ignoring: blocked,
            child: TickerMode(
              enabled: !blocked && session.foreground,
              child: widget.child,
            ),
          ),
        ),
        if (blocked)
          Positioned.fill(
            child: _LockOverlayHost(
              child: Material(
                color: Theme.of(context).scaffoldBackgroundColor,
                child: !session.foreground
                    ? const _PrivatePreview()
                    : session.phase == LockPhase.loading
                    ? const Center(child: CircularProgressIndicator())
                    : session.phase == LockPhase.unavailable
                    ? GlassCanvas(
                        child: Center(
                          child: Padding(
                            padding: const EdgeInsets.all(20),
                            child: GlassPanel(
                              light: true,
                              radius: 23,
                              padding: const EdgeInsets.all(20),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const SizedBox(
                                    height: 138,
                                    child: Center(
                                      child: Icon(
                                        Icons.lock_outline_rounded,
                                        size: 54,
                                        color: Colors.white70,
                                      ),
                                    ),
                                  ),
                                  Text(
                                    s.lockStorageError,
                                    textAlign: TextAlign.center,
                                    style: glassText(13.5, family: 'Inter'),
                                  ),
                                  const SizedBox(height: 10),
                                  TextButton(
                                    onPressed: () => _load(initial: true),
                                    child: Text(s.retry),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      )
                    : PinPanel(
                        value: pin,
                        onChanged: (value) => setState(() {
                          pin = value;
                          error = null;
                        }),
                        busy: session.checking,
                        error: error,
                        // With biometrics available the keyboard stays closed
                        // until the user taps the field or falls back to PIN.
                        autofocus: !config.biometric,
                        onUnlock: () => _check(false),
                        onBiometric: config.biometric
                            ? () => _check(true)
                            : null,
                        onCancel: lockController.challengePending
                            ? lockController.cancelChallenge
                            : null,
                      ),
              ),
            ),
          ),
      ],
    );
  }
}

/// Opaque, theme-matched cover shown while the app is inactive/backgrounded
/// even when the user has disabled App Lock.
/// It intentionally shows neither the launch logo nor any financial content:
/// Android also prevents snapshots before this frame is painted.
/// Genuine cold-start branding is unaffected.
class _PrivatePreview extends StatelessWidget {
  const _PrivatePreview();

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: GlassScope.of(context).light
        ? GlassScope.of(context).lightCanvas
        : GlassScope.of(context).skin.canvas,
    child: const SizedBox.expand(),
  );
}

/// Gives the lock UI its own Overlay. LockGate paints above the Navigator's
/// Overlay on purpose (so private content is never revealed), but editable
/// text and tooltips still require one for selection handles and menus.
class _LockOverlayHost extends StatefulWidget {
  const _LockOverlayHost({required this.child});
  final Widget child;
  @override
  State<_LockOverlayHost> createState() => _LockOverlayHostState();
}

class _LockOverlayHostState extends State<_LockOverlayHost> {
  late final OverlayEntry _entry = OverlayEntry(builder: (_) => widget.child);

  @override
  void didUpdateWidget(covariant _LockOverlayHost old) {
    super.didUpdateWidget(old);
    _entry.markNeedsBuild();
  }

  @override
  void dispose() {
    // mounted tracks the built overlay widget, not ownership: the entry may
    // still be attached to the Overlay after its child unmounts.
    _entry.remove();
    _entry.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Overlay(initialEntries: [_entry]);
}
