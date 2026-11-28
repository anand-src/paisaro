import 'package:flutter_test/flutter_test.dart';
import 'package:paisaro/core/lock_session.dart';

void main() {
  test(
    'explicit relock invalidates an outstanding authentication callback',
    () {
      final session = LockSession();
      session.configure(enabled: true, timeout: Duration.zero, initial: true);
      expect(session.beginAuthentication(), isTrue);
      session.lock();
      session.finishAuthentication(true);
      expect(session.phase, LockPhase.locked);
    },
  );

  test(
    'storage failure cannot be overwritten by late authentication success',
    () {
      final session = LockSession();
      session.configure(enabled: true, timeout: Duration.zero, initial: true);
      session.beginAuthentication();
      session.failClosed();
      session.finishAuthentication(true);
      expect(session.phase, LockPhase.unavailable);
    },
  );
  test('an old ticket cannot complete a newer authentication', () {
    final session = LockSession();
    session.configure(enabled: true, timeout: Duration.zero, initial: true);
    session.beginAuthentication();
    final old = session.authenticationTicket;
    session.lock();
    session.beginAuthentication();
    final current = session.authenticationTicket;
    expect(session.finishAuthentication(true, ticket: old), isFalse);
    expect(session.phase, LockPhase.authenticating);
    expect(session.finishAuthentication(true, ticket: current), isTrue);
  });
  test('background PIN completion cannot unlock on resume', () {
    final session = LockSession();
    session.configure(
      enabled: true,
      timeout: const Duration(minutes: 1),
      initial: true,
    );
    session.beginAuthentication();
    final ticket = session.authenticationTicket;
    session.background();
    expect(session.finishAuthentication(true, ticket: ticket), isFalse);
    session.resume();
    expect(session.phase, LockPhase.locked);
  });
}
