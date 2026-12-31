import 'dart:convert';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:csv/csv.dart';

import 'database.dart';
import 'finance_insights.dart';

/// Canonical export header. Import auto-detection also accepts common aliases.
const csvHeaders = [
  'Date',
  'Time',
  'Type',
  'Amount',
  'Account',
  'Destination',
  'Category',
  'Labels',
  'Note',
];

class CsvTable {
  final List<String> headers;
  final List<List<String>> rows;
  const CsvTable(this.headers, this.rows);
}

class CsvColumnMap {
  int? date, time, type, amount, account, destination, category, labels, note;
  CsvColumnMap();

  CsvColumnMap.detect(List<String> headers) {
    for (var i = 0; i < headers.length; i++) {
      final name = headers[i].trim().toLowerCase();
      if (name.isEmpty) continue;
      if (date == null && name.contains('date')) {
        date = i;
      } else if (time == null && name == 'time') {
        time = i;
      } else if (type == null && name.contains('type')) {
        type = i;
      } else if (amount == null && name.contains('amount')) {
        amount = i;
      } else if (destination == null &&
          (name.contains('destination') || name.contains('to account'))) {
        destination = i;
      } else if (account == null && name.contains('account')) {
        account = i;
      } else if (category == null && name.contains('category')) {
        category = i;
      } else if (labels == null &&
          (name.contains('label') || name.contains('tag'))) {
        labels = i;
      } else if (note == null &&
          (name.contains('note') ||
              name.contains('description') ||
              name.contains('narration'))) {
        note = i;
      }
    }
  }

  bool get complete => date != null && amount != null && account != null;
}

class CsvRecord {
  final int row;
  final String kind;
  final int amount;
  final int account;
  final int? destination;
  final int? category;
  final String note;
  final DateTime date;
  final Set<int> labels;
  const CsvRecord({
    required this.row,
    required this.kind,
    required this.amount,
    required this.account,
    required this.destination,
    required this.category,
    required this.note,
    required this.date,
    required this.labels,
  });
}

class CsvIssue {
  final int row;
  final String code;
  const CsvIssue(this.row, this.code);
}

class CsvPlan {
  final List<CsvRecord> valid;
  final List<CsvIssue> invalid;
  final int duplicates;
  final int total;
  const CsvPlan({
    required this.valid,
    required this.invalid,
    required this.duplicates,
    required this.total,
  });
}

const maxCsvBytes = 16 * 1024 * 1024;

class CsvLimitException implements Exception {
  const CsvLimitException();
}

/// Keep decoding and table construction off the UI isolate.
Future<CsvTable> parseCsvBytes(Uint8List bytes) async {
  if (bytes.length > maxCsvBytes) throw const CsvLimitException();
  return Isolate.run(() => parseCsv(utf8.decode(bytes)));
}

class JsonInsteadOfCsv implements Exception {
  const JsonInsteadOfCsv();
}

/// Parses text into a header row plus data rows. A UTF-8 BOM is ignored.
CsvTable parseCsv(String text) {
  final clean = text
      .replaceFirst('\ufeff', '')
      .replaceAll('\r\n', '\n')
      .replaceAll('\r', '\n');
  // A backup is a single JSON object. Never show its contents as headings.
  if (RegExp(r'^\s*(?:\[\s*)?\{\s*"[^"]+"\s*:').hasMatch(clean)) {
    throw const JsonInsteadOfCsv();
  }
  var cellsRead = 0;
  var rowsRead = 0;
  final raw = CsvDecoder(
    fieldDelimiter: ',',
    dynamicTyping: false,
    fieldTransform: (value, index, _) {
      // Bound allocations as fields arrive, before constructing all rows.
      if (index == 0) rowsRead++;
      if (index >= 128 || rowsRead > 100001 || ++cellsRead > 1000000) {
        throw const CsvLimitException();
      }
      return value;
    },
  ).convert(clean);
  final rows = <List<String>>[];
  for (final row in raw) {
    final cells = row
        .map((cell) => cell == null ? '' : cell.toString())
        .toList();
    if (cells.every((cell) => cell.trim().isEmpty)) continue;
    rows.add(cells);
  }
  if (rows.isEmpty) return const CsvTable([], []);
  return CsvTable(rows.first, rows.skip(1).toList());
}

/// Builds an Excel-compatible UTF-8 CSV with a BOM. Text cells that start with
/// a formula character are prefixed with an apostrophe.
Future<String> exportCsv(
  Ledger db, {
  DateTime? start,
  DateTime? end,
  int? account,
}) async {
  final where = <String>["e.kind!='opening'"];
  final args = <Object?>[];
  if (start != null) {
    where.add('e.stamp>=?');
    args.add(start.millisecondsSinceEpoch);
  }
  if (end != null) {
    where.add('e.stamp<?');
    args.add(end.millisecondsSinceEpoch);
  }
  if (account != null) {
    where.add(
      '(e.source=? OR e.destination=? OR EXISTS(SELECT 1 FROM entries l WHERE l.event=e.id AND l.account=?))',
    );
    args.addAll([account, account, account]);
  }
  final rows = await db.query(
    """SELECT e.id,e.stamp,e.kind,e.amount,e.note,a.name account,d.name destination,c.name category,(SELECT group_concat(l.name,'|') FROM event_labels x JOIN labels l ON l.id=x.label WHERE x.event=e.id) labels FROM events e JOIN accounts a ON a.id=e.source LEFT JOIN accounts d ON d.id=e.destination LEFT JOIN categories c ON c.id=e.category WHERE ${where.join(' AND ')} ORDER BY e.stamp,e.id""",
    args,
  );
  final output = <List<String>>[
    csvHeaders,
    for (final row in rows) _exportRow(row),
  ];
  return const CsvEncoder(addBom: true, lineDelimiter: '\r\n').convert(output);
}

List<String> _exportRow(Map<String, dynamic> row) {
  final date = DateTime.fromMillisecondsSinceEpoch(row['stamp'] as int);
  final kind = switch (row['kind']) {
    'income' => 'Income',
    'expense' => 'Expense',
    'transfer' => 'Transfer',
    'adjustment_up' => 'Balance correction (increase)',
    'adjustment_down' => 'Balance correction (decrease)',
    'loan' => 'Loan disbursement',
    'emi' => 'EMI principal',
    'lend' => 'Money lent',
    'borrow' => 'Money borrowed',
    'received' || 'repaid' => 'Repayment',
    _ => row['kind'].toString(),
  };
  return [
    _date(date),
    _time(date),
    kind,
    _amount(row['amount'] as int),
    _text(row['account'] as String? ?? ''),
    _text(row['destination'] as String? ?? ''),
    _text(row['category'] as String? ?? ''),
    _text(row['labels'] as String? ?? ''),
    _text(row['note'] as String? ?? ''),
  ];
}

/// Same escaped, paise-exact format as the existing export, scoped by Search.
String exportHistoryRows(List<Map<String, dynamic>> rows) =>
    const CsvEncoder(addBom: true, lineDelimiter: '\r\n').convert([
      csvHeaders,
      for (final row in rows)
        _exportRow({
          ...row,
          'destination': row['target'],
          'category': row['title'],
          'labels': row['export_labels'] ?? row['label_names'],
        }),
    ]);

/// Exports every event matching a Search scope (query, type, account,
/// category, label, amount and period), using the same filter builder as the
/// visible Search results. Unlike [exportCsv] this cannot drift from the
/// on-screen filters because it carries the whole scope.
Future<String> exportHistoryScope(Ledger db, HistoryScope scope) async {
  final rows = await db.history(
    query: scope.query,
    kind: scope.kind,
    account: scope.account,
    category: scope.category,
    label: scope.label,
    start: scope.start,
    end: scope.end,
    minimum: scope.minimum,
    maximum: scope.maximum,
    limit: null,
  );
  return exportHistoryRows(rows);
}

String _date(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

String _time(DateTime date) =>
    '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';

String _amount(int paise) {
  final sign = paise < 0 ? '-' : '';
  final value = paise.abs();
  return '$sign${value ~/ 100}.${(value % 100).toString().padLeft(2, '0')}';
}

String _text(String value) {
  var text = value.trim();
  if (text.isNotEmpty && '=+-@\t\r\n'.contains(text[0])) text = "'$text";
  return text;
}

/// Validates mapped rows against the live ledger without writing anything.
Future<CsvPlan> planCsv(Ledger db, CsvTable table, CsvColumnMap map) async {
  if (!map.complete) throw const FormatException();
  final accounts = await db.rows('SELECT * FROM accounts');
  final categories = await db.rows('SELECT * FROM categories');
  final labels = await db.rows('SELECT * FROM labels');
  final accountByName = {
    for (final a in accounts) (a['name'] as String).toLowerCase(): a,
  };
  final categoryByName = {
    for (final c in categories)
      '${(c['name'] as String).toLowerCase()}|${c['kind']}': c,
  };
  final labelByName = {
    for (final l in labels) (l['name'] as String).toLowerCase(): l['id'] as int,
  };
  final preferred =
      accounts
              .where((a) => a['preferred'] == 1 && a['archived'] == 0)
              .firstOrNull?['id']
          as int?;
  int ownerOf(Map<String, dynamic> a) =>
      (a['bank_id'] as int?) ?? a['id'] as int;

  // Card debt changes as rows are planned, so later rows are checked against
  // the same running balance the atomic import would see.
  final cardDebt = {
    for (final row in await db.rows(
      'SELECT c.account account,-COALESCE(SUM(e.delta),0) debt FROM cards c LEFT JOIN entries e ON e.account=c.account GROUP BY c.account',
    ))
      row['account'] as int: row['debt'] as int,
  };

  final parsed = <(int, DateTime, String, int, Map<String, dynamic>, String)>[];
  final invalid = <CsvIssue>[];
  for (var i = 0; i < table.rows.length; i++) {
    final row = table.rows[i];
    final number = i + 2;
    String cell(int? column) =>
        column == null || column < 0 || column >= row.length
        ? ''
        : row[column].trim();
    final dateCell = cell(map.date);
    final timeCell = cell(map.time);
    final date = _parseDate(
      timeCell.isEmpty ? dateCell : '$dateCell $timeCell',
    );
    if (date == null) {
      invalid.add(CsvIssue(number, 'date'));
      continue;
    }
    final amountCell = cell(map.amount);
    final parsedAmount = _parseAmount(amountCell);
    if (parsedAmount == null || parsedAmount.$1 < 1) {
      invalid.add(CsvIssue(number, 'amount'));
      continue;
    }
    final kind = _kind(cell(map.type), parsedAmount.$2);
    if (kind == null) {
      invalid.add(CsvIssue(number, 'type'));
      continue;
    }
    final name = cell(map.account);
    final accountRow = name.isEmpty
        ? (preferred == null
              ? null
              : accounts.where((a) => a['id'] == preferred).firstOrNull)
        : accountByName[name.toLowerCase()];
    if (accountRow == null) {
      invalid.add(CsvIssue(number, 'account'));
      continue;
    }
    if (accountRow['archived'] == 1) {
      invalid.add(CsvIssue(number, 'archived'));
      continue;
    }
    parsed.add((
      number,
      date,
      kind,
      parsedAmount.$1,
      accountRow,
      cell(map.note),
    ));
  }

  // Match each existing transaction at most once. Identical rows in a file
  // can be separate real transactions and must not collapse into one.
  final existing = <_DuplicateKey, int>{};
  if (parsed.isNotEmpty) {
    var earliest = parsed.first.$2;
    var last = earliest;
    for (final entry in parsed) {
      final date = entry.$2;
      if (date.isBefore(earliest)) earliest = date;
      if (date.isAfter(last)) last = date;
    }
    final first = DateTime(earliest.year, earliest.month, earliest.day);
    final rows = await db.query(
      "SELECT stamp,kind,amount,source,destination,category,note FROM events WHERE stamp>=? AND stamp<?",
      [
        first.millisecondsSinceEpoch,
        DateTime(last.year, last.month, last.day + 1).millisecondsSinceEpoch,
      ],
    );
    for (final row in rows) {
      final key = _duplicateKey(
        DateTime.fromMillisecondsSinceEpoch(row['stamp'] as int),
        row['kind'] as String,
        row['amount'] as int,
        row['source'] as int,
        row['destination'] as int?,
        row['category'] as int?,
        row['note'] as String,
      );
      existing.update(key, (count) => count + 1, ifAbsent: () => 1);
    }
  }

  final valid = <CsvRecord>[];
  var duplicates = 0;
  for (final entry in parsed) {
    final (number, date, kind, amount, accountRow, note) = entry;
    final row = table.rows[number - 2];
    String cell(int? column) =>
        column == null || column < 0 || column >= row.length
        ? ''
        : row[column].trim();
    int? category;
    if (kind != 'transfer') {
      final found = categoryByName['${cell(map.category).toLowerCase()}|$kind'];
      if (found == null) {
        invalid.add(CsvIssue(number, 'category'));
        continue;
      }
      if (found['archived'] == 1) {
        invalid.add(CsvIssue(number, 'category'));
        continue;
      }
      category = found['id'] as int;
    }
    int? destination;
    if (kind == 'transfer') {
      final name = cell(map.destination);
      final target = name.isEmpty ? null : accountByName[name.toLowerCase()];
      if (target == null || target['archived'] == 1) {
        invalid.add(CsvIssue(number, 'destination'));
        continue;
      }
      if (ownerOf(target) == ownerOf(accountRow)) {
        invalid.add(CsvIssue(number, 'sameLedger'));
        continue;
      }
      destination = target['id'] as int;
    }
    final source = accountRow['id'] as int;
    // Credit cards can only be charged (expenses) or repaid (transfers).
    if ((kind == 'income' || kind == 'transfer') &&
        cardDebt.containsKey(source)) {
      invalid.add(CsvIssue(number, 'account'));
      continue;
    }
    if (kind == 'transfer' &&
        destination != null &&
        cardDebt.containsKey(destination)) {
      if (amount > cardDebt[destination]!) {
        invalid.add(CsvIssue(number, 'amount'));
        continue;
      }
      cardDebt[destination] = cardDebt[destination]! - amount;
    } else if (kind == 'expense' && cardDebt.containsKey(source)) {
      cardDebt[source] = cardDebt[source]! + amount;
    }
    final tags = <int>{};
    for (final raw in cell(map.labels).split(RegExp(r'[|;]'))) {
      final id = labelByName[raw.trim().toLowerCase()];
      if (id != null && tags.length < 5) tags.add(id);
    }
    final key = _duplicateKey(
      date,
      kind,
      amount,
      accountRow['id'] as int,
      destination,
      category,
      note,
    );
    final matches = existing[key] ?? 0;
    if (matches > 0) {
      existing[key] = matches - 1;
      duplicates++;
      continue;
    }
    valid.add(
      CsvRecord(
        row: number,
        kind: kind,
        amount: amount,
        account: accountRow['id'] as int,
        destination: destination,
        category: category,
        note: note,
        date: date,
        labels: tags,
      ),
    );
  }
  return CsvPlan(
    valid: valid,
    invalid: invalid,
    duplicates: duplicates,
    total: table.rows.length,
  );
}

/// Inserts every valid record atomically. Returns the number of records added.
Future<int> applyCsv(Ledger db, List<CsvRecord> records) async {
  await db.transaction(() async {
    for (final record in records) {
      await db.post(
        record.kind,
        record.amount,
        record.account,
        destination: record.destination,
        category: record.category,
        note: record.note,
        date: record.date,
        labels: record.labels,
      );
    }
  });
  return records.length;
}

typedef _DuplicateKey = (
  int,
  int,
  int,
  int,
  int,
  String,
  int,
  int,
  int?,
  int?,
  String,
);

_DuplicateKey _duplicateKey(
  DateTime date,
  String kind,
  int amount,
  int source,
  int? destination,
  int? category,
  String note,
) => (
  date.year,
  date.month,
  date.day,
  date.hour,
  date.minute,
  kind,
  amount,
  source,
  destination,
  category,
  note.trim().toLowerCase(),
);

(int, bool)? _parseAmount(String input) {
  var text = input
      .replaceAll(',', '')
      .replaceAll('₹', '')
      .replaceAll(' ', '')
      .replaceAll("'", '');
  if (text.isEmpty) return null;
  var negative = false;
  if (text.startsWith('-')) {
    negative = true;
    text = text.substring(1);
  } else if (text.startsWith('+')) {
    text = text.substring(1);
  }
  final match = RegExp(r'^(\d+)(?:\.(\d{1,2}))?$').firstMatch(text);
  if (match == null) return null;
  final paise =
      BigInt.parse(match[1]!) * BigInt.from(100) +
      BigInt.parse((match[2] ?? '').padRight(2, '0'));
  if (!paise.isValidInt) return null;
  return (paise.toInt(), negative);
}

DateTime? _parseDate(String input) {
  final text = input.trim();
  if (text.isEmpty) return null;
  final ymd = RegExp(
    r'^(\d{4})[-/.](\d{1,2})[-/.](\d{1,2})(?:[ T](\d{1,2}):(\d{2})(?::(\d{2}))?)?$',
  ).firstMatch(text);
  if (ymd != null) return _build(ymd, 1, 2, 3);
  final dmy = RegExp(
    r'^(\d{1,2})[-/.](\d{1,2})[-/.](\d{4})(?:[ T](\d{1,2}):(\d{2})(?::(\d{2}))?)?$',
  ).firstMatch(text);
  if (dmy != null) return _build(dmy, 3, 2, 1);
  return null;
}

DateTime? _build(RegExpMatch match, int y, int m, int d) {
  final year = int.parse(match[y]!);
  final month = int.parse(match[m]!);
  final day = int.parse(match[d]!);
  final hour = int.tryParse(match[4] ?? '') ?? 0;
  final minute = int.tryParse(match[5] ?? '') ?? 0;
  final second = int.tryParse(match[6] ?? '') ?? 0;
  if (month < 1 || month > 12 || day < 1 || day > 31) return null;
  if (hour > 23 || minute > 59 || second > 59) return null;
  final date = DateTime(year, month, day, hour, minute, second);
  if (date.year != year ||
      date.month != month ||
      date.day != day ||
      date.hour != hour ||
      date.minute != minute) {
    return null;
  }
  return date;
}

String? _kind(String input, bool negative) {
  final value = input.trim().toLowerCase();
  if (value.isEmpty) return 'expense';
  if (value == 'income' || value == 'credit' || value == 'cr') {
    return negative ? null : 'income';
  }
  if (value == 'expense' || value == 'debit' || value == 'dr') {
    return 'expense';
  }
  if (value == 'transfer') return 'transfer';
  return null;
}
