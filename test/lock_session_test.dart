import 'package:flutter_test/flutter_test.dart';
import 'package:paisaro/core/lock_session.dart';

void main() {
  late Duration clock;
  late LockSession session;
  setUp(() {
    clock = Duration.zero;
    session = LockSession(elapsed: () => clock);
    session.configure(
      enabled: true,
      timeout: const Duration(seconds: 30),
      initial: true,
    );
  });
  void unlock() {
    expect(session.beginAuthentication(), isTrue);
    session.finishAuthentication(true);
  }

  test('preview remains visible only when the app lock is disabled', () {
    session.configure(enabled: false, timeout: Duration.zero);
    session.inactive();
    expect(session.protected, isFalse);
    session.background();
    expect(session.protected, isFalse);
    session.resume();
    session.configure(enabled: true, timeout: Duration.zero, initial: true);
    unlock();
    session.inactive();
    expect(session.protected, isTrue);
    session.background();
    session.resume();
    expect(session.phase, LockPhase.locked);
  });

  test(
    'inactive dialogs shield content without starting a background timer',
    () {
      unlock();
      session.inactive();
      expect(session.protected, isTrue);
      clock = const Duration(minutes: 2);
      session.resume();
      expect(session.protected, isFalse);
    },
  );
  test('background timeout uses exact monotonic boundary', () {
    unlock();
    session.background();
    clock = const Duration(seconds: 29);
    session.resume();
    expect(session.phase, LockPhase.unlocked);
    session.background();
    clock = const Duration(seconds: 59);
    session.resume();
    expect(session.phase, LockPhase.locked);
  });
  test('successful authentication clears expired background timestamps', () {
    session.background();
    clock = const Duration(minutes: 2);
    session.resume();
    unlock();
    session.resume();
    expect(session.protected, isFalse);
  });
  test(
    'authentication is single flight and cancellation keeps PIN gate locked',
    () {
      expect(session.beginAuthentication(), isTrue);
      expect(session.beginAuthentication(), isFalse);
      session.inactive();
      session.resume();
      session.finishAuthentication(false);
      expect(session.phase, LockPhase.locked);
      expect(session.beginAuthentication(), isTrue);
    },
  );
  test(
    'auth result before resume remains shielded and only fresh proof unlocks',
    () {
      session.beginAuthentication();
      session.inactive();
      session.finishAuthentication(true);
      expect(session.protected, isTrue);
      clock = const Duration(seconds: 2);
      session.resume();
      expect(session.protected, isFalse);
      session.lock();
      session.beginAuthentication();
      session.background();
      session.finishAuthentication(true);
      clock = const Duration(seconds: 6);
      session.resume();
      expect(session.phase, LockPhase.locked);
    },
  );
  test('explicit lock invalidates pending resume proof', () {
    session.beginAuthentication();
    session.inactive();
    session.finishAuthentication(true);
    session.lock();
    session.resume();
    expect(session.phase, LockPhase.locked);
  });
  test('a stale authentication ticket can never unlock after a relock', () {
    unlock();
    expect(session.beginAuthentication(), isTrue);
    final ticket = session.authenticationTicket;
    expect(ticket, isNotNull);
    // A relock while the (slow, isolated) PIN derivation is running.
    session.lock(force: true);
    expect(session.finishAuthentication(true, ticket: ticket), isFalse);
    expect(session.phase, LockPhase.locked);
    // Replaying the same ticket after a real unlock must also fail.
    expect(session.beginAuthentication(), isTrue);
    final second = session.authenticationTicket;
    expect(session.finishAuthentication(true, ticket: second), isTrue);
    expect(session.phase, LockPhase.unlocked);
    expect(session.finishAuthentication(true, ticket: second), isFalse);
  });
  test('immediate policy locks after pause, not ordinary resume', () {
    session.configure(enabled: true, timeout: Duration.zero);
    unlock();
    session.resume();
    expect(session.protected, isFalse);
    session.background();
    session.resume();
    expect(session.phase, LockPhase.locked);
  });
  test('unavailable credentials fail closed', () {
    unlock();
    session.failClosed();
    expect(session.protected, isTrue);
    expect(session.beginAuthentication(), isFalse);
  });
  test('PIN backoff begins at five failures and is capped', () {
    final policy = PinAttemptPolicy();
    final now = DateTime(2026);
    for (var i = 0; i < 4; i++) {
      policy.failed(now);
    }
    expect(policy.blocked(now), isFalse);
    policy.failed(now);
    expect(policy.blocked(now), isTrue);
    expect(policy.blocked(now.add(const Duration(seconds: 30))), isFalse);
    for (var i = 0; i < 20; i++) {
      policy.failed(now);
    }
    expect(policy.blockedUntil, now.add(const Duration(minutes: 15)));
    policy.clear();
    expect(policy.blocked(now), isFalse);
  });
}
