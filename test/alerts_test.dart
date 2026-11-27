import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paisaro/core/database.dart';

void main() {
  test('reminder records deduplicate and cancel on settlement', () async {
    final db = Ledger(NativeDatabase.memory());
    addTearDown(db.close);
    final date = DateTime(2026, 11);
    await db.account('Cash', 10000);
    await db.createIou('Sam', 1000, 1, true, date, due: date);
    await db.setting('notify_iou', 'true');
    await db.reconcileAlerts(date);
    await db.reconcileAlerts(date);
    expect(await db.rows('SELECT * FROM alerts WHERE active=1'), hasLength(1));
    await db.repayIou(2, 1000, 1, date);
    await db.reconcileAlerts(date);
    expect(await db.rows('SELECT * FROM alerts WHERE active=1'), isEmpty);
  });
}
