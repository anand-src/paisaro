import 'database.dart';
import 'emi.dart';

/// A single, explainable integrity finding. Codes are stable and localized by
/// the presentation layer; [detail] adds record identifiers for review.
class HealthIssue {
  final String code;
  final String detail;
  final int? event;
  final int? account;
  const HealthIssue(this.code, this.detail, {this.event, this.account});
}

/// Read-only diagnostics. Nothing is ever modified or deleted here.
Future<List<HealthIssue>> checkHealth(Ledger db) async {
  final issues = <HealthIssue>[];

  void add(
    String code,
    List<Map<String, dynamic>> rows,
    String Function(Map<String, dynamic>) detail, {
    bool event = false,
    bool account = false,
  }) {
    for (final row in rows) {
      issues.add(
        HealthIssue(
          code,
          detail(row),
          event: event ? row['id'] as int? : null,
          account: account ? row['id'] as int? : null,
        ),
      );
    }
  }

  add(
    'invalidAmount',
    await db.rows('SELECT id,amount FROM events WHERE amount<=0'),
    (r) => 'event ${r['id']} · ${r['amount']}',
    event: true,
  );

  add(
    'unknownKind',
    await db.rows(
      "SELECT id,kind FROM events WHERE kind NOT IN ('opening','adjustment_up','adjustment_down','income','expense','transfer','loan','emi','lend','borrow','received','repaid')",
    ),
    (r) => 'event ${r['id']} · ${r['kind']}',
    event: true,
  );

  add(
    'missingEntries',
    await db.rows(
      'SELECT e.id,e.kind FROM events e LEFT JOIN entries l ON l.event=e.id WHERE l.event IS NULL',
    ),
    (r) => 'event ${r['id']} · ${r['kind']}',
    event: true,
  );

  add(
    'brokenTransfer',
    await db.rows(
      "SELECT e.id,e.amount FROM events e JOIN accounts a ON a.id=e.source LEFT JOIN accounts d ON d.id=e.destination WHERE e.kind='transfer' AND (e.destination IS NULL OR COALESCE(a.bank_id,a.id)=COALESCE(d.bank_id,d.id))",
    ),
    (r) => 'event ${r['id']} · ${r['amount']}',
    event: true,
  );

  add(
    'categoryKind',
    await db.rows(
      "SELECT e.id FROM events e JOIN categories c ON c.id=e.category WHERE e.kind IN ('income','expense') AND c.kind!=e.kind",
    ),
    (r) => 'event ${r['id']}',
    event: true,
  );

  add(
    'duplicate',
    await db.rows(
      """SELECT e.id,e.stamp,e.kind,e.amount,e.note FROM events e WHERE e.kind!='opening' AND EXISTS (SELECT 1 FROM events x WHERE x.id<e.id AND x.kind=e.kind AND x.amount=e.amount AND x.source=e.source AND COALESCE(x.destination,0)=COALESCE(e.destination,0) AND lower(x.note)=lower(e.note) AND date(x.stamp/1000,'unixepoch','localtime')=date(e.stamp/1000,'unixepoch','localtime')) ORDER BY e.id""",
    ),
    (r) => 'event ${r['id']} · ${r['kind']} · ${r['amount']}',
    event: true,
  );

  add(
    'iouBalance',
    await db.rows(
      'SELECT id,principal,remaining FROM iou_balances WHERE remaining<0 OR remaining>principal',
    ),
    (r) => 'iou ${r['id']} · ${r['remaining']} of ${r['principal']}',
    event: true,
  );

  add(
    'loanSchedule',
    await db.rows(
      'SELECT l.id,l.principal,COALESCE(SUM(i.principal),0) paid FROM loans l LEFT JOIN installments i ON i.loan=l.id GROUP BY l.id HAVING COALESCE(SUM(i.principal),0)!=l.principal',
    ),
    (r) => 'loan ${r['id']} · ${r['paid']} of ${r['principal']}',
  );

  for (final loan in await db.rows(
    "SELECT l.id,l.principal,l.rate,l.months,COUNT(i.number) n,COUNT(i.paid) paid_count,SUM(CASE WHEN i.paid IS NULL THEN i.principal ELSE 0 END) remaining,(SELECT value FROM settings WHERE key='loan_emi_revised/'||l.id) revised,(SELECT value FROM settings WHERE key='loan_custom_emi/'||l.id) custom_emi FROM loans l LEFT JOIN installments i ON i.loan=l.id GROUP BY l.id",
  )) {
    try {
      final custom = loan['custom_emi'] == null
          ? null
          : int.parse(loan['custom_emi'] as String);
      final paid = loan['paid_count'] as int;
      final revised = loan['revised'] == '1';
      final remaining = loan['remaining'] as int;
      final expected = revised && remaining == 0
          ? paid
          : (revised ? paid : 0) +
                schedule(
                  revised ? remaining : loan['principal'] as int,
                  loan['rate'] as int,
                  revised
                      ? ((loan['n'] as int) - paid).clamp(1, 600)
                      : loan['months'] as int,
                  customEmi: custom,
                ).length;
      if (loan['n'] != expected) {
        issues.add(
          HealthIssue(
            'installmentCount',
            'loan ${loan['id']} · ${loan['n']} of $expected',
          ),
        );
      }
    } catch (_) {
      issues.add(
        HealthIssue(
          'installmentCount',
          'loan ${loan['id']} · invalid repayment terms',
        ),
      );
    }
  }

  add(
    'badBankLink',
    await db.rows(
      "SELECT a.id,a.name FROM accounts a JOIN accounts b ON b.id=a.bank_id WHERE b.kind!='Bank' OR b.archived=1",
    ),
    (r) => 'account ${r['id']} · ${r['name']}',
    account: true,
  );

  add(
    'orphanEntry',
    await db.rows(
      'SELECT l.event FROM entries l LEFT JOIN events e ON e.id=l.event LEFT JOIN accounts a ON a.id=l.account WHERE e.id IS NULL OR a.id IS NULL',
    ),
    (r) => 'event ${r['event']}',
    event: true,
  );

  add(
    'foreignKey',
    await db.rows('PRAGMA foreign_key_check'),
    (r) => '${r['table']} row ${r['rowid']} → ${r['parent']}',
  );

  return issues;
}
