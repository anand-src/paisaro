import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paisaro/core/database.dart';

void main() {
  test('custom category and labels preserve a single global expense and rollback invalid edits', () async {
    final db = Ledger(NativeDatabase.memory());
    addTearDown(db.close);
    await db.account('Cash', 10000);
    await db.saveGroup(label: false, name: 'Travel pass', color: 2, icon: 3);
    for (var n = 0; n < 6; n++) {
      await db.saveGroup(label: true, name: 'Label $n', color: n % 5);
    }
    final date = DateTime(2026, 3, 31);
    await db.post(
      'expense',
      410,
      1,
      category: 21,
      labels: {1, 2, 3, 4, 5},
      date: date,
    );
    expect((await db.spending(date)).single['spent'], 410);
    expect(await db.history(label: 2, query: 'Label 0'), hasLength(1));
    expect(
      (await db.labelTotals(
        3,
        DateTime(2026, 3),
        DateTime(2026, 4),
      ))['expense'],
      410,
    );
    await expectLater(
      db.post(
        'expense',
        999,
        1,
        category: 21,
        edit: 2,
        labels: {1, 2, 3, 4, 5, 6},
      ),
      throwsFormatException,
    );
    await expectLater(
      db.post('expense', 999, 1, category: 21, edit: 2, labels: {999}),
      throwsA(anything),
    );
    expect(await db.eventLabels(2), {1, 2, 3, 4, 5});
    expect((await db.spending(date)).single['spent'], 410);
    await db.saveGroup(
      label: false,
      name: 'Metro pass',
      color: 4,
      icon: 0,
      id: 21,
      archived: true,
    );
    await expectLater(
      db.post('expense', 1, 1, category: 21),
      throwsFormatException,
    );
    await db.post('expense', 400, 1, category: 21, edit: 2, date: date);
    expect(await db.eventLabels(2), hasLength(5));
    await db.remove(2);
    expect(await db.eventLabels(2), isEmpty);
  });
}
