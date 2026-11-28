import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paisaro/core/database.dart';
import 'package:paisaro/core/money.dart';

void main() {
  test('unsupported legacy currency cannot be silently relabeled by the INR editor', () async {
    final db = Ledger(NativeDatabase.memory());
    addTearDown(db.close);
    await db.account('Legacy fixture', 12345);
    // Disposable compatibility fixture only: production constraints are not relaxed.
    await db.customStatement('PRAGMA ignore_check_constraints=ON');
    await db.customStatement("UPDATE accounts SET currency='USD' WHERE id=1");
    await db.customStatement('PRAGMA ignore_check_constraints=OFF');
    await expectLater(
      db.updateAccount(
        1,
        'Renamed',
        archived: false,
        included: true,
        preferred: false,
        currency: 'INR',
      ),
      throwsFormatException,
    );
    expect(
      (await db.rows('SELECT currency FROM accounts')).single['currency'],
      'USD',
    );
    expect(
      (await db.rows('SELECT SUM(delta) n FROM entries')).single['n'],
      12345,
    );
  });
  test(
    'Indian grouping and paise remain exact for large and decimal values',
    () {
      expect(rupees(12545050), '₹1,25,450.50');
      expect(rupees(10000000000), '₹10,00,00,000.00');
      expect(parsePaise('90000000.50'), 9000000050);
    },
  );
}
