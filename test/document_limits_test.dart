import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paisaro/core/backup.dart';
import 'package:paisaro/core/backup_io.dart';
import 'package:paisaro/core/csv_io.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final tooLarge = throwsA(
    isA<BackupException>().having((e) => e.code, 'reason', 'size'),
  );
  test(
    'local files stop at their limit and still accept the exact limit',
    () async {
      final temp = await Directory.systemTemp.createTemp('paisaro-doc-');
      addTearDown(() => temp.delete(recursive: true));
      final file = await File('${temp.path}/file').writeAsBytes([1, 2, 3, 4]);
      expect(await readBackupDocument(file.uri, maxBytes: 4), [1, 2, 3, 4]);
      await expectLater(readBackupDocument(file.uri, maxBytes: 3), tooLarge);
      await expectLater(
        readBackupDocument(Uri.parse('https://example.invalid/file')),
        throwsA(isA<BackupException>()),
      );
    },
  );
  test(
    'document channel uses the requested cap and handles provider refusal',
    () async {
      const channel = MethodChannel('app.paisaro/device');
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
      final uri = Uri.parse('content://documents/one');
      messenger.setMockMethodCallHandler(channel, (call) async {
        expect(call.arguments['maxBytes'], maxPhotoBytes);
        throw PlatformException(code: 'document_size');
      });
      await expectLater(
        readBackupDocument(uri, maxBytes: maxPhotoBytes),
        tooLarge,
      );
      messenger.setMockMethodCallHandler(channel, (call) async => Uint8List(5));
      await expectLater(readBackupDocument(uri, maxBytes: 4), tooLarge);
      expect((await readBackupDocument(uri, maxBytes: 5)).length, 5);
    },
  );
  test(
    'CSV background parser keeps quoted newlines, commas, BOM and Hindi',
    () async {
      final result = await parseCsvBytes(
        utf8.encode('\ufeffDate,Note\r\n2026-01-03,"खाना, चाय\nLunch"'),
      );
      expect(result.headers, ['Date', 'Note']);
      expect(result.rows.single.last, 'खाना, चाय\nLunch');
    },
  );
  test(
    'CSV rejects invalid encoding, oversized files and excessive columns',
    () async {
      await expectLater(
        parseCsvBytes(Uint8List.fromList([255, 255])),
        throwsFormatException,
      );
      await expectLater(
        parseCsvBytes(Uint8List(maxCsvBytes + 1)),
        throwsA(isA<CsvLimitException>()),
      );
      await expectLater(
        parseCsvBytes(utf8.encode(List.filled(129, 'a').join(','))),
        throwsA(isA<CsvLimitException>()),
      );
      expect(parseCsv(List.filled(128, 'a').join(',')).headers.length, 128);
    },
  );
}
