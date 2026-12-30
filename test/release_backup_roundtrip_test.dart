import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paisaro/core/backup.dart';
import 'package:paisaro/core/backup_io.dart';
import 'package:paisaro/core/database.dart';

void main() {
  test('verified file restores all fixture tables into a clean reopened database', () async {
    final root = Directory.systemTemp;
    final folder = await root.createTemp('paisaro-roundtrip-');
    addTearDown(() => folder.delete(recursive: true));
    final source = Ledger(NativeDatabase.memory());
    addTearDown(source.close);
    await source.account('Fixture bank', 1000000);
    await source.account('Fixture cash', 25000, kind: 'Cash');
    await source.customStatement(
      "INSERT INTO labels(id,name,color) VALUES(1,'Fixture label',2)",
    );
    await source.post(
      'expense',
      12550,
      1,
      category: 1,
      note: 'Fixture expense',
      labels: {1},
    );
    await source.post('transfer', 20000, 1, destination: 2);
    await source.createLoan(
      'Fixture loan',
      'Fixture lender',
      1,
      100000,
      1200,
      12,
      DateTime(2026, 1),
      5,
      true,
      'Fixture notes',
    );
    await source.payInstallment(1, 1, 1, DateTime(2026, 2, 5));
    await source.setting('lock_credential_v2', 'fixture-secret-not-exported');
    final expected = await snapshot(source);
    const password = 'phase9f-synthetic-fixture';
    final backup = File('${folder.path}/fixture.paisaro');
    await exportVerifiedBackup(
      source,
      password: password,
      save: (bytes) async {
        await backup.writeAsBytes(bytes, flush: true);
        return backup.uri;
      },
    );
    final bytes = await readBackupDocument(backup.uri);
    final decoded = await decodeBackup(bytes, password: password);
    expect(decoded['tables'], expected['tables']);
    expect(decoded.toString(), isNot(contains('fixture-secret-not-exported')));
    final databaseFile = File('${folder.path}/restored.sqlite');
    final target = Ledger(NativeDatabase(databaseFile));
    try {
      await restoreSnapshot(target, decoded);
    } finally {
      await target.close();
    }
    final reopened = Ledger(NativeDatabase(databaseFile));
    addTearDown(reopened.close);
    expect((await snapshot(reopened))['tables'], expected['tables']);
    expect(await reopened.rows('PRAGMA foreign_key_check'), isEmpty);
    expect(
      await reopened.rows(
        'SELECT account,SUM(delta) balance FROM entries GROUP BY account ORDER BY account',
      ),
      await source.rows(
        'SELECT account,SUM(delta) balance FROM entries GROUP BY account ORDER BY account',
      ),
    );

    // A failed decode must never reach restore or disturb the persisted ledger.
    final before = await snapshot(reopened);
    Future<void> restoreFile(File file, String candidate) async {
      final payload = await decodeBackup(
        await readBackupDocument(file.uri),
        password: candidate,
      );
      await restoreVerifiedBackup(reopened, payload);
    }

    await expectLater(
      restoreFile(backup, 'wrong-fixture-password'),
      throwsA(
        isA<BackupException>().having(
          (error) => error.code,
          'code',
          'password',
        ),
      ),
    );
    expect((await snapshot(reopened))['tables'], before['tables']);
    final truncated = File('${folder.path}/truncated.paisaro');
    await truncated.writeAsBytes(bytes.sublist(0, bytes.length ~/ 2));
    await expectLater(
      restoreFile(truncated, password),
      throwsA(isA<BackupException>()),
    );
    expect((await snapshot(reopened))['tables'], before['tables']);
  });
}
