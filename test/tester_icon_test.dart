import 'dart:convert';
import 'dart:ui' as ui;

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paisaro/app/image_thumbnail.dart';
import 'package:paisaro/core/backup.dart';
import 'package:paisaro/core/database.dart';

void main() {
  test(
    'private icon retains PNG transparency, aspect ratio and backup bytes',
    () async {
      final recorder = ui.PictureRecorder();
      ui.Canvas(recorder).drawRect(
        const ui.Rect.fromLTWH(100, 50, 200, 100),
        ui.Paint()..color = const ui.Color(0xff3344dd),
      );
      final picture = recorder.endRecording();
      final original = await picture.toImage(400, 200);
      final source = await original.toByteData(format: ui.ImageByteFormat.png);
      final bytes = await pngThumbnail(source!.buffer.asUint8List(), 128);
      original.dispose();
      picture.dispose();
      final codec = await ui.instantiateImageCodec(bytes);
      final frame = await codec.getNextFrame();
      expect(frame.image.width, 128);
      expect(frame.image.height, 64);
      final pixels = await frame.image.toByteData();
      expect(pixels!.getUint8(3), 0);
      frame.image.dispose();
      codec.dispose();

      final sourceDb = Ledger(NativeDatabase.memory());
      final restored = Ledger(NativeDatabase.memory());
      addTearDown(sourceDb.close);
      addTearDown(restored.close);
      await sourceDb.account('Icon fixture', 556800);
      await sourceDb.post('expense', 250000, 1, category: 1);
      await sourceDb.customStatement(
        'UPDATE categories SET artwork=?,symbol=10,tint=? WHERE id=1',
        [base64Encode(bytes), 0xff3344dd],
      );
      final decoded = await decodeBackup(
        await encodeBackup(
          await snapshot(sourceDb),
          password: 'fixture-password',
        ),
        password: 'fixture-password',
      );
      await restoreSnapshot(restored, decoded);
      final row = (await restored.query(
        'SELECT artwork FROM categories WHERE id=?',
        [1],
      )).single;
      expect(base64Decode(row['artwork']), bytes);
      expect(await restored.eligibleBalance(), 306800);
    },
  );
}
