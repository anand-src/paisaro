import 'dart:convert';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paisaro/core/database.dart';

void main() {
  test(
    'reversing a repayment restores principal and account balance',
    () async {
      final db = Ledger(NativeDatabase.memory());
      addTearDown(db.close);
      await db.account('Cash', 100000);
      final date = DateTime(2026, 11, 1);
      await db.createIou('Asha', 20000, 1, true, date);
      await db.repayIou(2, 5000, 1, date);
      expect(
        (await db.rows('SELECT remaining FROM iou_balances'))
            .single['remaining'],
        15000,
      );
      final payment =
          (await db.rows('SELECT event FROM iou_payments')).single['event']
              as int;
      await db.removeIouPayment(payment);
      expect(
        (await db.rows('SELECT remaining FROM iou_balances'))
            .single['remaining'],
        20000,
      );
      expect(
        (await db.rows('SELECT COALESCE(SUM(delta),0) n FROM entries'))
            .single['n'],
        80000,
      );
      expect(await db.rows('SELECT COUNT(*) n FROM iou_payments'), [
        {'n': 0},
      ]);
      expect((await db.rows('SELECT COUNT(*) n FROM events')).single['n'], 2);
    },
  );

  test('settling in full leaves a zero balance and stays settled', () async {
    final db = Ledger(NativeDatabase.memory());
    addTearDown(db.close);
    await db.account('Bank', 50000);
    final date = DateTime(2026, 11, 2);
    await db.createIou('Borrowed', 12000, 1, false, date);
    await db.repayIou(2, 12000, 1, date);
    expect(
      (await db.rows('SELECT remaining FROM iou_balances')).single['remaining'],
      0,
    );
    await expectLater(db.repayIou(2, 1, 1, date), throwsFormatException);
    expect(await db.spending(date), isEmpty);
  });

  test('English and Hindi resources define the same non-empty keys', () {
    final en = jsonDecode(
      File('lib/l10n/app_en.arb').readAsStringSync(),
    ) as Map<String, dynamic>;
    final hi = jsonDecode(
      File('lib/l10n/app_hi.arb').readAsStringSync(),
    ) as Map<String, dynamic>;
    expect(
      hi.keys.where((k) => !k.startsWith('@')).toSet(),
      en.keys.where((k) => !k.startsWith('@')).toSet(),
    );
    for (final entry in en.entries) {
      if (entry.key.startsWith('@')) continue;
      expect(entry.value, isA<String>(), reason: entry.key);
      expect((entry.value as String).trim(), isNotEmpty, reason: entry.key);
    }
    for (final entry in hi.entries) {
      if (entry.key.startsWith('@')) continue;
      expect((entry.value as String).trim(), isNotEmpty, reason: entry.key);
    }
  });
}
