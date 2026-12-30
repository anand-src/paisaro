import 'database.dart';
import 'money.dart';

enum HistoryOrder { newest, oldest, highest, lowest, name }

class HistoryScope {
  const HistoryScope({
    this.query = '',
    this.kind,
    this.account,
    this.category,
    this.label,
    this.start,
    this.end,
    this.minimum,
    this.maximum,
  });
  final String query;
  final String? kind;
  final int? account, category, label, minimum, maximum;
  final DateTime? start, end;
}

class HistoryResult {
  const HistoryResult(this.rows, this.count, this.income, this.expense);
  final List<Map<String, dynamic>> rows;
  final int count, income, expense;
  int get net => income - expense;
}

class BalancePoint {
  const BalancePoint(this.date, this.paise);
  final DateTime date;
  final int paise;
}

extension FinanceInsights on Ledger {
  /// Current-month in/out for one account. Bank accounts use ledger entries so
  /// linked UPI/debit instruments are included without double counting; an
  /// instrument uses its own events because the ledger entry belongs to its
  /// parent bank.
  Future<(int, int)> accountCashFlow(
    Map<String, dynamic> account,
    DateTime now,
  ) async {
    final start = DateTime(now.year, now.month).millisecondsSinceEpoch;
    final end = DateTime(now.year, now.month + 1).millisecondsSinceEpoch;
    if (account['bank_id'] == null) {
      final rows = await query(
        "SELECT COALESCE(SUM(CASE WHEN v.kind='income' AND e.delta>0 THEN e.delta ELSE 0 END),0) inflow,COALESCE(SUM(CASE WHEN v.kind='expense' AND e.delta<0 THEN -e.delta ELSE 0 END),0) outflow FROM entries e JOIN events v ON v.id=e.event WHERE e.account=? AND v.kind IN ('income','expense') AND v.stamp>=? AND v.stamp<?",
        [account['id'], start, end],
      );
      return (rows.first['inflow'] as int, rows.first['outflow'] as int);
    }
    final rows = await query(
      "SELECT COALESCE(SUM(CASE WHEN v.kind='income' AND l.delta>0 THEN l.delta ELSE 0 END),0) inflow,COALESCE(SUM(CASE WHEN v.kind='expense' AND l.delta<0 THEN -l.delta ELSE 0 END),0) outflow FROM entries l JOIN events v ON v.id=l.event WHERE l.account=? AND (v.source=? OR v.destination=?) AND v.kind IN ('income','expense') AND v.stamp>=? AND v.stamp<?",
      [account['bank_id'], account['id'], account['id'], start, end],
    );
    return (rows.first['inflow'] as int, rows.first['outflow'] as int);
  }

  Future<(int, int)> monthlyCashFlow(DateTime now) async {
    final rows = await query(
      "SELECT COALESCE(SUM(CASE WHEN kind='income' THEN amount ELSE 0 END),0) income,COALESCE(SUM(CASE WHEN kind='expense' THEN amount ELSE 0 END),0) expense FROM events WHERE stamp>=? AND stamp<?",
      [
        DateTime(now.year, now.month).millisecondsSinceEpoch,
        DateTime(now.year, now.month + 1).millisecondsSinceEpoch,
      ],
    );
    return (rows.single['income'] as int, rows.single['expense'] as int);
  }

  /// Presentation-only queries. No record mutation and no floating point money.
  Future<HistoryResult> searchHistory(
    HistoryScope scope, {
    HistoryOrder order = HistoryOrder.newest,
    int limit = 30,
  }) async {
    final conditions = <String>["e.kind!='opening'"];
    final args = <Object?>[];
    void add(String sql, Object value) {
      conditions.add(sql);
      args.add(value);
    }

    if (scope.kind != null) add('e.kind=?', scope.kind!);
    if (scope.account != null) {
      conditions.add(
        '(e.source=? OR e.destination=? OR EXISTS(SELECT 1 FROM entries l WHERE l.event=e.id AND l.account=?))',
      );
      args.addAll([scope.account, scope.account, scope.account]);
    }
    if (scope.category != null) add('e.category=?', scope.category!);
    if (scope.label != null) {
      add(
        'EXISTS(SELECT 1 FROM event_labels t WHERE t.event=e.id AND t.label=?)',
        scope.label!,
      );
    }
    if (scope.start != null) {
      add('e.stamp>=?', scope.start!.millisecondsSinceEpoch);
    }
    if (scope.end != null) add('e.stamp<?', scope.end!.millisecondsSinceEpoch);
    if (scope.minimum != null) add('e.amount>=?', scope.minimum!);
    if (scope.maximum != null) add('e.amount<=?', scope.maximum!);
    if (scope.query.trim().isNotEmpty) {
      final text = scope.query.trim();
      int? amount;
      try {
        amount = parsePaise(text.replaceAll(',', '').replaceAll('₹', ''));
      } on FormatException {
        amount = null;
      }
      conditions.add(
        "(${['e.note', 'a.name', 'd.name', 'c.name'].map((f) => 'instr(lower($f),lower(?))>0').join(' OR ')} OR EXISTS(SELECT 1 FROM event_labels x JOIN labels t ON t.id=x.label WHERE x.event=e.id AND instr(lower(t.name),lower(?))>0) OR e.amount=?)",
      );
      args.addAll([...List.filled(5, text), amount ?? -1]);
    }
    final joins =
        'FROM events e JOIN accounts a ON a.id=e.source LEFT JOIN accounts d ON d.id=e.destination LEFT JOIN categories c ON c.id=e.category WHERE ${conditions.join(' AND ')}';
    final ordering = switch (order) {
      HistoryOrder.newest => 'e.stamp DESC,e.id DESC',
      HistoryOrder.oldest => 'e.stamp,e.id',
      HistoryOrder.highest => 'e.amount DESC,e.id DESC',
      HistoryOrder.lowest => 'e.amount,e.id DESC',
      HistoryOrder.name =>
        "lower(COALESCE(NULLIF(trim(e.note),''),c.name,e.kind)),e.id DESC",
    };
    return transaction(() async {
      final summary = (await query(
        "SELECT COUNT(*) n,COALESCE(SUM(CASE WHEN e.kind='income' THEN e.amount ELSE 0 END),0) income,COALESCE(SUM(CASE WHEN e.kind='expense' THEN e.amount ELSE 0 END),0) expense $joins",
        args,
      )).first;
      final rows = limit == 0
          ? <Map<String, dynamic>>[]
          : await query(
              "SELECT e.*,a.name account,a.icon account_icon,d.name target,c.name title,c.icon category_icon,c.color category_color,c.symbol category_symbol,c.tint category_tint,c.artwork category_artwork,(SELECT group_concat(t.name,' · ') FROM event_labels x JOIN labels t ON t.id=x.label WHERE x.event=e.id) label_names,(SELECT group_concat(t.name,'|') FROM event_labels x JOIN labels t ON t.id=x.label WHERE x.event=e.id) export_labels $joins ORDER BY $ordering LIMIT ?",
              [...args, limit],
            );
      return HistoryResult(
        rows,
        summary['n'] as int,
        summary['income'] as int,
        summary['expense'] as int,
      );
    });
  }

  /// Linked instruments share the parent's ledger balance; they are not assets
  /// in their own right. Opening entries and transfers belong in balance history.
  Future<List<BalancePoint>> accountBalanceHistory(
    Map<String, dynamic> account,
    DateTime month,
  ) => _balanceHistory(month, 'l.account=?', [
    account['bank_id'] ?? account['id'],
  ]);

  /// Same eligible asset scope as Home's total; linked instruments never double
  /// count their owner. Opening balances and transfers remain ledger entries.
  Future<List<BalancePoint>> allAccountsBalanceHistory(
    DateTime month,
  ) => _balanceHistory(
    month,
    'l.account IN (SELECT a.id FROM accounts a WHERE ${Ledger.eligibleAsset})',
    [],
  );

  Future<List<BalancePoint>> _balanceHistory(
    DateTime month,
    String where,
    List<Object?> args,
  ) async {
    final start = DateTime(month.year, month.month);
    final end = DateTime(month.year, month.month + 1);
    final now = DateTime.now();
    final last = end.isAfter(now)
        ? DateTime(now.year, now.month, now.day)
        : end.subtract(const Duration(days: 1));
    final before = await query(
      'SELECT COALESCE(SUM(l.delta),0) n FROM entries l JOIN events e ON e.id=l.event WHERE $where AND e.stamp<?',
      [...args, start.millisecondsSinceEpoch],
    );
    final days = await query(
      "SELECT strftime('%Y-%m-%d',e.stamp/1000,'unixepoch','localtime') day,SUM(l.delta) delta FROM entries l JOIN events e ON e.id=l.event WHERE $where AND e.stamp>=? AND e.stamp<? GROUP BY day ORDER BY day",
      [...args, start.millisecondsSinceEpoch, end.millisecondsSinceEpoch],
    );
    final deltas = {
      for (final row in days) row['day'] as String: row['delta'] as int,
    };
    var balance = before.first['n'] as int;
    final points = <BalancePoint>[BalancePoint(start, balance)];
    for (
      var day = start;
      !day.isAfter(last);
      day = DateTime(day.year, day.month, day.day + 1)
    ) {
      final key =
          '${day.year}-${day.month.toString().padLeft(2, '0')}-${day.day.toString().padLeft(2, '0')}';
      balance += deltas[key] ?? 0;
      points.add(BalancePoint(day, balance));
    }
    return points;
  }
}
