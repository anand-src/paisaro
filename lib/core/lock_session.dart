enum LockPhase { loading, locked, authenticating, unlocked, unavailable }

/// Monotonic lifecycle policy. When app lock is enabled, inactive system
/// dialogs shield private content; only paused/hidden starts the timeout.
class LockSession {
  LockSession({Duration Function()? elapsed}) {
    final watch = Stopwatch()..start();
    _elapsed = elapsed ?? () => watch.elapsed;
  }
  late final Duration Function() _elapsed;
  LockPhase phase = LockPhase.loading;
  bool enabled = false, foreground = true;
  Duration timeout = const Duration(minutes: 1);
  Duration? _backgroundAt;
  Duration? _pendingProof;
  int _revision = 0;
  int? _authenticationTicket;
  bool _biometric = false;
  int? get authenticationTicket => _authenticationTicket;
  void start() {
    _revision++;
    _authenticationTicket = null;
    phase = LockPhase.loading;
    foreground = true;
    _backgroundAt = null;
    _pendingProof = null;
  }

  bool get checking => phase == LockPhase.authenticating;
  bool get protected => (enabled && !foreground) || phase != LockPhase.unlocked;
  void configure({
    required bool enabled,
    required Duration timeout,
    bool initial = false,
  }) {
    this.enabled = enabled;
    this.timeout = timeout;
    if (!enabled) {
      phase = LockPhase.unlocked;
      _backgroundAt = null;
    } else if (initial ||
        phase == LockPhase.loading ||
        phase == LockPhase.unavailable) {
      phase = LockPhase.locked;
    }
  }

  void inactive() {
    foreground = false;
  }

  void background() {
    foreground = false;
    _backgroundAt ??= _elapsed();
    // PIN verification is not a native system dialog. A backgrounded PIN
    // request must not authorize an action when its result arrives later.
    if (checking && !_biometric) lock(force: true);
  }

  void resume() {
    foreground = true;
    if (_pendingProof != null) {
      final fresh = _elapsed() - _pendingProof! <= const Duration(seconds: 3);
      _pendingProof = null;
      _backgroundAt = null;
      phase = fresh ? LockPhase.unlocked : LockPhase.locked;
      return;
    }
    final since = _backgroundAt;
    _backgroundAt = null;
    if (enabled &&
        !checking &&
        phase == LockPhase.unlocked &&
        since != null &&
        _elapsed() - since >= timeout) {
      lock();
    }
  }

  void lock({bool force = false}) {
    _revision++;
    _authenticationTicket = null;
    _pendingProof = null;
    if (enabled || force) phase = LockPhase.locked;
  }

  bool beginAuthentication({bool biometric = false}) {
    if (!foreground ||
        checking ||
        phase == LockPhase.loading ||
        phase == LockPhase.unavailable) {
      return false;
    }
    _authenticationTicket = ++_revision;
    _biometric = biometric;
    phase = LockPhase.authenticating;
    return true;
  }

  bool finishAuthentication(bool success, {int? ticket}) {
    if (!checking ||
        _authenticationTicket == null ||
        ticket != null && ticket != _authenticationTicket) {
      return false;
    }
    _authenticationTicket = null;
    _pendingProof = null;
    phase = success ? LockPhase.unlocked : LockPhase.locked;
    if (success) {
      _backgroundAt = null;
      _pendingProof = foreground ? null : _elapsed();
    }
    return true;
  }

  void failClosed() {
    _revision++;
    _authenticationTicket = null;
    _pendingProof = null;
    phase = LockPhase.unavailable;
  }
}

class PinAttemptPolicy {
  int failures = 0;
  DateTime? blockedUntil;
  bool blocked(DateTime now) =>
      blockedUntil != null && now.isBefore(blockedUntil!);
  void failed(DateTime now) {
    failures++;
    if (failures >= 5) {
      blockedUntil = now.add(
        Duration(
          seconds: (30 * (1 << ((failures - 5).clamp(0, 5)))).clamp(30, 900),
        ),
      );
    }
  }

  void clear() {
    failures = 0;
    blockedUntil = null;
  }
}
