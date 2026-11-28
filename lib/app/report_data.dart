import '../core/database.dart';

/// Read-only snapshot using the same account scope as Ledger.report.
class ReportSnapshot {
  ReportSnapshot({
    required this.rows,
    required this.days,
    required this.categories,
    required this.accounts,
    required this.count,
    required this.expenseCount,
    required this.largest,
  });
  final List<Map<String, dynamic>> rows, days, categories, accounts;
  final int count, expenseCount;
  final Map<String, dynamic>? largest;

  late final int income = days.fold(
    0,
    (sum, row) => sum + (row['income'] as int),
  );
  late final int expense = days.fold(
    0,
    (sum, row) => sum + (row['expense'] as int),
  );
}

Future<ReportSnapshot> loadReportSnapshot(
  Ledger db,
  String group,
  DateTime start,
  DateTime end, {
  int? account,
}) {
  return db.transaction(() async {
    final args = <Object?>[
      start.millisecondsSinceEpoch,
      end.millisecondsSinceEpoch,
      if (account != null) ...[account, account],
    ];
    final where =
        "e.kind IN ('income','expense') AND e.stamp>=? AND e.stamp<? ${account == null ? '' : 'AND (e.source=? OR a.bank_id=?)'}";
    final totals = (await db.query(
      "SELECT COUNT(*) n, SUM(CASE WHEN e.kind='expense' THEN 1 ELSE 0 END) expense_count FROM events e JOIN accounts a ON a.id=e.source WHERE $where",
      args,
    )).single;
    final largest = await db.query(
      "SELECT e.amount,e.stamp,COALESCE(c.name,'') category FROM events e JOIN accounts a ON a.id=e.source LEFT JOIN categories c ON c.id=e.category WHERE $where AND e.kind='expense' ORDER BY e.amount DESC,e.stamp DESC,e.id DESC LIMIT 1",
      args,
    );
    final rows = await db.report(group, start, end, account: account);
    return ReportSnapshot(
      rows: rows,
      days: group == 'day'
          ? rows
          : await db.report('day', start, end, account: account),
      categories: group == 'category'
          ? rows
          : await db.report('category', start, end, account: account),
      accounts: group == 'account'
          ? rows
          : await db.report('account', start, end, account: account),
      count: totals['n'] as int,
      expenseCount: totals['expense_count'] as int? ?? 0,
      largest: largest.firstOrNull,
    );
  });
}

/// Inclusive elapsed calendar days, excluding future days in the selected range.
int reportElapsedDays(DateTime start, DateTime end, DateTime now) {
  DateTime day(DateTime d) => DateTime.utc(d.year, d.month, d.day);
  final first = day(start), last = day(end), today = day(now);
  final effectiveEnd = last.isBefore(today) ? last : today;
  return effectiveEnd.isBefore(first)
      ? 0
      : effectiveEnd.difference(first).inDays + 1;
}

/// Rounds non-negative paise without converting monetary values to doubles.
int reportRoundedAverage(int amount, int count) {
  assert(amount >= 0 && count > 0);
  final quotient = amount ~/ count;
  final remainder = amount % count;
  return quotient + (remainder >= (count + 1) ~/ 2 ? 1 : 0);
}
