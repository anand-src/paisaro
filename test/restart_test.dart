import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paisaro/core/database.dart';

void main() {
  test(
    'first account, exact opening balance and preferences survive reopening',
    () async {
      final dir = await Directory.systemTemp.createTemp('paisaro-restart-');
      addTearDown(() => dir.delete(recursive: true));
      final file = File('${dir.path}/book.sqlite');
      var db = Ledger(NativeDatabase(file));
      expect(await db.rows('SELECT * FROM accounts'), isEmpty);
      await db.account('घर', 12345678);
      await db.setting('language', 'hi');
      await db.setting('theme', 'dark');
      await db.setting('hidden', 'true');
      await db.close();
      db = Ledger(NativeDatabase(file));
      addTearDown(db.close);
      expect((await db.rows('SELECT name FROM accounts')).single['name'], 'घर');
      expect(
        (await db.rows('SELECT SUM(delta) n FROM entries')).single['n'],
        12345678,
      );
      expect(
        await db.rows("SELECT * FROM events WHERE kind='income'"),
        isEmpty,
      );
      expect(
        {
          for (final row in await db.rows('SELECT * FROM settings'))
            row['key']: row['value'],
        },
        {'language': 'hi', 'theme': 'dark', 'hidden': 'true'},
      );
    },
  );
}
