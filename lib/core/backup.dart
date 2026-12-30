import 'dart:convert';
import 'dart:math';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';
import 'package:drift/native.dart';

import 'database.dart';

/// Current on-disk backup envelope version.
const backupFormat = 1;

/// Tables copied by backup and restore, in dependency order.
const backupTables = [
  'accounts',
  'categories',
  'events',
  'entries',
  'settings',
  'cards',
  'budgets',
  'labels',
  'event_labels',
  'ious',
  'iou_payments',
  'loans',
  'installments',
  'alerts',
];

const _magic = 'PAISARO1';
const _saltLength = 16;
const _nonceLength = 12;
const _headerLength = 13;

class BackupException implements Exception {
  final String code;
  const BackupException(this.code);
  @override
  String toString() => 'BackupException($code)';
}

class BackupPreview {
  final int created, schema, format, netPaise;
  final Map<String, int> counts;
  const BackupPreview({
    required this.created,
    required this.schema,
    required this.format,
    required this.counts,
    required this.netPaise,
  });
  int get total => counts.values.fold(0, (a, b) => a + b);
}

/// Reads every financial table plus settings into a versioned map.
Future<Map<String, dynamic>> snapshot(Ledger db) async {
  return db.transaction(() async {
    final tables = <String, dynamic>{};
    for (final table in backupTables) {
      tables[table] = (await db.rows('SELECT * FROM $table'))
          .where(
            (row) => table != 'settings' || !_secretSetting('${row['key']}'),
          )
          .map((row) => Map<String, dynamic>.from(row))
          .toList();
    }
    return {
      'app': 'paisaro',
      'format': backupFormat,
      'schema': db.schemaVersion,
      'created': DateTime.now().millisecondsSinceEpoch,
      'tables': tables,
    };
  });
}

bool _secretSetting(String key) => RegExp(
  r'^(lock_|pin|biometric|backup_recovery_)',
  caseSensitive: false,
).hasMatch(key);
Object? _canonical(Object? value) {
  if (value is Map) {
    final keys = value.keys.map((k) => k.toString()).toList()..sort();
    return {for (final key in keys) key: _canonical(value[key])};
  }
  if (value is List) return value.map(_canonical).toList();
  return value;
}

Future<String> _checksum(Map<String, dynamic> data) async {
  final payload = Map<String, dynamic>.of(data)..remove('integrity');
  final hash = await Sha256().hash(
    utf8.encode(jsonEncode(_canonical(payload))),
  );
  return hash.bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
}

/// Encodes a snapshot. When [password] is supplied the payload is protected
/// with PBKDF2-HMAC-SHA256 and AES-256-GCM (salt and nonce are random).
Future<Uint8List> encodeBackup(Map<String, dynamic> data, {String? password}) =>
    Isolate.run(() => _encodeBackup(data, password: password));

Future<Uint8List> _encodeBackup(
  Map<String, dynamic> data, {
  String? password,
}) async {
  validateSnapshot(data);
  final protected = Map<String, dynamic>.of(data);
  protected['compatibility'] = {
    'application': 'paisaro',
    'minReaderFormat': 1,
    'maxSchema': Ledger.currentSchema,
  };
  protected['integrity'] = {
    'algorithm': 'SHA-256',
    'digest': await _checksum(protected),
  };
  final plain = utf8.encode(jsonEncode(protected));
  final builder = BytesBuilder(copy: false);
  builder.add(ascii.encode(_magic));
  builder.addByte(password == null ? 0 : 1);
  builder.add(List<int>.filled(4, 0));
  if (password == null) {
    builder.add(plain);
    return builder.toBytes();
  }
  final salt = _randomBytes(_saltLength);
  final nonce = _randomBytes(_nonceLength);
  final key = await _derive(password, salt);
  final box = await AesGcm.with256bits().encrypt(
    plain,
    secretKey: key,
    nonce: nonce,
  );
  builder.add(salt);
  builder.add(nonce);
  builder.add(box.cipherText);
  builder.add(box.mac.bytes);
  return builder.toBytes();
}

/// Decodes and validates a backup. Throws [BackupException] with a stable code:
/// `format`, `version`, `password`, `corrupt`.
Future<Map<String, dynamic>> decodeBackup(
  Uint8List bytes, {
  String? password,
}) => Isolate.run(() => _decodeBackup(bytes, password: password));

Future<Map<String, dynamic>> _decodeBackup(
  Uint8List bytes, {
  String? password,
}) async {
  if (bytes.length < _headerLength + 1 ||
      ascii.decode(bytes.sublist(0, 8), allowInvalid: true) != _magic) {
    throw const BackupException('format');
  }
  final encrypted = bytes[8] & 1 == 1;
  if (bytes[8] != 0 && bytes[8] != 1 ||
      bytes.sublist(9, 13).any((b) => b != 0)) {
    throw const BackupException('version');
  }
  final body = bytes.sublist(_headerLength);
  late final List<int> plain;
  if (!encrypted) {
    plain = body;
  } else {
    if (password == null || password.isEmpty) {
      throw const BackupException('password');
    }
    if (body.length <= _saltLength + _nonceLength + 16) {
      throw const BackupException('corrupt');
    }
    final salt = body.sublist(0, _saltLength);
    final nonce = body.sublist(_saltLength, _saltLength + _nonceLength);
    final rest = body.sublist(_saltLength + _nonceLength);
    final mac = rest.sublist(rest.length - 16);
    final cipher = rest.sublist(0, rest.length - 16);
    final key = await _derive(password, salt);
    try {
      plain = await AesGcm.with256bits().decrypt(
        SecretBox(cipher, nonce: nonce, mac: Mac(mac)),
        secretKey: key,
      );
    } on SecretBoxAuthenticationError {
      throw const BackupException('password');
    } catch (_) {
      throw const BackupException('corrupt');
    }
  }
  final Map<String, dynamic> data;
  try {
    data = jsonDecode(utf8.decode(plain)) as Map<String, dynamic>;
  } catch (_) {
    throw const BackupException('corrupt');
  }
  validateSnapshot(data);
  final integrity = data['integrity'];
  if (integrity != null) {
    if (integrity is! Map ||
        integrity['algorithm'] != 'SHA-256' ||
        integrity['digest'] is! String ||
        integrity['digest'] != await _checksum(data)) {
      throw const BackupException('integrity');
    }
  }
  return data;
}

/// Structural and referential validation; performs no database writes.
BackupPreview validateSnapshot(Map<String, dynamic> data) {
  if (data['app'] != 'paisaro' || data['format'] is! int) {
    throw const BackupException('format');
  }
  if (data['format'] != backupFormat) throw const BackupException('version');
  final schema = data['schema'];
  final created = data['created'];
  if (schema is! int || created is! int || schema < 1) {
    throw const BackupException('corrupt');
  }
  if (schema > Ledger.currentSchema) throw const BackupException('version');
  final tables = data['tables'];
  if (tables is! Map) throw const BackupException('corrupt');
  if (tables.keys.any((table) => !backupTables.contains(table))) {
    throw const BackupException('version');
  }
  final compatibility = data['compatibility'];
  if (compatibility != null &&
      (compatibility is! Map ||
          compatibility['application'] != 'paisaro' ||
          compatibility['minReaderFormat'] is! int ||
          compatibility['minReaderFormat'] > backupFormat)) {
    throw const BackupException('version');
  }
  final counts = <String, int>{};
  final events = <int>{};
  final accounts = <int>{};
  for (final table in backupTables) {
    final introduced = {
      'labels': 5,
      'event_labels': 5,
      'cards': 6,
      'budgets': 7,
      'ious': 8,
      'iou_payments': 8,
      'loans': 9,
      'installments': 9,
      'alerts': 10,
    };
    final list =
        tables[table] ??
        ((introduced[table] ?? 1) > schema ? <dynamic>[] : null);
    if (list is! List) throw const BackupException('corrupt');
    counts[table] = list.length;
    for (final row in list) {
      if (row is! Map) throw const BackupException('corrupt');
      if (row.keys.any(
        (key) => key is! String || !RegExp(r'^[a-z_]+$').hasMatch(key),
      )) {
        throw const BackupException('corrupt');
      }
      if ((table == 'labels' || table == 'categories') &&
          row['artwork'] != null) {
        final encoded = row['artwork'];
        if (encoded is! String || encoded.length > 100000) {
          throw const BackupException('corrupt');
        }
        try {
          final bytes = base64Decode(encoded);
          if (bytes.length < 33 ||
              bytes[0] != 137 ||
              ascii.decode(bytes.sublist(1, 4), allowInvalid: true) != 'PNG') {
            throw const BackupException('corrupt');
          }
          final header = ByteData.sublistView(bytes);
          for (final offset in [16, 20]) {
            final dim = header.getUint32(offset);
            if (dim < 1 || dim > 128) throw const BackupException('corrupt');
          }
        } on FormatException {
          throw const BackupException('corrupt');
        }
      }
      if (table == 'settings' && _secretSetting('${row['key']}')) {
        // Never import credentials from a file. Older backups may still carry
        // such rows; they are ignored rather than rejecting the whole backup.
        continue;
      }
      if (table == 'accounts' &&
          row['currency'] != null &&
          row['currency'] != 'INR') {
        throw const BackupException('currency');
      }
      if (table == 'events' && row['id'] is int) events.add(row['id'] as int);
      if (table == 'accounts' && row['id'] is int) {
        accounts.add(row['id'] as int);
      }
    }
  }
  var net = 0;
  for (final row in tables['entries'] as List) {
    final event = row['event'], account = row['account'], delta = row['delta'];
    if (event is! int || account is! int || delta is! int) {
      throw const BackupException('corrupt');
    }
    if (!events.contains(event) || !accounts.contains(account)) {
      throw const BackupException('corrupt');
    }
    net += delta;
  }
  return BackupPreview(
    created: created,
    schema: schema,
    format: data['format'] as int,
    counts: counts,
    netPaise: net,
  );
}

/// Replaces the whole ledger with [data] inside one transaction. Any failure
/// rolls the database back to its previous contents.
Future<void> restoreSnapshot(Ledger db, Map<String, dynamic> data) async {
  await Isolate.run(() => _validateRestoration(data));
  await _writeSnapshot(db, data);
}

Future<void> _validateRestoration(Map<String, dynamic> data) async {
  validateSnapshot(data);
  final integrity = data['integrity'];
  if (integrity != null &&
      (integrity is! Map ||
          integrity['algorithm'] != 'SHA-256' ||
          integrity['digest'] != await _checksum(data))) {
    throw const BackupException('integrity');
  }
  // Constraint validation in a disposable schema happens BEFORE touching the
  // destination. Only known identifiers from PRAGMA table_info may be inserted.
  final scratch = Ledger(NativeDatabase.memory());
  try {
    await _writeSnapshot(scratch, data);
  } finally {
    await scratch.close();
  }
}

Future<void> _writeSnapshot(Ledger db, Map<String, dynamic> data) async {
  final tables = data['tables'] as Map;
  for (final table in backupTables) {
    final columns = {
      for (final column in await db.rows('PRAGMA table_info($table)'))
        column['name']: column['type'],
    };
    for (final row in tables[table] as List? ?? const []) {
      if ((row as Map).keys.any((key) => !columns.containsKey(key))) {
        throw const BackupException('version');
      }
      for (final entry in row.entries) {
        final value = entry.value;
        if (value != null &&
            (columns[entry.key] == 'INTEGER'
                ? value is! int && value is! bool
                : value is! String)) {
          throw const BackupException('corrupt');
        }
      }
    }
  }
  await db.transaction(() async {
    await db.customStatement('PRAGMA defer_foreign_keys = ON');
    for (final table in backupTables.reversed) {
      await db.customStatement('DELETE FROM $table');
    }
    for (final table in backupTables) {
      for (final row in tables[table] as List? ?? const []) {
        final values = Map<String, dynamic>.from(row as Map);
        if (values.isEmpty) continue;
        if (table == 'settings' && _secretSetting('${values['key']}')) {
          continue;
        }
        final columns = values.keys.toList();
        await db.customStatement(
          'INSERT INTO $table (${columns.join(',')}) VALUES (${List.filled(columns.length, '?').join(',')})',
          [for (final column in columns) _valueFor(values[column])],
        );
      }
    }
    if ((data['schema'] as int) < 12) await db.markLegacyDefaults();
    // Notification rows are device state: a restored alert must be scheduled
    // again on this device instead of inheriting another device's armed flag.
    await db.customStatement('UPDATE alerts SET armed = 0');
    final check = await db.rows('PRAGMA foreign_key_check');
    if (check.isNotEmpty) throw const BackupException('corrupt');
    final integrity = await db.rows('PRAGMA integrity_check');
    if (integrity.length != 1 || integrity.first.values.first != 'ok') {
      throw const BackupException('corrupt');
    }
    final inconsistent = await db.rows("""
      SELECT e.id FROM events e JOIN accounts a ON a.id=e.source
      LEFT JOIN accounts d ON d.id=e.destination LEFT JOIN entries l ON l.event=e.id
      WHERE e.kind IN ('transfer','income','expense','opening','adjustment_up','adjustment_down')
      GROUP BY e.id HAVING COUNT(l.event) != CASE WHEN e.kind='transfer' THEN 2 ELSE 1 END
      OR COALESCE(SUM(CASE WHEN l.account=COALESCE(a.bank_id,a.id) THEN l.delta ELSE 0 END),0)
        != CASE WHEN e.kind IN ('expense','transfer','adjustment_down') OR (e.kind='opening' AND a.kind='Credit') THEN -e.amount ELSE e.amount END
      OR (e.kind='transfer' AND SUM(CASE WHEN l.account=COALESCE(d.bank_id,d.id) THEN l.delta ELSE 0 END)!=e.amount)
      LIMIT 1
    """);
    if (inconsistent.isNotEmpty) throw const BackupException('corrupt');
  });
}

Object? _valueFor(Object? value) {
  if (value == null) return null;
  if (value is int || value is double || value is String) return value;
  if (value is bool) return value ? 1 : 0;
  return value.toString();
}

/// Removes every financial row, preference and alert. The schema is retained.
Future<void> eraseEverything(Ledger db) async {
  // Zero freed pages while deleting, then rewrite the file, so erased amounts,
  // notes and account names cannot be recovered from SQLite free pages.
  await db.customStatement('PRAGMA secure_delete = ON');
  await db.transaction(() async {
    await db.customStatement('PRAGMA defer_foreign_keys = ON');
    for (final table in backupTables.reversed) {
      await db.customStatement('DELETE FROM $table');
    }
  });
  await db.transaction(() async {
    await db.seedCategories();
    await db.markLegacyDefaults();
  });
  await db.customStatement('VACUUM');
  // In WAL mode the rewrite above lands in the write-ahead log; truncate it so
  // erased rows are not left in the -wal file.
  await db.customStatement('PRAGMA wal_checkpoint(TRUNCATE)');
}

Uint8List _randomBytes(int length) {
  final random = Random.secure();
  return Uint8List.fromList(
    List<int>.generate(length, (_) => random.nextInt(256)),
  );
}

Future<SecretKey> _derive(String password, List<int> salt) => Pbkdf2(
  macAlgorithm: Hmac.sha256(),
  iterations: 210000,
  bits: 256,
).deriveKey(secretKey: SecretKey(utf8.encode(password)), nonce: salt);
