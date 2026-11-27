enum LockPhase { loading, locked, authenticating, unlocked, unavailable }

/// Monotonic, centralized lifecycle policy. Inactive system dialogs shield
/// private content but only paused/hidden starts the background timeout.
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
  void start() {
    phase = LockPhase.loading;
    foreground = true;
    _backgroundAt = null;
    _pendingProof = null;
  }

  bool get checking => phase == LockPhase.authenticating;
  bool get protected => !foreground || phase != LockPhase.unlocked;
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

  void lock() {
    _pendingProof = null;
    if (enabled) phase = LockPhase.locked;
  }

  bool beginAuthentication() {
    if (checking ||
        phase == LockPhase.loading ||
        phase == LockPhase.unavailable) {
      return false;
    }
    phase = LockPhase.authenticating;
    return true;
  }

  void finishAuthentication(bool success) {
    phase = success ? LockPhase.unlocked : LockPhase.locked;
    if (success) {
      _backgroundAt = null;
      _pendingProof = foreground ? null : _elapsed();
    }
  }

  void failClosed() {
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
