import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paisaro/core/database.dart';
import 'package:paisaro/core/money.dart';

void main() {
  test('exact Indian currency', () {
    expect(parsePaise('123456.78'), 12345678);
    expect(rupees(12345678), '₹1,23,456.78');
    expect(() => parsePaise('0.001'), throwsFormatException);
  });
  test('expense, transfer, rollback, edit and delete reconcile', () async {
    final db = Ledger(NativeDatabase.memory());
    addTearDown(db.close);
    await db.account('Bank', 1000000);
    await db.account('Cash', 0);
    await db.post('expense', 50000, 1, category: 1);
    Future<int> total() async =>
        (await db.rows('SELECT SUM(delta) n FROM entries')).single['n'];
    expect(await total(), 950000);
    await db.post('transfer', 100000, 1, destination: 2);
    expect(await total(), 950000);
    await expectLater(
      db.post('transfer', 500, 1, destination: 999, edit: 3),
      throwsA(anything),
    );
    expect(
      (await db.rows('SELECT amount FROM events WHERE id=3')).single['amount'],
      100000,
    );
    await db.post('expense', 25000, 1, category: 1, edit: 2);
    expect(await total(), 975000);
    await db.remove(2);
    expect(await total(), 1000000);
  });
}
