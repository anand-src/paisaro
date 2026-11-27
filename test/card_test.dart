import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paisaro/core/database.dart';

void main() {
  test('card spending and partial or full settlement reconcile without new expenses', () async {
    final db = Ledger(NativeDatabase.memory());
    addTearDown(db.close);
    await db.account('Bank', 1000000);
    await db.account(
      'Visa',
      10000,
      kind: 'Credit',
      creditLimit: 50000,
      cycle: 31,
      due: 15,
    );
    Future<int> balance(int id) async =>
        (await db.rows('SELECT SUM(delta) n FROM entries WHERE account=$id'))
            .single['n'];
    await db.post('expense', 50000, 2, category: 1);
    expect(await balance(2), -60000);
    await db.post('transfer', 10000, 1, destination: 2);
    await expectLater(
      db.post('transfer', 50001, 1, destination: 2),
      throwsFormatException,
    );
    await db.post('transfer', 50000, 1, destination: 2);
    expect(await balance(2), 0);
    expect(await balance(1), 940000);
    expect((await db.spending(DateTime.now())).single['spent'], 50000);
    expect(await db.history(kind: 'transfer', account: 2), hasLength(2));
    await expectLater(
      db.account('Bad', 0, kind: 'Credit', creditLimit: 5000, cycle: 32),
      throwsA(anything),
    );
    expect(await db.rows('SELECT id FROM accounts'), hasLength(2));
  });
}
