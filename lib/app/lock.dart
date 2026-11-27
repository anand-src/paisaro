import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:local_auth/local_auth.dart';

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
  var pin = '', busy = false;
  String? error;
  return await showDialog<bool>(
        context: context,
        builder: (ctx) => StatefulBuilder(
          builder: (ctx, set) {
            final s = AppLocalizations.of(ctx);
            Future<void> check(bool bio) async {
              if (busy) return;
              set(() => busy = true);
              try {
                final ok = bio
                    ? await authenticateBiometric(s.enterPin)
                    : await verifyStoredPin(pin);
                if (!ctx.mounted) return;
                if (ok) {
                  lockController.session.finishAuthentication(true);
                  lockController.reload();
                  Navigator.pop(ctx, true);
                } else {
                  set(() {
                    error = bio ? s.bioUnavailableHelp : s.incorrectPin;
                    busy = false;
                    pin = '';
                  });
                }
              } on PinThrottled {
                if (ctx.mounted) {
                  set(() {
                    error = s.lockThrottled;
                    busy = false;
                  });
                }
              } catch (_) {
                if (ctx.mounted) {
                  set(() {
                    error = s.lockStorageError;
                    busy = false;
                  });
                }
              }
            }

            return Dialog(
              child: PinPanel(
                length: pin.length,
                busy: busy,
                error: error,
                onDigit: (digit) => set(() {
                  if (pin.length < pinMaxLength) pin += digit;
                }),
                onDelete: () => set(
                  () =>
                      pin = pin.isEmpty ? '' : pin.substring(0, pin.length - 1),
                ),
                onUnlock: () => check(false),
                onBiometric: config.biometric ? () => check(true) : null,
              ),
            );
          },
        ),
      ) ??
      false;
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
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    lockController.requests.addListener(_lock);
    lockController.changes.addListener(_reload);
    session.start();
    _load(initial: true);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    lockController.requests.removeListener(_lock);
    lockController.changes.removeListener(_reload);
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
    } catch (_) {
      if (mounted && version == generation) {
        setState(() => session.failClosed());
      }
    }
  }

  void _lock() {
    FocusManager.instance.primaryFocus?.unfocus();
    if (mounted) {
      setState(() {
        session.lock();
        pin = '';
        error = null;
      });
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!mounted) return;
    setState(() {
      if (state == AppLifecycleState.resumed) {
        session.resume();
      } else if (state == AppLifecycleState.paused ||
          state == AppLifecycleState.hidden) {
        session.background();
      } else {
        session.inactive();
      }
    });
    if (session.protected) FocusManager.instance.primaryFocus?.unfocus();
  }

  Future<void> _check(bool biometric) async {
    if (!session.beginAuthentication()) return;
    setState(() => error = null);
    try {
      final ok = biometric
          ? await authenticateBiometric(AppLocalizations.of(context).enterPin)
          : await verifyStoredPin(pin);
      if (!mounted) return;
      setState(() {
        session.finishAuthentication(ok);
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
          session.finishAuthentication(false);
          error = AppLocalizations.of(context).lockThrottled;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          session.finishAuthentication(false);
          error = AppLocalizations.of(context).lockStorageError;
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
            child: TickerMode(enabled: !blocked, child: widget.child),
          ),
        ),
        if (blocked)
          Positioned.fill(
            child: Material(
              color: Theme.of(context).scaffoldBackgroundColor,
              child: !session.foreground || session.phase == LockPhase.loading
                  ? const Center(child: CircularProgressIndicator())
                  : session.phase == LockPhase.unavailable
                  ? Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(s.lockStorageError, textAlign: TextAlign.center),
                          TextButton(
                            onPressed: () => _load(initial: true),
                            child: Text(s.retry),
                          ),
                        ],
                      ),
                    )
                  : PinPanel(
                      length: pin.length,
                      busy: session.checking,
                      error: error,
                      onDigit: (digit) => setState(() {
                        if (pin.length < pinMaxLength) pin += digit;
                        error = null;
                      }),
                      onDelete: () => setState(
                        () => pin = pin.isEmpty
                            ? ''
                            : pin.substring(0, pin.length - 1),
                      ),
                      onUnlock: () => _check(false),
                      onBiometric: config.biometric ? () => _check(true) : null,
                    ),
            ),
          ),
      ],
    );
  }
}
