import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

import 'money.dart';
import 'emi.dart';
part 'database.g.dart';

@DriftDatabase(tables: [])
class Ledger extends _$Ledger {
  Ledger([QueryExecutor? executor])
    : super(executor ?? driftDatabase(name: 'paisaro'));
  static const currentSchema = 12;
  @override
  int get schemaVersion => currentSchema;
  @override
  MigrationStrategy get migration => MigrationStrategy(
    beforeOpen: (_) async {
      await customStatement('PRAGMA foreign_keys=ON');
      // WAL keeps reads available during writes and makes small commits much
      // cheaper (host benchmark in PERFORMANCE_RESULTS.md). The erase path
      // checkpoints the WAL so cleared rows cannot survive there.
      await customStatement('PRAGMA journal_mode=WAL');
    },
    onUpgrade: (_, from, to) => transaction(() async {
      if (from < 1 || to != currentSchema) {
        throw StateError('Unsupported schema migration');
      }
      if (from > currentSchema) {
        throw SchemaTooNewException(from, currentSchema);
      }
      if (from < 2) await upgradeAccounts();
      if (from < 3) await addBankLinks();
      if (from < 4) await addAppearance();
      if (from < 5) await addGrouping();
      if (from < 6) await addCards();
      if (from < 7) await addBudgets();
      if (from < 8) await addLending();
      if (from < 9) await addLoans();
      if (from < 10) await addAlerts();
      if (from < 11) await addAccountIdentity();
      if (from < 12) await upgradeTesterSchema();
    }),
    onCreate: (_) async {
      for (final sql in [
        'CREATE TABLE accounts(id INTEGER PRIMARY KEY, name TEXT NOT NULL UNIQUE, kind TEXT NOT NULL)',
        'CREATE TABLE categories(id INTEGER PRIMARY KEY, name TEXT NOT NULL, kind TEXT NOT NULL)',
        'CREATE TABLE events(id INTEGER PRIMARY KEY, kind TEXT NOT NULL, amount INTEGER NOT NULL CHECK(amount>0), source INTEGER NOT NULL REFERENCES accounts, destination INTEGER REFERENCES accounts, category INTEGER REFERENCES categories, note TEXT NOT NULL, stamp INTEGER NOT NULL)',
        'CREATE TABLE entries(event INTEGER NOT NULL REFERENCES events ON DELETE CASCADE, account INTEGER NOT NULL REFERENCES accounts, delta INTEGER NOT NULL, PRIMARY KEY(event,account))',
        'CREATE TABLE settings(key TEXT PRIMARY KEY,value TEXT NOT NULL)',
        'CREATE INDEX event_date ON events(stamp)',
        'CREATE INDEX entry_account ON entries(account)',
        'CREATE INDEX event_category ON events(category)',
        'CREATE INDEX event_kind ON events(kind)',
      ]) {
        await customStatement(sql);
      }
      await seedCategories();
      await upgradeAccounts();
      await addBankLinks();
      await addAppearance();
      await addGrouping();
      await addCards();
      await addBudgets();
      await addLending();
      await addLoans();
      await addAlerts();
      await addAccountIdentity();
      await upgradeTesterSchema();
    },
  );
  Future<void> upgradeTesterSchema() async {
    await customStatement('ALTER TABLE budgets RENAME TO budgets_v11');
    await customStatement(
      'CREATE TABLE budgets(id INTEGER PRIMARY KEY, category INTEGER NOT NULL REFERENCES categories(id), month INTEGER NOT NULL, amount INTEGER NOT NULL CHECK(amount>0), recurring INTEGER NOT NULL CHECK(recurring IN(0,1)), UNIQUE(category,month))',
    );
    await customStatement(
      'INSERT INTO budgets(id,category,month,amount,recurring) SELECT rowid,category,month,amount,recurring FROM budgets_v11',
    );
    await customStatement('DROP TABLE budgets_v11');
    await customStatement(
      'ALTER TABLE categories ADD COLUMN is_default INTEGER NOT NULL DEFAULT 0',
    );
    await markLegacyDefaults();
    for (final table in ['categories', 'labels']) {
      await customStatement('ALTER TABLE $table ADD COLUMN symbol INTEGER');
      await customStatement('ALTER TABLE $table ADD COLUMN tint INTEGER');
      await customStatement('ALTER TABLE $table ADD COLUMN artwork TEXT');
    }
    await customStatement(
      'CREATE INDEX event_cash_flow_period ON events(kind,stamp,category,amount)',
    );
  }

  // These IDs were allocated by seedCategories before the first custom row.
  Future<void> markLegacyDefaults() => customStatement(
    "UPDATE categories SET is_default=1 WHERE (id BETWEEN 1 AND 13 AND kind='expense') OR (id BETWEEN 14 AND 20 AND kind='income')",
  );

  static int endOfDay(DateTime day) =>
      DateTime(day.year, day.month, day.day + 1).millisecondsSinceEpoch;
  static const eligibleAsset =
      "a.archived=0 AND a.included=1 AND a.bank_id IS NULL AND a.kind!='Credit'";

  Future<List<Map<String, dynamic>>> accountBalances(DateTime day) => query(
    'SELECT a.*,COALESCE(b.balance,0) balance FROM accounts a LEFT JOIN (SELECT l.account,SUM(l.delta) balance FROM entries l JOIN events e ON e.id=l.event WHERE e.stamp<? GROUP BY l.account) b ON b.account=COALESCE(a.bank_id,a.id) ORDER BY a.archived,a.preferred DESC,a.id',
    [endOfDay(day)],
  );

  Future<void> addAccountIdentity() async {
    await customStatement(
      "ALTER TABLE accounts ADD COLUMN holder TEXT NOT NULL DEFAULT ''",
    );
    await customStatement(
      "ALTER TABLE accounts ADD COLUMN last_four TEXT NOT NULL DEFAULT '' CHECK(last_four='' OR last_four GLOB '[0-9][0-9][0-9][0-9]')",
    );
    await customStatement(
      "ALTER TABLE accounts ADD COLUMN currency TEXT NOT NULL DEFAULT 'INR' CHECK(currency='INR')",
    );
    await customStatement(
      'ALTER TABLE accounts ADD COLUMN accent INTEGER NOT NULL DEFAULT 0 CHECK(accent BETWEEN 0 AND 4)',
    );
  }

  static void validateAccountIdentity(
    String holder,
    String lastFour,
    String currency,
  ) {
    if (holder.trim().length > 80 ||
        currency != 'INR' ||
        lastFour.isNotEmpty && !RegExp(r'^\d{4}$').hasMatch(lastFour)) {
      throw const FormatException('Use INR and only the last four digits.');
    }
  }

  /// Eligible assets only. Linked instruments share their owner's entries;
  /// credit limits/liabilities are never treated as spendable cash.
  Future<int> eligibleBalance([DateTime? day]) async =>
      (await query(
            'SELECT COALESCE(SUM(l.delta),0) total FROM entries l JOIN accounts a ON a.id=l.account JOIN events e ON e.id=l.event WHERE $eligibleAsset AND e.stamp<?',
            [endOfDay(day ?? DateTime.now())],
          )).single['total']
          as int;
  Future<void> addAlerts() => customStatement(
    'CREATE TABLE alerts(id INTEGER PRIMARY KEY AUTOINCREMENT,event_key TEXT NOT NULL UNIQUE,kind TEXT NOT NULL,due INTEGER NOT NULL,seen INTEGER NOT NULL DEFAULT 0,active INTEGER NOT NULL DEFAULT 1,armed INTEGER NOT NULL DEFAULT 0)',
  );

  /// Seeds the predefined categories when the ledger has none. Used by schema
  /// creation and after "Erase all data" so a fresh start stays usable.
  Future<void> seedCategories() async {
    final count = (await customSelect(
      'SELECT COUNT(*) n FROM categories',
    ).getSingle()).read<int>('n');
    if (count > 0) return;
    for (final group in {
      'expense': [
        'Food & Dining',
        'Transport',
        'Shopping',
        'Groceries',
        'Rent',
        'Bills & Utilities',
        'Education',
        'Health',
        'Entertainment',
        'Travel',
        'Subscriptions',
        'Loan Interest',
        'Other Expenses',
      ],
      'income': [
        'Salary',
        'Freelancing',
        'Business',
        'Allowance',
        'Gifts',
        'Interest',
        'Other Income',
      ],
    }.entries) {
      for (final name in group.value) {
        await customStatement(
          'INSERT INTO categories(name,kind) VALUES (?,?)',
          [name, group.key],
        );
      }
    }
  }

  Future<void> reconcileAlerts(DateTime now) => transaction(() async {
    final prefs = {
      for (final r in await rows('SELECT * FROM settings'))
        r['key']: r['value'],
    };
    await customStatement('UPDATE alerts SET active=0 WHERE active=1');
    Future<void> alert(String kind, String key, DateTime at) async {
      await customStatement(
        'INSERT INTO alerts(event_key,kind,due) VALUES(?,?,?) ON CONFLICT(event_key) DO UPDATE SET active=1,armed=CASE WHEN excluded.due!=due THEN 0 ELSE armed END,due=excluded.due',
        [key, kind, at.millisecondsSinceEpoch],
      );
    }

    DateTime nine(int stamp) {
      final d = DateTime.fromMillisecondsSinceEpoch(stamp);
      return DateTime(d.year, d.month, d.day, 9);
    }

    if (prefs['notify_emi'] == 'true') {
      for (final r in await rows(
        'SELECT loan,number,due FROM installments WHERE paid IS NULL ORDER BY due LIMIT 100',
      )) {
        await alert('emi', 'emi/${r['loan']}/${r['number']}', nine(r['due']));
      }
    }
    if (prefs['notify_iou'] == 'true') {
      for (final r in await rows(
        'SELECT id,due FROM iou_balances WHERE remaining>0 AND due IS NOT NULL',
      )) {
        await alert('iou', 'iou/${r['id']}', nine(r['due']));
      }
    }
    if (prefs['notify_card'] == 'true') {
      for (final r in await rows(
        'SELECT c.* FROM cards c JOIN entries e ON e.account=c.account GROUP BY c.account HAVING SUM(e.delta)<0',
      )) {
        final day = (r['due'] as int).clamp(
          1,
          DateTime(now.year, now.month + 1, 0).day,
        );
        final date = DateTime(now.year, now.month, day, 9);
        await alert(
          'card',
          'card/${r['account']}/${now.year}/${now.month}',
          date,
        );
      }
    }
    if (prefs['notify_budget'] == 'true') {
      for (final r in await budgets(now)) {
        final percent =
            (BigInt.from(r['spent']) * BigInt.from(100)) ~/
            BigInt.from(r['amount']);
        if (percent >= BigInt.from(80)) {
          final threshold = percent >= BigInt.from(100) ? 100 : 80;
          await alert(
            'budget$threshold',
            'budget/${now.year}/${now.month}/${r['category']}/$threshold',
            DateTime(now.year, now.month, 1),
          );
        }
      }
    }
    if (prefs['notify_backup'] == 'true') {
      final anchor = DateTime.fromMillisecondsSinceEpoch(
        int.tryParse(prefs['backup_anchor'] ?? '') ??
            now.millisecondsSinceEpoch,
      );
      final weekly = prefs['backup_frequency'] != 'monthly';
      final at = weekly
          ? anchor.add(const Duration(days: 7))
          : DateTime(
              anchor.year,
              anchor.month + 1,
              anchor.day.clamp(
                1,
                DateTime(anchor.year, anchor.month + 2, 0).day,
              ),
              9,
            );
      await alert('backup', 'backup/${at.millisecondsSinceEpoch}', at);
    }
  });
  Future<void> addLoans() async {
    await customStatement(
      'CREATE TABLE loans(id INTEGER PRIMARY KEY,name TEXT NOT NULL,lender TEXT NOT NULL,account INTEGER NOT NULL REFERENCES accounts,principal INTEGER NOT NULL CHECK(principal>0),rate INTEGER NOT NULL,months INTEGER NOT NULL,start INTEGER NOT NULL,due_day INTEGER NOT NULL,notes TEXT NOT NULL,disbursement INTEGER UNIQUE REFERENCES events)',
    );
    await customStatement(
      'CREATE TABLE installments(loan INTEGER NOT NULL REFERENCES loans,number INTEGER NOT NULL,due INTEGER NOT NULL,principal INTEGER NOT NULL CHECK(principal>=0),interest INTEGER NOT NULL CHECK(interest>=0),paid INTEGER,principal_event INTEGER UNIQUE REFERENCES events,interest_event INTEGER UNIQUE REFERENCES events,PRIMARY KEY(loan,number))',
    );
    await customStatement(
      'CREATE INDEX installment_due ON installments(paid,due)',
    );
  }

  Future<void> createLoan(
    String name,
    String lender,
    int account,
    int principal,
    int rate,
    int months,
    DateTime start,
    int dueDay,
    bool existing,
    String notes, {
    int? customEmi,
  }) => transaction(() async {
    if (name.trim().isEmpty ||
        lender.trim().isEmpty ||
        dueDay < 1 ||
        dueDay > 31) {
      throw const FormatException();
    }
    final plan = schedule(principal, rate, months, customEmi: customEmi);
    final valid = await customSelect(
      "SELECT id FROM accounts WHERE id=? AND archived=0 AND kind!='Credit'",
      variables: [Variable(account)],
    ).get();
    if (valid.isEmpty) throw const FormatException();
    final event = existing
        ? null
        : await _movement('loan', principal, account, name, start);
    final id = await customInsert(
      'INSERT INTO loans(name,lender,account,principal,rate,months,start,due_day,notes,disbursement) VALUES(?,?,?,?,?,?,?,?,?,?)',
      variables: [
        Variable(name.trim()),
        Variable(lender.trim()),
        Variable(account),
        Variable(principal),
        Variable(rate),
        Variable(months),
        Variable(start.millisecondsSinceEpoch),
        Variable(dueDay),
        Variable(notes),
        Variable<int>(event),
      ],
    );
    if (customEmi != null) {
      await setting('loan_custom_emi/$id', '$customEmi');
    }
    var first = DateTime(
      start.year,
      start.month,
      dueDay.clamp(1, DateTime(start.year, start.month + 1, 0).day),
    );
    if (!first.isAfter(start)) first = DateTime(start.year, start.month + 1);
    for (var i = 0; i < plan.length; i++) {
      final last = DateTime(first.year, first.month + i + 1, 0);
      final due = DateTime(last.year, last.month, dueDay.clamp(1, last.day));
      await customStatement(
        'INSERT INTO installments(loan,number,due,principal,interest) VALUES(?,?,?,?,?)',
        [
          id,
          i + 1,
          due.millisecondsSinceEpoch,
          plan[i].principal,
          plan[i].interest,
        ],
      );
    }
  });
  Future<void> payInstallment(
    int loan,
    int number,
    int account,
    DateTime date, {
    String note = '',
  }) => transaction(() async {
    final next = (await customSelect(
      'SELECT i.*,l.name,l.start FROM installments i JOIN loans l ON l.id=i.loan WHERE loan=? AND paid IS NULL ORDER BY number LIMIT 1',
      variables: [Variable(loan)],
    ).getSingle()).data;
    if (next['number'] != number ||
        date.millisecondsSinceEpoch < next['start']) {
      throw const FormatException();
    }
    final p = next['principal'] as int, i = next['interest'] as int;
    final title = note.trim().isEmpty
        ? next['name'] as String
        : '${next['name']} · ${note.trim()}';
    final pe = p == 0 ? null : await _movement('emi', -p, account, title, date);
    final ie = i == 0
        ? null
        : await _movement(
            'expense',
            -i,
            account,
            title,
            date,
            category: await loanInterestCategory(loan),
          );
    await customStatement(
      'UPDATE installments SET paid=?,principal_event=?,interest_event=? WHERE loan=? AND number=?',
      [date.millisecondsSinceEpoch, pe, ie, loan, number],
    );
  });

  /// Resolves the expense category for loan interest without relying on a
  /// numeric id. The category already used by this loan wins (it may be a
  /// renamed or custom category), then the canonical "Loan Interest" category,
  /// which is created only when the ledger genuinely lacks one.
  Future<int> loanInterestCategory(int loan) async {
    final prior = await customSelect(
      'SELECT e.category FROM installments i JOIN events e ON e.id=i.interest_event WHERE i.loan=? AND e.category IS NOT NULL ORDER BY i.number DESC LIMIT 1',
      variables: [Variable(loan)],
    ).getSingleOrNull();
    if (prior != null) return prior.read<int>('category');
    final named = await customSelect(
      "SELECT id FROM categories WHERE kind='expense' AND name='Loan Interest' COLLATE NOCASE ORDER BY archived,id LIMIT 1",
    ).getSingleOrNull();
    if (named != null) return named.read<int>('id');
    return customInsert(
      "INSERT INTO categories(name,kind) VALUES('Loan Interest','expense')",
    );
  }

  /// Changes only projected unpaid installments. The original loan terms,
  /// paid history and every cash-account entry stay untouched.
  Future<void> updateScheduledEmi(
    int loan,
    int amount, {
    required int expectedNextNumber,
    required int expectedRemaining,
    required int expectedNextAmount,
  }) => transaction(() async {
    final terms = (await query('SELECT * FROM loans WHERE id=?', [
      loan,
    ])).single;
    final unpaid = await query(
      'SELECT * FROM installments WHERE loan=? AND paid IS NULL ORDER BY number',
      [loan],
    );
    if (unpaid.isEmpty || unpaid.first['number'] != expectedNextNumber) {
      throw const FormatException();
    }
    if ((unpaid.first['principal'] as int) +
            (unpaid.first['interest'] as int) !=
        expectedNextAmount) {
      throw const FormatException();
    }
    final remaining = unpaid.fold<int>(
      0,
      (sum, row) => sum + (row['principal'] as int),
    );
    if (remaining != expectedRemaining) throw const FormatException();
    final laterPaid = await query(
      'SELECT number FROM installments WHERE loan=? AND paid IS NOT NULL AND number>=?',
      [loan, expectedNextNumber],
    );
    if (laterPaid.isNotEmpty) throw const FormatException();
    final plan = schedule(
      remaining,
      terms['rate'] as int,
      unpaid.length,
      customEmi: amount,
    );
    final first = DateTime.fromMillisecondsSinceEpoch(
      unpaid.first['due'] as int,
    );
    await customStatement(
      'DELETE FROM installments WHERE loan=? AND paid IS NULL',
      [loan],
    );
    for (var index = 0; index < plan.length; index++) {
      final last = DateTime(first.year, first.month + index + 1, 0);
      final due = index == 0
          ? first
          : DateTime(
              last.year,
              last.month,
              (terms['due_day'] as int).clamp(1, last.day),
            );
      await customStatement(
        'INSERT INTO installments(loan,number,due,principal,interest) VALUES(?,?,?,?,?)',
        [
          loan,
          expectedNextNumber + index,
          due.millisecondsSinceEpoch,
          plan[index].principal,
          plan[index].interest,
        ],
      );
    }
    await setting('loan_custom_emi/$loan', '$amount');
    await setting('loan_emi_revised/$loan', '1');
  });
  Future<void> addLending() async {
    await customStatement(
      "CREATE TABLE ious(id INTEGER PRIMARY KEY REFERENCES events(id),person TEXT NOT NULL,due INTEGER)",
    );
    await customStatement(
      'CREATE TABLE iou_payments(event INTEGER PRIMARY KEY REFERENCES events(id),iou INTEGER NOT NULL REFERENCES ious(id))',
    );
    await customStatement('CREATE INDEX iou_repayments ON iou_payments(iou)');
    await customStatement(
      """CREATE VIEW iou_balances AS SELECT i.*,e.kind,e.note,e.source,e.stamp,e.amount principal,e.amount-COALESCE((SELECT SUM(p.amount) FROM iou_payments r JOIN events p ON p.id=r.event WHERE r.iou=i.id),0) remaining FROM ious i JOIN events e ON e.id=i.id""",
    );
  }

  Future<int> _movement(
    String kind,
    int delta,
    int account,
    String note,
    DateTime date, {
    int? category,
  }) async {
    final valid = await customSelect(
      "SELECT id FROM accounts WHERE id=? AND archived=0 AND kind!='Credit'",
      variables: [Variable(account)],
    ).get();
    if (valid.isEmpty || delta == 0) throw const FormatException();
    final id = await customInsert(
      'INSERT INTO events(kind,amount,source,note,stamp,category) VALUES(?,?,?,?,?,?)',
      variables: [
        Variable(kind),
        Variable(delta.abs()),
        Variable(account),
        Variable(note),
        Variable(date.millisecondsSinceEpoch),
        Variable<int>(category),
      ],
    );
    await customStatement('INSERT INTO entries VALUES(?,?,?)', [
      id,
      await balanceOwner(account),
      delta,
    ]);
    return id;
  }

  Future<void> createIou(
    String person,
    int amount,
    int account,
    bool lent,
    DateTime date, {
    DateTime? due,
    String note = '',
  }) => transaction(() async {
    if (person.trim().isEmpty || amount <= 0) throw const FormatException();
    final id = await _movement(
      lent ? 'lend' : 'borrow',
      lent ? -amount : amount,
      account,
      note,
      date,
    );
    await customStatement('INSERT INTO ious VALUES(?,?,?)', [
      id,
      person.trim(),
      due?.millisecondsSinceEpoch,
    ]);
  });
  Future<void> repayIou(int id, int amount, int account, DateTime date) =>
      transaction(() async {
        final record = (await customSelect(
          'SELECT * FROM iou_balances WHERE id=?',
          variables: [Variable(id)],
        ).getSingle()).data;
        if (amount < 1 ||
            amount > record['remaining'] ||
            date.millisecondsSinceEpoch < record['stamp']) {
          throw const FormatException();
        }
        final lent = record['kind'] == 'lend';
        final event = await _movement(
          lent ? 'received' : 'repaid',
          lent ? amount : -amount,
          account,
          record['person'],
          date,
        );
        await customStatement('INSERT INTO iou_payments VALUES(?,?)', [
          event,
          id,
        ]);
      });

  /// Reverses one repayment: removes its link first, then the event (entries
  /// cascade). The remaining principal is recalculated by `iou_balances`.
  Future<void> removeIouPayment(int event) => transaction(() async {
    await customStatement('DELETE FROM iou_payments WHERE event=?', [event]);
    await remove(event);
  });

  Future<void> addBudgets() => customStatement(
    'CREATE TABLE budgets(category INTEGER NOT NULL REFERENCES categories(id),month INTEGER NOT NULL,amount INTEGER NOT NULL CHECK(amount>0),recurring INTEGER NOT NULL CHECK(recurring IN(0,1)),PRIMARY KEY(category,month))',
  );
  Future<void> setBudget(
    int category,
    DateTime month,
    int amount,
    bool recurring,
  ) async {
    final cat = await customSelect(
      "SELECT id FROM categories WHERE kind='expense' AND id=?",
      variables: [Variable(category)],
    ).get();
    if (cat.isEmpty || amount < 1) throw const FormatException();
    await customStatement(
      'INSERT INTO budgets(category,month,amount,recurring) VALUES(?,?,?,?) ON CONFLICT(category,month) DO UPDATE SET amount=excluded.amount,recurring=excluded.recurring',
      [category, month.year * 12 + month.month, amount, recurring ? 1 : 0],
    );
  }

  Future<void> saveBudget({
    int? id,
    required int category,
    required DateTime start,
    required int amount,
    required bool recurring,
  }) => transaction(() async {
    final month = start.year * 12 + start.month;
    if (amount <= 0 ||
        (await query(
          "SELECT id FROM categories WHERE id=? AND kind='expense' AND (archived=0 OR id=(SELECT category FROM budgets WHERE id=?))",
          [category, id],
        )).isEmpty) {
      throw const FormatException();
    }
    if (id == null) {
      await customStatement(
        'INSERT INTO budgets(category,month,amount,recurring) VALUES(?,?,?,?)',
        [category, month, amount, recurring ? 1 : 0],
      );
    } else {
      if ((await query('SELECT id FROM budgets WHERE id=?', [id])).isEmpty) {
        throw StateError('Budget removed');
      }
      await customStatement(
        'UPDATE budgets SET category=?,month=?,amount=?,recurring=? WHERE id=?',
        [category, month, amount, recurring ? 1 : 0, id],
      );
    }
  });

  Future<void> deleteBudget(int id) =>
      customStatement('DELETE FROM budgets WHERE id=?', [id]);

  Future<List<Map<String, dynamic>>> budgets(DateTime month) async {
    final key = month.year * 12 + month.month;
    return (await customSelect(
      """WITH chosen AS (SELECT category,MAX(month) AS month FROM budgets WHERE month<=? GROUP BY category), expenses AS (SELECT category,SUM(amount) spent FROM events WHERE kind='expense' AND stamp>=? AND stamp<? GROUP BY category) SELECT b.*,c.name,c.icon,c.color,c.symbol,c.tint,c.artwork,COALESCE(e.spent,0) spent FROM chosen x JOIN budgets b USING(category,month) JOIN categories c ON c.id=b.category LEFT JOIN expenses e ON e.category=b.category WHERE b.month=? OR recurring=1 ORDER BY c.name""",
      variables: [
        Variable(key),
        Variable(DateTime(month.year, month.month).millisecondsSinceEpoch),
        Variable(DateTime(month.year, month.month + 1).millisecondsSinceEpoch),
        Variable(key),
      ],
    ).get()).map((r) => r.data).toList();
  }

  Future<void> addCards() => customStatement(
    'CREATE TABLE cards(account INTEGER PRIMARY KEY REFERENCES accounts ON DELETE CASCADE,credit_limit INTEGER NOT NULL CHECK(credit_limit>0),cycle INTEGER NOT NULL CHECK(cycle BETWEEN 1 AND 31),due INTEGER NOT NULL CHECK(due BETWEEN 1 AND 31))',
  );
  Future<void> addGrouping() async {
    await customStatement(
      'ALTER TABLE categories ADD COLUMN archived INTEGER NOT NULL DEFAULT 0 CHECK(archived IN (0,1))',
    );
    await customStatement(
      'ALTER TABLE categories ADD COLUMN icon INTEGER NOT NULL DEFAULT 0 CHECK(icon BETWEEN 0 AND 4)',
    );
    await customStatement(
      'ALTER TABLE categories ADD COLUMN color INTEGER NOT NULL DEFAULT 0 CHECK(color BETWEEN 0 AND 4)',
    );
    await customStatement('UPDATE categories SET color=id%5');
    await customStatement(
      'CREATE TABLE labels(id INTEGER PRIMARY KEY,name TEXT NOT NULL COLLATE NOCASE UNIQUE,color INTEGER NOT NULL CHECK(color BETWEEN 0 AND 4))',
    );
    await customStatement(
      'CREATE TABLE event_labels(event INTEGER NOT NULL REFERENCES events ON DELETE CASCADE,label INTEGER NOT NULL REFERENCES labels ON DELETE CASCADE,PRIMARY KEY(event,label))',
    );
    await customStatement(
      'CREATE INDEX label_events ON event_labels(label,event)',
    );
    await customStatement(
      "CREATE TRIGGER label_limit BEFORE INSERT ON event_labels WHEN (SELECT count(*) FROM event_labels WHERE event=NEW.event)>=5 BEGIN SELECT RAISE(ABORT,'Too many labels'); END",
    );
  }

  Future<int> saveGroup({
    required bool label,
    required String name,
    required int color,
    int icon = 0,
    String kind = 'expense',
    bool archived = false,
    int? id,
  }) => transaction(() async {
    if (name.trim().isEmpty ||
        color < 0 ||
        color > 4 ||
        icon < 0 ||
        icon > 4 ||
        !['income', 'expense', 'transfer'].contains(kind)) {
      throw const FormatException();
    }
    if (label) {
      if (id == null) {
        await customStatement('INSERT INTO labels(name,color) VALUES(?,?)', [
          name.trim(),
          color,
        ]);
      } else {
        await customStatement('UPDATE labels SET name=?,color=? WHERE id=?', [
          name.trim(),
          color,
          id,
        ]);
      }
    } else {
      final conflict = await customSelect(
        'SELECT id FROM categories WHERE name=? COLLATE NOCASE AND kind=? AND id!=?',
        variables: [Variable(name.trim()), Variable(kind), Variable(id ?? 0)],
      ).get();
      if (conflict.isNotEmpty) throw const FormatException();
      if (id == null) {
        await customStatement(
          'INSERT INTO categories(name,kind,color,icon) VALUES(?,?,?,?)',
          [name.trim(), kind, color, icon],
        );
      } else {
        await customStatement(
          'UPDATE categories SET name=?,color=?,icon=?,archived=? WHERE id=?',
          [name.trim(), color, icon, archived ? 1 : 0, id],
        );
      }
    }
    return id ??
        (await rows('SELECT last_insert_rowid() id')).single['id'] as int;
  });

  Future<void> removeCategory(int id) => transaction(() async {
    final row = (await query('SELECT is_default FROM categories WHERE id=?', [
      id,
    ])).single;
    if (row['is_default'] == 1) throw StateError('Default category');
    final used = await query(
      'SELECT 1 FROM events WHERE category=? UNION ALL SELECT 1 FROM budgets WHERE category=? LIMIT 1',
      [id, id],
    );
    if (used.isNotEmpty) {
      await customStatement('UPDATE categories SET archived=1 WHERE id=?', [
        id,
      ]);
    } else {
      await customStatement('DELETE FROM categories WHERE id=?', [id]);
    }
  });
  Future<Set<int>> eventLabels(int event) async => (await customSelect(
    'SELECT label FROM event_labels WHERE event=?',
    variables: [Variable(event)],
  ).get()).map((row) => row.read<int>('label')).toSet();
  Future<Map<String, dynamic>> labelTotals(
    int id,
    DateTime start,
    DateTime end,
  ) async => (await customSelect(
    """SELECT COUNT(*) n,COALESCE(SUM(CASE WHEN e.kind='income' THEN amount ELSE 0 END),0) income,COALESCE(SUM(CASE WHEN e.kind='expense' THEN amount ELSE 0 END),0) expense,COUNT(CASE WHEN e.kind='income' THEN 1 END) income_count,COUNT(CASE WHEN e.kind='expense' THEN 1 END) expense_count FROM event_labels l JOIN events e ON e.id=l.event WHERE l.label=? AND stamp>=? AND stamp<?""",
    variables: [
      Variable(id),
      Variable(start.millisecondsSinceEpoch),
      Variable(end.millisecondsSinceEpoch),
    ],
  ).getSingle()).data;

  /// One aggregate per label, including unused labels. Transfers and principal
  /// movements stay in the record count, never in ordinary cash-flow totals.
  Future<List<Map<String, dynamic>>> labelOverview({
    DateTime? start,
    DateTime? end,
  }) => query(
    """SELECT l.*,COUNT(e.id) n,
    COALESCE(SUM(CASE WHEN e.kind='income' THEN e.amount ELSE 0 END),0) income,
    COALESCE(SUM(CASE WHEN e.kind='expense' THEN e.amount ELSE 0 END),0) expense
    FROM labels l LEFT JOIN event_labels x ON x.label=l.id
    LEFT JOIN events e ON e.id=x.event AND e.kind!='opening'
    AND (? IS NULL OR e.stamp>=?) AND (? IS NULL OR e.stamp<?)
    GROUP BY l.id ORDER BY l.name COLLATE NOCASE,l.id""",
    [
      start?.millisecondsSinceEpoch,
      start?.millisecondsSinceEpoch,
      end?.millisecondsSinceEpoch,
      end?.millisecondsSinceEpoch,
    ],
  );

  /// Cascades only tag associations, never ledger events or entries.
  Future<void> deleteLabel(int id) => transaction(() async {
    await customStatement('DELETE FROM labels WHERE id=?', [id]);
    await customStatement('DELETE FROM settings WHERE key=?', [
      'label_icon_$id',
    ]);
  });
  Future<void> addAppearance() async {
    await customStatement(
      'ALTER TABLE accounts ADD COLUMN icon INTEGER NOT NULL DEFAULT 0 CHECK(icon BETWEEN 0 AND 4)',
    );
    await customStatement(
      'ALTER TABLE accounts ADD COLUMN color INTEGER NOT NULL DEFAULT 0 CHECK(color BETWEEN 0 AND 4)',
    );
  }

  Future<List<Map<String, dynamic>>> spending(DateTime month) async {
    final result = await customSelect(
      """SELECT c.id,c.name,c.color,SUM(e.amount) AS spent FROM events e JOIN categories c ON e.category=c.id WHERE e.kind='expense' AND e.stamp>=? AND e.stamp<? GROUP BY c.id ORDER BY spent DESC,c.id""",
      variables: [
        Variable(DateTime(month.year, month.month).millisecondsSinceEpoch),
        Variable(DateTime(month.year, month.month + 1).millisecondsSinceEpoch),
      ],
    ).get();
    return result.map((r) => r.data).toList();
  }

  Future<void> addBankLinks() => customStatement(
    'ALTER TABLE accounts ADD COLUMN bank_id INTEGER REFERENCES accounts(id)',
  );
  Future<int> balanceOwner(int id) async => (await customSelect(
    'SELECT COALESCE(bank_id,id) AS owner FROM accounts WHERE id=?',
    variables: [Variable(id)],
  ).getSingle()).read<int>('owner');
  Future<void> upgradeAccounts() async {
    await customStatement(
      'ALTER TABLE accounts ADD COLUMN archived INTEGER NOT NULL DEFAULT 0 CHECK(archived IN (0,1))',
    );
    await customStatement(
      'ALTER TABLE accounts ADD COLUMN included INTEGER NOT NULL DEFAULT 1 CHECK(included IN (0,1))',
    );
    await customStatement(
      'ALTER TABLE accounts ADD COLUMN preferred INTEGER NOT NULL DEFAULT 0 CHECK(preferred IN (0,1))',
    );
    await customStatement(
      'CREATE UNIQUE INDEX single_default ON accounts(preferred) WHERE preferred=1',
    );
    await chooseFallback();
  }

  Future<void> chooseFallback() => customStatement(
    'UPDATE accounts SET preferred=1 WHERE id=(SELECT MIN(id) FROM accounts WHERE archived=0) AND NOT EXISTS(SELECT 1 FROM accounts WHERE preferred=1)',
  );
  Future<void> updateAccount(
    int id,
    String name, {
    required bool archived,
    required bool included,
    required bool preferred,
    int? icon,
    int? color,
    String? holder,
    String? lastFour,
    String? currency,
    int? accent,
    int? correctedBalance,
    int? creditLimit,
    int? cycle,
    int? due,
  }) => transaction(() async {
    final current = (await query('SELECT * FROM accounts WHERE id=?', [
      id,
    ])).single;
    if (current['currency'] != 'INR') {
      throw const FormatException(
        'Unsupported legacy currency: no conversion was made.',
      );
    }
    validateAccountIdentity(
      holder ?? current['holder'] as String,
      lastFour ?? current['last_four'] as String,
      currency ?? current['currency'] as String,
    );
    if (name.trim().isEmpty || (archived && preferred)) {
      throw const FormatException();
    }
    if (archived &&
        (await customSelect(
          'SELECT id FROM accounts WHERE bank_id=? AND archived=0',
          variables: [Variable(id)],
        ).get()).isNotEmpty) {
      throw const FormatException();
    }
    if (!archived &&
        (await customSelect(
          'SELECT a.id FROM accounts a JOIN accounts b ON b.id=a.bank_id WHERE a.id=? AND b.archived=1',
          variables: [Variable(id)],
        ).get()).isNotEmpty) {
      throw const FormatException();
    }
    if (preferred) {
      await customStatement(
        'UPDATE accounts SET preferred=0 WHERE preferred=1',
      );
    }
    await customStatement(
      'UPDATE accounts SET name=?,archived=?,included=?,preferred=?,icon=COALESCE(?,icon),color=COALESCE(?,color),holder=COALESCE(?,holder),last_four=COALESCE(?,last_four),currency=COALESCE(?,currency),accent=COALESCE(?,accent) WHERE id=?',
      [
        name.trim(),
        archived ? 1 : 0,
        included ? 1 : 0,
        preferred ? 1 : 0,
        icon,
        color,
        holder?.trim(),
        lastFour,
        currency,
        accent,
        id,
      ],
    );
    if (correctedBalance != null) {
      if (correctedBalance < 0 ||
          current['bank_id'] != null ||
          current['kind'] == 'Credit' ||
          archived) {
        throw const FormatException();
      }
      final balance = (await customSelect(
        'SELECT COALESCE(SUM(l.delta),0) AS balance FROM entries l JOIN events e ON e.id=l.event WHERE l.account=? AND e.stamp<?',
        variables: [Variable(id), Variable(endOfDay(DateTime.now()))],
      ).getSingle()).read<int>('balance');
      final delta = correctedBalance - balance;
      if (delta != 0) {
        final event = await customInsert(
          'INSERT INTO events(kind,amount,source,note,stamp) VALUES(?,?,?,?,?)',
          variables: [
            Variable(delta > 0 ? 'adjustment_up' : 'adjustment_down'),
            Variable(delta.abs()),
            Variable(id),
            Variable(''),
            Variable(DateTime.now().millisecondsSinceEpoch),
          ],
        );
        await customStatement('INSERT INTO entries VALUES (?,?,?)', [
          event,
          id,
          delta,
        ]);
      }
    }
    if (creditLimit != null || cycle != null || due != null) {
      if (current['kind'] != 'Credit' ||
          creditLimit == null ||
          creditLimit <= 0 ||
          cycle == null ||
          cycle < 1 ||
          cycle > 31 ||
          due == null ||
          due < 1 ||
          due > 31) {
        throw const FormatException();
      }
      await customStatement(
        'INSERT INTO cards(account,credit_limit,cycle,due) VALUES(?,?,?,?) ON CONFLICT(account) DO UPDATE SET credit_limit=excluded.credit_limit,cycle=excluded.cycle,due=excluded.due',
        [id, creditLimit, cycle, due],
      );
    }
    await chooseFallback();
  });
  Future<void> deleteAccount(int id) => transaction(() async {
    final used = await query(
      'SELECT 1 FROM entries WHERE account=? UNION ALL SELECT 1 FROM events WHERE source=? OR destination=? UNION ALL SELECT 1 FROM accounts WHERE bank_id=? LIMIT 1',
      [id, id, id, id],
    );
    if (used.isNotEmpty) {
      throw StateError('Archive accounts with financial history instead.');
    }
    await customStatement('DELETE FROM accounts WHERE id=?', [id]);
    await chooseFallback();
  });
  Future<List<Map<String, dynamic>>> report(
    String group,
    DateTime start,
    DateTime end, {
    int? account,
  }) async {
    final bucket = switch (group) {
      'category' => "COALESCE(c.name,'')",
      'account' => 'a.name',
      'month' => "strftime('%Y-%m',e.stamp/1000,'unixepoch','localtime')",
      'week' =>
        "date(e.stamp/1000,'unixepoch','localtime','-6 days','weekday 1')",
      'day' => "date(e.stamp/1000,'unixepoch','localtime')",
      _ => throw const FormatException(),
    };
    final sql =
        """SELECT $bucket bucket,SUM(CASE WHEN e.kind='income' THEN e.amount ELSE 0 END) income,SUM(CASE WHEN e.kind='expense' THEN e.amount ELSE 0 END) expense FROM events e JOIN accounts a ON a.id=e.source LEFT JOIN categories c ON c.id=e.category WHERE e.kind IN ('income','expense') AND e.stamp>=? AND e.stamp<? ${account == null ? '' : 'AND (e.source=? OR a.bank_id=?)'} GROUP BY $bucket ORDER BY bucket""";
    return (customSelect(
      sql,
      variables: [
        Variable(start.millisecondsSinceEpoch),
        Variable(end.millisecondsSinceEpoch),
        if (account != null) ...[Variable(account), Variable(account)],
      ],
    )).map((r) => r.data).get();
  }

  (String, List<Variable>) _historyWhere({
    String query = '',
    String? kind,
    int? account,
    int? category,
    int? label,
    DateTime? start,
    DateTime? end,
    int? minimum,
    int? maximum,
  }) {
    final conditions = <String>["e.kind!='opening'"];
    final values = <Variable>[];
    if (kind != null) {
      conditions.add('e.kind=?');
      values.add(Variable(kind));
    }
    if (account != null) {
      conditions.add(
        '(e.source=? OR e.destination=? OR EXISTS(SELECT 1 FROM entries l WHERE l.event=e.id AND l.account=?))',
      );
      values.addAll([Variable(account), Variable(account), Variable(account)]);
    }
    if (label != null) {
      conditions.add(
        'EXISTS(SELECT 1 FROM event_labels l WHERE l.event=e.id AND l.label=?)',
      );
      values.add(Variable(label));
    }
    if (category != null) {
      conditions.add('e.category=?');
      values.add(Variable(category));
    }
    if (start != null) {
      conditions.add('e.stamp>=?');
      values.add(Variable(start.millisecondsSinceEpoch));
    }
    if (end != null) {
      conditions.add('e.stamp<?');
      values.add(Variable(end.millisecondsSinceEpoch));
    }
    if (minimum != null) {
      conditions.add('e.amount>=?');
      values.add(Variable(minimum));
    }
    if (maximum != null) {
      conditions.add('e.amount<=?');
      values.add(Variable(maximum));
    }
    if (query.trim().isNotEmpty) {
      final text = query.trim();
      int? value;
      try {
        value = parsePaise(text.replaceAll(',', '').replaceAll('₹', ''));
      } on FormatException {
        value = null;
      }
      conditions.add(
        "(${['e.note', 'a.name', 'd.name', 'c.name'].map((field) => 'instr(lower($field),lower(?))>0').join(' OR ')} OR EXISTS(SELECT 1 FROM event_labels x JOIN labels t ON t.id=x.label WHERE x.event=e.id AND instr(lower(t.name),lower(?))>0) OR e.amount=?)",
      );
      values.addAll([
        for (var i = 0; i < 5; i++) Variable(text),
        Variable(value ?? -1),
      ]);
    }
    return (conditions.join(' AND '), values);
  }

  Future<List<Map<String, dynamic>>> history({
    String query = '',
    String? kind,
    int? account,
    int? category,
    int? label,
    DateTime? start,
    DateTime? end,
    int? minimum,
    int? maximum,
    int? limit = 30,
    int offset = 0,
  }) async {
    final (where, values) = _historyWhere(
      query: query,
      kind: kind,
      account: account,
      category: category,
      label: label,
      start: start,
      end: end,
      minimum: minimum,
      maximum: maximum,
    );
    return _historyRows(where, values, limit, offset);
  }

  Future<Map<String, dynamic>?> eventById(int id) async =>
      (await _historyRows('e.id=?', [Variable(id)], 1, 0)).firstOrNull;

  Future<List<Map<String, dynamic>>> _historyRows(
    String where,
    List<Variable> values,
    int? limit,
    int offset,
  ) async {
    final page = limit == null ? '' : ' LIMIT ? OFFSET ?';
    if (limit != null) {
      values.add(Variable(limit));
      values.add(Variable(offset));
    }
    final result = await customSelect(
      "SELECT e.*,a.name account,a.icon account_icon,d.name target,c.name title,c.icon category_icon,c.color category_color,c.symbol category_symbol,c.tint category_tint,c.artwork category_artwork,(SELECT group_concat(name, ' · ') FROM (SELECT t.name FROM event_labels x JOIN labels t ON t.id=x.label WHERE x.event=e.id ORDER BY t.name)) label_names,(SELECT group_concat(t.name,'|') FROM event_labels x JOIN labels t ON t.id=x.label WHERE x.event=e.id) export_labels,EXISTS(SELECT 1 FROM installments ins WHERE ins.interest_event=e.id) linked_interest FROM events e JOIN accounts a ON a.id=e.source LEFT JOIN accounts d ON d.id=e.destination LEFT JOIN categories c ON c.id=e.category WHERE $where ORDER BY e.stamp DESC,e.id DESC$page",
      variables: values,
    ).get();
    return result.map((row) => row.data).toList();
  }

  /// Full matching-period aggregates, independent of the paginated history.
  /// Local calendar dates align with the date picker's half-open boundaries.
  Future<List<Map<String, dynamic>>> cashFlowDays({
    int? minimum,
    int? maximum,
    required DateTime start,
    required DateTime end,
    String query = '',
    String? kind,
    int? account,
    int? category,
    int? label,
  }) async {
    final (where, values) = _historyWhere(
      query: query,
      kind: kind,
      account: account,
      category: category,
      label: label,
      start: start,
      end: end,
      minimum: minimum,
      maximum: maximum,
    );
    final result = await customSelect(
      """SELECT strftime('%Y-%m-%d',e.stamp/1000,'unixepoch','localtime') day,
      COALESCE(SUM(CASE WHEN e.kind='income' THEN e.amount ELSE 0 END),0) income,
      COALESCE(SUM(CASE WHEN e.kind='expense' THEN e.amount ELSE 0 END),0) expense
      FROM events e JOIN accounts a ON a.id=e.source LEFT JOIN accounts d ON d.id=e.destination
      LEFT JOIN categories c ON c.id=e.category WHERE $where AND e.kind IN ('income','expense')
      GROUP BY day ORDER BY day""",
      variables: values,
    ).get();
    return result.map((r) => r.data).toList();
  }

  Future<List<Map<String, dynamic>>> rows(String sql) async =>
      (await customSelect(sql).get()).map((r) => r.data).toList();

  /// Parameterised read helper for reports, backup, CSV and data health.
  Future<List<Map<String, dynamic>>> query(
    String sql, [
    List<Object?> args = const [],
  ]) async => (await customSelect(
    sql,
    variables: [for (final value in args) Variable<Object>(value)],
  ).get()).map((r) => r.data).toList();

  /// Display defaults only. Existing persisted colours are never rewritten.
  static int defaultAccountColor(String kind) => switch (kind) {
    'Bank' || 'Savings' || 'Debit' => 1,
    'Credit' => 2,
    'Wallet' => 3,
    'UPI' => 4,
    _ => 0,
  };

  Future<void> account(
    String name,
    int opening, {
    String kind = 'Bank',
    int? bankId,
    int? creditLimit,
    int cycle = 1,
    int due = 1,
    String holder = '',
    String lastFour = '',
    String currency = 'INR',
    int? icon,
    int? color,
    int accent = 0,
    bool included = true,
    bool preferred = false,
  }) => transaction(() async {
    if (name.trim().isEmpty || opening < 0) throw const FormatException();
    if (![
      'Bank',
      'Savings',
      'Cash',
      'Wallet',
      'Debit',
      'Credit',
      'UPI',
    ].contains(kind)) {
      throw const FormatException();
    }
    validateAccountIdentity(holder, lastFour, currency);
    if (bankId != null) {
      if (opening != 0 || !['Debit', 'UPI'].contains(kind)) {
        throw const FormatException();
      }
      final bank = await customSelect(
        "SELECT id FROM accounts WHERE id=? AND kind='Bank' AND archived=0 AND bank_id IS NULL",
        variables: [Variable(bankId)],
      ).get();
      if (bank.isEmpty) throw const FormatException();
    }
    final id = await customInsert(
      'INSERT INTO accounts(name,kind,bank_id) VALUES (?,?,?)',
      variables: [Variable(name.trim()), Variable(kind), Variable<int>(bankId)],
    );
    // Display metadata only; preserve all existing account records and amounts.
    await customStatement(
      'UPDATE accounts SET icon=?,color=?,accent=?,holder=?,last_four=?,currency=?,included=? WHERE id=?',
      [
        icon ??
            switch (kind) {
              'Cash' || 'UPI' => 4,
              'Wallet' => 1,
              'Debit' || 'Credit' => 2,
              'Savings' => 3,
              _ => 0,
            },
        color ?? defaultAccountColor(kind),
        accent,
        holder.trim(),
        lastFour,
        currency,
        bankId == null && kind != 'Credit' && included ? 1 : 0,
        id,
      ],
    );
    if (kind == 'Credit') {
      if (creditLimit == null || creditLimit <= 0) {
        throw const FormatException();
      }
      await customStatement('INSERT INTO cards VALUES(?,?,?,?)', [
        id,
        creditLimit,
        cycle,
        due,
      ]);
    }
    if (preferred) {
      await customStatement(
        'UPDATE accounts SET preferred=0 WHERE preferred=1',
      );
      await customStatement('UPDATE accounts SET preferred=1 WHERE id=?', [id]);
    }
    await chooseFallback();
    if (opening > 0) await post('opening', opening, id);
  });
  Future<int> post(
    String kind,
    int amount,
    int source, {
    int? destination,
    int? category,
    String note = '',
    DateTime? date,
    int? edit,
    Set<int>? labels,
  }) => transaction(() async {
    if (amount <= 0 ||
        !['opening', 'expense', 'income', 'transfer'].contains(kind)) {
      throw const FormatException();
    }
    if (kind == 'transfer' && (destination == null || destination == source)) {
      throw const FormatException();
    }
    if (kind != 'transfer' && destination != null) {
      throw const FormatException();
    }
    if (edit == null &&
        (await customSelect(
          'SELECT id FROM accounts WHERE archived=1 AND id IN (?,?)',
          variables: [Variable(source), Variable(destination ?? source)],
        ).get()).isNotEmpty) {
      throw const FormatException();
    }
    if (kind == 'income' ||
        kind == 'expense' ||
        kind == 'transfer' && category != null) {
      final found = await customSelect(
        'SELECT id FROM categories WHERE id=? AND kind=? AND (archived=0 OR id=(SELECT category FROM events WHERE id=?))',
        variables: [
          Variable(category ?? 0),
          Variable(kind),
          Variable(edit ?? 0),
        ],
      ).get();
      if (found.isEmpty) throw const FormatException();
    }
    final cardSource = (await customSelect(
      'SELECT account FROM cards WHERE account=?',
      variables: [Variable(source)],
    ).get()).isNotEmpty;
    if (cardSource && (kind == 'income' || kind == 'transfer')) {
      throw const FormatException();
    }
    if (destination != null &&
        (await customSelect(
          'SELECT account FROM cards WHERE account=?',
          variables: [Variable(destination)],
        ).get()).isNotEmpty) {
      final debt = (await customSelect(
        'SELECT -COALESCE(SUM(delta),0) AS debt FROM entries WHERE account=? AND event!=?',
        variables: [Variable(destination), Variable(edit ?? 0)],
      ).getSingle()).read<int>('debt');
      if (amount > debt) throw const FormatException();
    }
    final owner = await balanceOwner(source);
    final target = destination == null ? null : await balanceOwner(destination);
    if (target == owner) throw const FormatException();
    final tags = labels ?? (edit == null ? <int>{} : await eventLabels(edit));
    if (tags.length > 5) throw const FormatException();
    if (edit != null) await remove(edit);
    await customStatement(
      'INSERT INTO events(id,kind,amount,source,destination,category,note,stamp) VALUES (?,?,?,?,?,?,?,?)',
      [
        edit,
        kind,
        amount,
        source,
        destination,
        category,
        note,
        (date ?? DateTime.now()).millisecondsSinceEpoch,
      ],
    );
    final id = (await customSelect(
      'SELECT last_insert_rowid() AS id',
    ).getSingle()).read<int>('id');
    for (final label in tags) {
      await customStatement('INSERT INTO event_labels VALUES(?,?)', [
        id,
        label,
      ]);
    }
    await customStatement('INSERT INTO entries VALUES (?,?,?)', [
      id,
      owner,
      ['expense', 'transfer'].contains(kind) || cardSource && kind == 'opening'
          ? -amount
          : amount,
    ]);
    if (kind == 'transfer') {
      await customStatement('INSERT INTO entries VALUES (?,?,?)', [
        id,
        target,
        amount,
      ]);
    }
    return id;
  });
  Future<void> remove(int id) =>
      customStatement('DELETE FROM events WHERE id=?', [id]);
  Future<void> setting(String key, String value) => customStatement(
    'INSERT OR REPLACE INTO settings VALUES (?,?)',
    [key, value],
  );
}

/// The ledger on disk was written by a newer Paisaro build than this one.
/// Extends [StateError] so existing callers that treat it as a state error
/// keep working, while the UI can offer "update the app" instead of a retry
/// that can never succeed.
class SchemaTooNewException extends StateError {
  SchemaTooNewException(this.found, this.supported)
    : super(
        'Database schema $found is newer than this app supports '
        '($supported). Install the newer Paisaro version.',
      );
  final int found;
  final int supported;
}
