import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:paisaro_glass/paisaro_glass.dart';

import '../core/database.dart';
import '../core/money.dart';
import '../l10n/app_localizations.dart';
import 'account_widgets.dart';
import 'design.dart';

typedef AccountRow = Map<String, dynamic>;

// ---------------------------------------------------------------------------
// 062 Accounts dashboard
// ---------------------------------------------------------------------------

class AccountsDashboard extends StatelessWidget {
  const AccountsDashboard({
    super.key,
    required this.accounts,
    required this.archived,
    required this.index,
    required this.controller,
    required this.money,
    required this.typeLabel,
    required this.hidden,
    required this.onSelected,
    required this.onOpenAccount,
    required this.onManageAccount,
    required this.onOpenCard,
    required this.onOpenLinked,
    required this.onAddAccount,
    required this.onManage,
    required this.onArchived,
    required this.onBack,
  });

  final List<AccountRow> accounts, archived;
  final int index;
  final PageController controller;
  final String Function(int) money;
  final String Function(String) typeLabel;
  final bool hidden;
  final ValueChanged<int> onSelected;
  final ValueChanged<AccountRow> onOpenAccount;
  final ValueChanged<AccountRow> onManageAccount;
  final ValueChanged<AccountRow> onOpenCard;
  final ValueChanged<AccountRow> onOpenLinked;
  final VoidCallback onAddAccount;
  final VoidCallback onManage;
  final VoidCallback onArchived;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    final selected = accounts.isEmpty
        ? null
        : accounts[index.clamp(0, accounts.length - 1)];
    final others = accounts
        .where(
          (a) =>
              a['id'] != selected?['id'] &&
              a['kind'] != 'Credit' &&
              a['bank_id'] == null,
        )
        .toList();
    final instruments = accounts
        .where(
          (a) =>
              a['id'] != selected?['id'] &&
              (a['kind'] == 'Credit' || a['bank_id'] != null),
        )
        .toList();
    final bankNames = {
      for (final a in accounts) a['id'] as int: a['name'] as String,
    };

    return ListView(
      key: const PageStorageKey('accounts'),
      padding: const EdgeInsets.only(bottom: 28),
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 21),
          child: AccountTopBar(
            title: s.accounts,
            onBack: onBack,
            actionGlyph: 'gfef0672f0',
            actionLabel: s.addAccount,
            onAction: onAddAccount,
          ),
        ),
        if (selected == null)
          Padding(
            padding: const EdgeInsets.fromLTRB(21, 14, 21, 0),
            child: GlassPanel(
              light: true,
              radius: 23,
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  GlassGlyph(
                    'gaebcabc89',
                    size: 34,
                    color: accountLink(context),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    s.noAccountsYet,
                    textAlign: TextAlign.center,
                    style: accountText(16, weight: FontWeight.w600),
                  ),
                  const SizedBox(height: 14),
                  GlassAction(
                    text: s.addAccount,
                    leading: const GlassGlyph('gfef0672f0', size: 18),
                    onPressed: onAddAccount,
                  ),
                ],
              ),
            ),
          )
        else ...[
          const SizedBox(height: 12),
          SizedBox(
            height: AccountGlassTile.heightFor(
              context,
              (MediaQuery.sizeOf(context).width - 42) *
                      controller.viewportFraction -
                  12,
            ),
            child: PageView.builder(
              key: const ValueKey('accounts-carousel'),
              controller: controller,
              itemCount: accounts.length,
              onPageChanged: onSelected,
              itemBuilder: (context, page) {
                final a = accounts[page];
                final balance = a['balance'] as int? ?? 0;
                final credit = a['kind'] == 'Credit';
                final shown = credit
                    ? (balance > 0 ? balance : (-balance).clamp(0, 1 << 62))
                    : balance;
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: AccountGlassTile(
                    key: ValueKey('account-card-${a['id']}'),
                    name: a['name'] as String,
                    typeLabel: a['kind'] == 'Credit'
                        ? (balance > 0 ? s.cardCredit : s.outstanding)
                        : a['bank_id'] != null
                        ? s.sharedBankBalance
                        : typeLabel(a['kind'] as String),
                    balance: money(shown),
                    kind: a['kind'] as String,
                    color: a['color'] as int? ?? 0,
                    holder: a['holder'] as String? ?? '',
                    lastFour: a['last_four'] as String? ?? '',
                    preferred: a['preferred'] == 1,
                    archived: a['archived'] == 1,
                    onTap: () => onOpenAccount(a),
                    onMore: () => onManageAccount(a),
                    moreLabel: s.manageAccount,
                    pageLabel: s.accountPageLabel(
                      a['name'] as String,
                      page + 1,
                      accounts.length,
                    ),
                  ),
                );
              },
            ),
          ),
          if (accounts.length > 1)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: LayoutBuilder(
                builder: (context, box) {
                  final dots = [
                    for (var page = 0; page < accounts.length; page++)
                      GestureDetector(
                        key: ValueKey('account-page-${accounts[page]['id']}'),
                        onTap: () => onSelected(page),
                        behavior: HitTestBehavior.opaque,
                        child: SizedBox(
                          width: 28,
                          height: 24,
                          child: Center(
                            child: AnimatedContainer(
                              duration: Brand.motion(
                                context,
                                const Duration(milliseconds: 180),
                              ),
                              width: page == index ? 17 : 6,
                              height: 6,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(3),
                                color: page == index
                                    ? accountSkin(context).accent
                                    : GlassScope.of(context).ink
                                          .withValues(alpha: .25),
                              ),
                            ),
                          ),
                        ),
                      ),
                  ];
                  // Many accounts must scroll, never overflow the dots row.
                  if (dots.length * 28 <= box.maxWidth) {
                    return Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: dots,
                    );
                  }
                  return SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(children: dots),
                  );
                },
              ),
            ),
          const SizedBox(height: 14),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 21),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (others.isNotEmpty) ...[
                  AccountSectionTitle(
                    s.otherAccounts,
                    action: s.manageAccount,
                    onAction: onManage,
                  ),
                  AccountGroup(
                    children: [
                      for (final a in others)
                        AccountCell(
                          title: a['name'] as String,
                          subtitle: a['bank_id'] != null
                              ? s.sharedBankBalance
                              : typeLabel(a['kind'] as String),
                          glyph: accountGlyph(a['kind'] as String),
                          tint: accountTint(a['kind'] as String),
                          value: money(a['balance'] as int? ?? 0),
                          onTap: () => onOpenAccount(a),
                        ),
                    ],
                  ),
                  const SizedBox(height: 20),
                ],
                if (instruments.isNotEmpty) ...[
                  AccountSectionTitle('Cards & linked accounts'),
                  AccountGroup(
                    children: [
                      for (final a in instruments)
                        AccountCell(
                          title: a['name'] as String,
                          subtitle: a['kind'] == 'Credit'
                              ? 'Excluded from total'
                              : 'Linked to ${bankNames[a['bank_id']] ?? ''}',
                          glyph: accountGlyph(a['kind'] as String),
                          tint: accountTint(a['kind'] as String),
                          value: a['kind'] == 'Credit'
                              ? '${money((-(a['balance'] as int? ?? 0)).clamp(0, 1 << 62))} due'
                              : null,
                          trailing: a['kind'] == 'Credit'
                              ? null
                              : GlassGlyph(
                                  'gf199815ba',
                                  size: 17,
                                  color: accountMutedColor(context)
                                      .withValues(alpha: .75),
                                ),
                          onTap: a['kind'] == 'Credit'
                              ? () => onOpenCard(a)
                              : () => onOpenLinked(a),
                        ),
                    ],
                  ),
                  const SizedBox(height: 20),
                ],
                if (archived.isNotEmpty) ...[
                  AccountSectionTitle(s.archived),
                  AccountGroup(
                    children: [
                      AccountCell(
                        title: s.archived,
                        subtitle: '${archived.length} ${s.accounts}',
                        glyph: 'g26e9cbccb',
                        tint: accountMutedColor(context),
                        onTap: onArchived,
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// 063 Account details
// ---------------------------------------------------------------------------

class AccountDetailsPage extends StatelessWidget {
  final Set<int> linkedIds;
  const AccountDetailsPage({
    this.linkedIds = const {},
    super.key,
    required this.row,
    required this.entries,
    required this.income,
    required this.expense,
    required this.hidden,
    required this.money,
    required this.eventType,
    required this.category,
    required this.typeLabel,
    required this.onAdd,
    required this.onTransfer,
    required this.onHistory,
    required this.onEdit,
    required this.onManage,
    required this.onViewAll,
    required this.onEntry,
  });

  final AccountRow row;
  final List<AccountRow> entries;
  final int income, expense;
  final bool hidden;
  final String Function(int) money;
  final String Function(String) eventType;
  final String Function(String) category;
  final String Function(String) typeLabel;
  final VoidCallback onAdd, onTransfer, onHistory, onEdit, onManage, onViewAll;
  final ValueChanged<AccountRow> onEntry;

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    final balance = row['balance'] as int? ?? 0;
    final credit = row['kind'] == 'Credit';
    final shown = credit
        ? (balance > 0 ? balance : (-balance).clamp(0, 1 << 62))
        : balance;
    final month = DateFormat('MMMM').format(DateTime.now());
    return AccountGlassPage(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 21),
            child: AccountTopBar(
              title: 'Account details',
              onBack: () => Navigator.maybePop(context),
              actionGlyph: 'gca7ef9f2d',
              actionLabel: s.manageAccount,
              onAction: onManage,
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(21, 4, 21, 24),
              children: [
                SizedBox(
                  height: AccountGlassTile.heightFor(
                    context,
                    MediaQuery.sizeOf(context).width - 42,
                  ),
                  child: AccountGlassTile(
                    name: row['name'] as String,
                    typeLabel: credit
                        ? s.creditCard
                        : typeLabel(row['kind'] as String),
                    balance: money(shown),
                    kind: row['kind'] as String,
                    color: row['color'] as int? ?? 0,
                    holder: row['holder'] as String? ?? '',
                    lastFour: row['last_four'] as String? ?? '',
                    preferred: row['preferred'] == 1,
                    archived: row['archived'] == 1,
                    onTap: onEdit,
                    onMore: onManage,
                    moreLabel: s.manageAccount,
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                      child: AccountActionOrb(
                        glyph: 'gfef0672f0',
                        label: s.addTransaction,
                        onTap: onAdd,
                        filled: true,
                      ),
                    ),
                    Expanded(
                      child: AccountActionOrb(
                        glyph: 'g2c5c279f0',
                        label: s.transfer,
                        onTap: onTransfer,
                      ),
                    ),
                    Expanded(
                      child: AccountActionOrb(
                        glyph: 'g0cc87882c',
                        label: s.history,
                        onTap: onHistory,
                      ),
                    ),
                    Expanded(
                      child: AccountActionOrb(
                        glyph: 'ge34180ca8',
                        label: s.edit,
                        onTap: onEdit,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                AccountSectionTitle('$month activity'),
                AccountMetricPair(
                  leftLabel: s.income,
                  leftValue: money(income),
                  rightLabel: s.expenses,
                  rightValue: money(expense),
                  leftColor: GlassScope.of(context).positive,
                  rightColor: GlassScope.of(context).negative,
                ),
                const SizedBox(height: 20),
                AccountSectionTitle(
                  s.recentTransactions,
                  action: s.viewAll,
                  onAction: onViewAll,
                ),
                if (entries.isEmpty)
                  GlassPanel(
                    light: true,
                    radius: 23,
                    padding: const EdgeInsets.all(18),
                    child: Text(
                      s.accountHistoryEmpty,
                      textAlign: TextAlign.center,
                      style: accountMuted(context, 13),
                    ),
                  )
                else
                  AccountGroup(
                    children: [
                      for (final e in entries.take(5))
                        _AccountEntry(
                          row: e,
                          perspective: linkedIds.contains(e['destination'])
                              ? e['destination'] as int
                              : row['id'] as int?,
                          money: money,
                          eventType: eventType,
                          category: category,
                          onTap: () => onEntry(e),
                        ),
                    ],
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(21, 6, 21, 12),
            child: GlassAction(
              text: s.addTransaction,
              leading: const GlassGlyph('gf80df6988', size: 20),
              onPressed: onAdd,
            ),
          ),
        ],
      ),
    );
  }
}

class _AccountEntry extends StatelessWidget {
  const _AccountEntry({
    required this.row,
    required this.perspective,
    required this.money,
    required this.eventType,
    required this.category,
    this.onTap,
  });
  final AccountRow row;
  final int? perspective;
  final String Function(int) money;
  final String Function(String) eventType;
  final String Function(String) category;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final kind = row['kind'] as String? ?? 'expense';
    final transfer = kind == 'transfer';
    final incoming =
        transfer && perspective != null && row['destination'] == perspective;
    final raw = money(row['amount'] as int? ?? 0);
    final signed = raw == '••••'
        ? raw
        : transfer
        ? '${incoming ? '+' : '−'}$raw'
        : kind == 'income'
        ? '+$raw'
        : kind == 'expense'
        ? '−$raw'
        : raw;
    final title = category(row['title'] as String? ?? eventType(kind));
    final stamp = DateTime.fromMillisecondsSinceEpoch(row['stamp'] as int);
    final time = DateFormat.jm().format(stamp);
    final subtitle = '${row['account'] ?? ''} · $time';
    final color = transfer
        ? Brand.transferOf(context)
        : kind == 'income'
        ? GlassScope.of(context).positive
        : kind == 'expense'
        ? GlassScope.of(context).negative
        : accountMutedColor(context);
    return AccountCell(
      title: title,
      subtitle: subtitle,
      glyph: kind == 'income' ? 'g26e9cbccb' : 'g05f3c3574',
      tint: color,
      trailing: Text(
        signed,
        maxLines: 1,
        style: accountText(
          14,
          weight: FontWeight.w600,
          color: color,
          spacing: -.28,
        ),
      ),
      onTap: onTap,
    );
  }
}

// ---------------------------------------------------------------------------
// 064 Account type
// ---------------------------------------------------------------------------

class AccountTypePage extends StatelessWidget {
  const AccountTypePage({
    super.key,
    required this.onType,
    required this.onLinkUPI,
    required this.onLinkDebit,
    required this.onCreditCard,
  });
  final ValueChanged<String> onType;
  final VoidCallback onLinkUPI, onLinkDebit, onCreditCard;

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    Widget row(String title, String glyph, Color tint, VoidCallback tap) =>
        AccountCell(title: title, glyph: glyph, tint: tint, onTap: tap);
    return AccountGlassPage(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 21),
            child: AccountTopBar(
              title: s.accountType,
              onBack: () => Navigator.maybePop(context),
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(21, 8, 21, 24),
              children: [
                Text(
                  'Choose an account',
                  style: accountText(
                    32,
                    weight: FontWeight.w600,
                    spacing: -1.2,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Start with how you hold or spend money.',
                  style: accountMuted(context, 14),
                ),
                const SizedBox(height: 18),
                AccountGroup(
                  children: [
                    row(
                      s.bank,
                      'gaebcabc89',
                      accountTint('Bank'),
                      () => onType('Bank'),
                    ),
                    row(
                      s.savingsAccount,
                      'gdb9b5df8d',
                      accountTint('Savings'),
                      () => onType('Savings'),
                    ),
                    row(
                      s.cash,
                      'g05f3c3574',
                      accountTint('Cash'),
                      () => onType('Cash'),
                    ),
                    row(
                      s.wallet,
                      'g26e9cbccb',
                      accountTint('Wallet'),
                      () => onType('Wallet'),
                    ),
                    row(s.upi, 'g4aad6a39a', accountTint('UPI'), onLinkUPI),
                    row(
                      s.debitCard,
                      'gf9c776e1d',
                      accountTint('Debit'),
                      onLinkDebit,
                    ),
                    row(
                      s.creditCard,
                      'gf9c776e1d',
                      accountTint('Credit'),
                      onCreditCard,
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Text(
                  'Link a UPI ID or debit card to an existing bank account to keep one balance.',
                  style: accountMuted(context, 13),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// 068 Archived accounts
// ---------------------------------------------------------------------------

class ArchivedAccountsPage extends StatefulWidget {
  const ArchivedAccountsPage({
    super.key,
    required this.archived,
    required this.active,
    required this.accountType,
    required this.money,
    required this.onArchive,
  });
  final List<AccountRow> archived;
  final AccountRow? active;
  final String Function(String) accountType;
  final String Function(int) money;
  final Future<String?> Function(AccountRow row, bool archived) onArchive;

  @override
  State<ArchivedAccountsPage> createState() => _ArchivedAccountsPageState();
}

class _ArchivedAccountsPageState extends State<ArchivedAccountsPage> {
  bool busy = false;
  String? error;

  Future<void> _set(AccountRow row, bool archived) async {
    if (busy) return;
    setState(() {
      busy = true;
      error = null;
    });
    final failure = await widget.onArchive(row, archived);
    if (!mounted) return;
    if (failure != null) {
      setState(() {
        busy = false;
        error = failure;
      });
      return;
    }
    Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    return AccountGlassPage(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 21),
            child: AccountTopBar(
              title: 'Archived accounts',
              onBack: () => Navigator.maybePop(context),
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(21, 10, 21, 24),
              children: [
                Center(
                  child: Container(
                    width: 118,
                    height: 118,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [
                          accountSkin(context).accent.withValues(alpha: .55),
                          accountSkin(context).accent.withValues(alpha: .08),
                        ],
                      ),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: .12),
                      ),
                    ),
                    child: Center(
                      child: GlassGlyph(
                        'g26e9cbccb',
                        size: 42,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  'Archive an account',
                  textAlign: TextAlign.center,
                  style: accountText(28, weight: FontWeight.w600, spacing: -1),
                ),
                const SizedBox(height: 8),
                Text(
                  'Past transactions remain in history. Restore an archived account to use it for new entries.',
                  textAlign: TextAlign.center,
                  style: accountMuted(context, 13.5),
                ),
                const SizedBox(height: 22),
                if (widget.archived.isNotEmpty)
                  AccountGroup(
                    children: [
                      for (final a in widget.archived)
                        AccountCell(
                          title: a['name'] as String,
                          subtitle:
                              '${s.archived} · ${widget.money(a['balance'] as int? ?? 0)}',
                          glyph: accountGlyph(a['kind'] as String),
                          tint: accountTint(a['kind'] as String),
                          trailing: TextButton(
                            onPressed: busy ? null : () => _set(a, false),
                            child: Text(
                              'Reactivate',
                              style: accountText(
                                12.5,
                                color: accountLink(context),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                if (widget.active != null) ...[
                  const SizedBox(height: 20),
                  AccountSectionTitle(s.activeAccounts),
                  AccountGroup(
                    children: [
                      AccountCell(
                        title: widget.active!['name'] as String,
                        subtitle: widget.accountType(
                          widget.active!['kind'] as String,
                        ),
                        glyph: accountGlyph(widget.active!['kind'] as String),
                        tint: accountTint(widget.active!['kind'] as String),
                        trailing: Text(
                          s.active,
                          style: accountText(
                            12.5,
                            color: GlassScope.of(context).positive,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
                if (error != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    error!,
                    style: accountText(
                      12.5,
                      family: 'Inter',
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (widget.active != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(21, 6, 21, 12),
              child: GlassAction(
                text: '${s.archive} ${widget.active!['name']}',
                leading: const GlassGlyph('g26e9cbccb', size: 19),
                onPressed: busy ? null : () => _set(widget.active!, true),
              ),
            ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// 070 Credit card
// ---------------------------------------------------------------------------

class CreditCardPage extends StatelessWidget {
  const CreditCardPage({
    super.key,
    required this.account,
    required this.card,
    required this.money,
    required this.hidden,
    required this.onEdit,
    required this.onStatement,
    required this.onPayments,
    required this.onPay,
  });
  final AccountRow account;
  final AccountRow card;
  final String Function(int) money;
  final bool hidden;
  final VoidCallback onEdit, onStatement, onPayments, onPay;

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    final now = DateTime.now();
    final balance = account['balance'] as int? ?? 0;
    final debt = (-balance).clamp(0, 1 << 62);
    final overpaid = balance > 0;
    final limit = card['credit_limit'] as int? ?? 0;
    final available = limit + balance;
    final used = limit <= 0 ? 0.0 : (debt / limit).clamp(0.0, 1.0);
    final cycle = card['cycle'] as int? ?? 1;
    final due = card['due'] as int? ?? 1;
    final dueDate = _nextDue(now, cycle, due);
    final generated = _latestCycle(now, cycle);
    return AccountGlassPage(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 21),
            child: AccountTopBar(
              title: s.creditCard,
              onBack: () => Navigator.maybePop(context),
              actionGlyph: 'ge34180ca8',
              actionLabel: s.edit,
              onAction: onEdit,
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(21, 4, 21, 24),
              children: [
                SizedBox(
                  height: AccountGlassTile.heightFor(
                    context,
                    MediaQuery.sizeOf(context).width - 42,
                  ),
                  child: AccountGlassTile(
                    name: account['name'] as String,
                    typeLabel: overpaid ? s.cardCredit : s.outstanding,
                    balance: money(overpaid ? balance : debt),
                    kind: 'Credit',
                    color: account['color'] as int? ?? 1,
                    holder: account['holder'] as String? ?? '',
                    lastFour: account['last_four'] as String? ?? '',
                    onTap: onEdit,
                    onMore: onPayments,
                    moreLabel: s.paymentHistory,
                  ),
                ),
                const SizedBox(height: 12),
                GlassPanel(
                  light: true,
                  radius: 23,
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              '${(used * 100).round()}% used',
                              style: accountText(14, weight: FontWeight.w600),
                            ),
                          ),
                          Text(
                            '${money(limit)} limit',
                            style: accountMuted(context, 12.5),
                          ),
                        ],
                      ),
                      const SizedBox(height: 9),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: used,
                          minHeight: 6,
                          backgroundColor: GlassScope.of(context).hairline,
                          color: used >= 1
                              ? const Color(0xFFFF7187)
                              : accountSkin(context).accent,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Divider(
                        height: 1,
                        color: GlassScope.of(context).hairline,
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: _labelValue(
                              context,
                              s.availableCredit,
                              money(available),
                            ),
                          ),
                          Container(
                            width: 1,
                            height: 43,
                            color: GlassScope.of(context).hairline,
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: _labelValue(
                              context,
                              s.dueDate,
                              DateFormat('d MMM').format(dueDate),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                AccountSectionTitle(
                  'Current statement',
                  action: 'View statement',
                  onAction: onStatement,
                ),
                AccountGroup(
                  children: [
                    AccountCell(
                      title: 'Statement balance',
                      subtitle:
                          'Generated ${DateFormat('d MMM').format(generated)}',
                      glyph: 'g07d48f577',
                      tint: const Color(0xFF8DBEFF),
                      value: money(debt),
                      onTap: onStatement,
                    ),
                    AccountCell(
                      title: s.paymentHistory,
                      glyph: 'g0cc87882c',
                      tint: const Color(0xFFBCA0FF),
                      onTap: onPayments,
                    ),
                  ],
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(21, 6, 21, 12),
            child: GlassAction(
              text: s.payBill,
              leading: const GlassGlyph('gf9c776e1d', size: 20),
              onPressed: debt > 0 ? onPay : null,
            ),
          ),
        ],
      ),
    );
  }

  Widget _labelValue(BuildContext context, String label, String value) =>
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: accountMuted(context, 12)),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              maxLines: 1,
              style: accountText(19, weight: FontWeight.w600, spacing: -.4),
            ),
          ),
        ],
      );
}

DateTime _latestCycle(DateTime now, int cycle) {
  final day = math.min(cycle, DateUtils.getDaysInMonth(now.year, now.month));
  var value = DateTime(now.year, now.month, day);
  if (value.isAfter(now)) {
    final previous = DateTime(now.year, now.month - 1);
    value = DateTime(
      previous.year,
      previous.month,
      math.min(cycle, DateUtils.getDaysInMonth(previous.year, previous.month)),
    );
  }
  return value;
}

DateTime _nextDue(DateTime now, int cycle, int due) {
  final cycleDate = _latestCycle(now, cycle);
  var value = DateTime(
    cycleDate.year,
    cycleDate.month,
    math.min(due, DateUtils.getDaysInMonth(cycleDate.year, cycleDate.month)),
  );
  if (!value.isAfter(cycleDate) || value.isBefore(now)) {
    final next = DateTime(cycleDate.year, cycleDate.month + 1);
    value = DateTime(
      next.year,
      next.month,
      math.min(due, DateUtils.getDaysInMonth(next.year, next.month)),
    );
  }
  return value;
}

// ---------------------------------------------------------------------------
// 072 Statement
// ---------------------------------------------------------------------------

class CardStatementPage extends StatefulWidget {
  const CardStatementPage({
    super.key,
    required this.db,
    required this.account,
    required this.card,
    required this.money,
    required this.hidden,
    required this.category,
    required this.onPay,
  });
  final Ledger db;
  final AccountRow account, card;
  final String Function(int) money;
  final bool hidden;
  final String Function(String) category;
  final VoidCallback onPay;

  @override
  State<CardStatementPage> createState() => _CardStatementPageState();
}

class _CardStatementPageState extends State<CardStatementPage> {
  int offset = 0;
  bool loading = true;
  String? error;
  int closing = 0;
  List<AccountRow> purchases = [];
  late DateTime start, end, due;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      loading = true;
      error = null;
    });
    final cycle = widget.card['cycle'] as int? ?? 1;
    final dueDay = widget.card['due'] as int? ?? 1;
    final latest = _latestCycle(DateTime.now(), cycle);
    final shift = DateTime(latest.year, latest.month - offset);
    end = DateTime(
      shift.year,
      shift.month,
      math.min(cycle, DateUtils.getDaysInMonth(shift.year, shift.month)),
    );
    final previous = DateTime(end.year, end.month - 1);
    start = DateTime(
      previous.year,
      previous.month,
      math.min(cycle, DateUtils.getDaysInMonth(previous.year, previous.month)) +
          1,
    );
    final exclusive = DateTime(end.year, end.month, end.day + 1);
    due = DateTime(
      end.year,
      end.month + (dueDay <= cycle ? 1 : 0),
      math.min(dueDay, 31),
    );
    try {
      final id = widget.account['id'] as int;
      final balance = await widget.db.query(
        'SELECT COALESCE(SUM(l.delta),0) bal FROM entries l JOIN events e ON e.id=l.event WHERE l.account=? AND e.stamp<?',
        [id, exclusive.millisecondsSinceEpoch],
      );
      final rows = await widget.db.history(
        account: id,
        start: start,
        end: exclusive,
        limit: 300,
      );
      if (!mounted) return;
      setState(() {
        closing = -(balance.first['bal'] as int);
        purchases = rows.where((r) => r['kind'] == 'expense').toList();
        loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        loading = false;
        error = AppLocalizations.of(context).failed;
      });
    }
  }

  void _shift(int delta) {
    if (offset + delta < 0) return;
    setState(() => offset += delta);
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    final period =
        '${DateFormat('d MMM').format(start)} – ${DateFormat('d MMM').format(end)}';
    return AccountGlassPage(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 21),
            child: AccountTopBar(
              title: 'Statement',
              onBack: () => Navigator.maybePop(context),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(21, 8, 21, 8),
            child: Row(
              children: [
                AccountTopBar.circle(
                  glyph: 'g7bd42deba',
                  label: s.lastMonth,
                  size: 35,
                  onTap: () => _shift(1),
                ),
                Expanded(
                  child: Text(
                    period,
                    textAlign: TextAlign.center,
                    style: accountText(15, weight: FontWeight.w600),
                  ),
                ),
                Transform.rotate(
                  angle: math.pi,
                  child: AccountTopBar.circle(
                    glyph: 'g7bd42deba',
                    label: s.nextMonth,
                    size: 35,
                    onTap: offset == 0 ? null : () => _shift(-1),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(21, 4, 21, 24),
              children: [
                GlassPanel(
                  light: true,
                  radius: 23,
                  padding: const EdgeInsets.fromLTRB(18, 16, 18, 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Statement balance',
                        style: accountMuted(context, 12.5),
                      ),
                      const SizedBox(height: 6),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          widget.money(closing),
                          maxLines: 1,
                          style: accountText(
                            37,
                            weight: FontWeight.w600,
                            spacing: -1.9,
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Divider(
                        height: 1,
                        color: GlassScope.of(context).hairline,
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: _smallMetric(
                              context,
                              'Due by',
                              DateFormat('d MMM').format(due),
                            ),
                          ),
                          Container(
                            width: 1,
                            height: 37,
                            color: GlassScope.of(context).hairline,
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: _smallMetric(
                              context,
                              'Last four',
                              '${widget.account['last_four'] ?? ''}',
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                AccountSectionTitle(
                  'Purchases',
                  action: '${purchases.length} ${s.transactions}',
                ),
                if (loading)
                  const Padding(
                    padding: EdgeInsets.all(26),
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (error != null)
                  GlassPanel(
                    light: true,
                    radius: 23,
                    padding: const EdgeInsets.all(18),
                    child: Text(error!, textAlign: TextAlign.center),
                  )
                else if (purchases.isEmpty)
                  GlassPanel(
                    light: true,
                    radius: 23,
                    padding: const EdgeInsets.all(18),
                    child: Text(
                      s.noTransactionsInPeriod,
                      textAlign: TextAlign.center,
                      style: accountMuted(context, 13),
                    ),
                  )
                else
                  AccountGroup(
                    children: [
                      for (final p in purchases)
                        AccountCell(
                          title: widget.category(
                            p['title'] as String? ?? s.expense,
                          ),
                          subtitle: DateFormat('d MMM').format(
                            DateTime.fromMillisecondsSinceEpoch(
                              p['stamp'] as int,
                            ),
                          ),
                          glyph: 'g05f3c3574',
                          tint: const Color(0xFFF7C47C),
                          value: widget.money(p['amount'] as int? ?? 0),
                          onTap: null,
                        ),
                    ],
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(21, 6, 21, 12),
            child: GlassAction(
              text: 'Record payment',
              leading: const GlassGlyph('gf9c776e1d', size: 20),
              onPressed: widget.onPay,
            ),
          ),
        ],
      ),
    );
  }

  Widget _smallMetric(BuildContext context, String label, String value) =>
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: accountMuted(context, 12)),
          const SizedBox(height: 5),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: accountText(17, weight: FontWeight.w600),
          ),
        ],
      );
}

// ---------------------------------------------------------------------------
// 073 Pay card bill
// ---------------------------------------------------------------------------

class PayCardBillPage extends StatefulWidget {
  const PayCardBillPage({
    super.key,
    required this.db,
    required this.account,
    required this.accounts,
    required this.money,
    required this.hidden,
  });
  final Ledger db;
  final AccountRow account;
  final List<AccountRow> accounts;
  final String Function(int) money;
  final bool hidden;

  @override
  State<PayCardBillPage> createState() => _PayCardBillPageState();
}

class _PayCardBillPageState extends State<PayCardBillPage> {
  late final TextEditingController amount;
  int? source;
  DateTime date = DateTime.now();
  bool busy = false;
  String? error;

  int get debt => (-(widget.account['balance'] as int? ?? 0)).clamp(0, 1 << 62);

  List<AccountRow> get sources {
    final owner = widget.account['bank_id'] ?? widget.account['id'];
    return widget.accounts
        .where(
          (a) =>
              a['archived'] == 0 &&
              a['kind'] != 'Credit' &&
              (a['bank_id'] ?? a['id']) != owner,
        )
        .toList();
  }

  @override
  void initState() {
    super.initState();
    amount = TextEditingController(
      text: widget.hidden ? '' : rupees(debt).replaceAll(RegExp('[₹,]'), ''),
    );
    source = sources.firstOrNull?['id'] as int?;
  }

  @override
  void dispose() {
    amount.dispose();
    super.dispose();
  }

  int? get _entered {
    try {
      return parsePaise(amount.text.replaceAll(',', ''));
    } on FormatException {
      return null;
    }
  }

  Future<void> _save() async {
    if (busy) return;
    final value = _entered;
    if (source == null || value == null || value < 1 || value > debt) {
      setState(() => error = AppLocalizations.of(context).enterValidAmount);
      return;
    }
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await widget.db.post(
        'transfer',
        value,
        source!,
        destination: widget.account['id'] as int,
        date: date,
      );
      if (mounted) Navigator.pop(context, true);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        busy = false;
        error = AppLocalizations.of(context).failed;
      });
    }
  }

  Future<void> _pickSource() async {
    final picked = await showModalBottomSheet<int>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => GlassScope(
        skin: accountSkin(context),
        brightness: Theme.of(ctx).brightness,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
          child: SafeArea(
            top: false,
            child: GlassPanel(
              light: true,
              radius: 23,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 3),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (final a in sources)
                    AccountCell(
                      title: a['name'] as String,
                      subtitle: widget.money(a['balance'] as int? ?? 0),
                      glyph: accountGlyph(a['kind'] as String),
                      tint: accountTint(a['kind'] as String),
                      trailing: a['id'] == source
                          ? GlassGlyph(
                              'g832266c79',
                              size: 16,
                              color: accountLink(context),
                            )
                          : null,
                      onTap: () {
                        setState(() => source = a['id'] as int);
                        Navigator.pop(ctx);
                      },
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    if (picked != null) setState(() => source = picked);
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: date,
      firstDate: DateTime(2000),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null) setState(() => date = picked);
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    final selected = sources.where((a) => a['id'] == source).firstOrNull;
    final entered = _entered ?? 0;
    final after = (debt - entered).clamp(0, 1 << 62);
    return AccountGlassPage(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 21),
            child: AccountTopBar(
              title: 'Pay card bill',
              onBack: () => Navigator.maybePop(context),
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(21, 12, 21, 24),
              children: [
                Center(
                  child: Text(
                    'Payment amount',
                    style: accountMuted(context, 14),
                  ),
                ),
                const SizedBox(height: 4),
                Center(
                  child: SizedBox(
                    width: 280,
                    child: TextField(
                      controller: amount,
                      enabled: !busy,
                      textAlign: TextAlign.center,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      onChanged: (_) => setState(() => error = null),
                      style: accountText(
                        46,
                        weight: FontWeight.w600,
                        spacing: -2,
                      ),
                      decoration: InputDecoration(
                        prefixText: '₹ ',
                        prefixStyle: accountText(
                          30,
                          family: 'Inter',
                          color: accountMutedColor(context),
                        ),
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        filled: false,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                GlassPanel(
                  light: true,
                  radius: 23,
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 46,
                            height: 46,
                            decoration: BoxDecoration(
                              color: accountTint('Credit')
                                  .withValues(alpha: .1),
                              borderRadius: BorderRadius.circular(15),
                            ),
                            child: Center(
                              child: GlassGlyph(
                                'gf9c776e1d',
                                size: 24,
                                color: accountTint('Credit'),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  widget.account['name'] as String,
                                  style: accountText(
                                    15,
                                    weight: FontWeight.w600,
                                  ),
                                ),
                                Text(
                                  '•••• ${widget.account['last_four'] ?? ''}',
                                  style: accountMuted(context, 12.5),
                                ),
                              ],
                            ),
                          ),
                          if (!widget.hidden)
                            GestureDetector(
                              onTap: busy
                                  ? null
                                  : () {
                                      amount.text = rupees(debt)
                                          .replaceAll(RegExp('[₹,]'), '');
                                      setState(() {});
                                    },
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  color: accountSkin(context).accent
                                      .withValues(alpha: .18),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(
                                  'Full amount',
                                  style: accountText(
                                    11.5,
                                    color: accountLink(context),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Divider(
                        height: 1,
                        color: GlassScope.of(context).hairline,
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: _pair(
                              context,
                              s.outstanding,
                              widget.money(debt),
                            ),
                          ),
                          Container(
                            width: 1,
                            height: 40,
                            color: GlassScope.of(context).hairline,
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: _pair(
                              context,
                              'After payment',
                              widget.money(after),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                AccountSectionTitle('Payment details'),
                AccountGroup(
                  children: [
                    AccountCell(
                      title: s.fromAccount,
                      subtitle: selected == null
                          ? s.chooseAccount
                          : '${widget.money(selected['balance'] as int? ?? 0)} available',
                      glyph: selected == null
                          ? 'gaebcabc89'
                          : accountGlyph(selected['kind'] as String),
                      tint: selected == null
                          ? accountMutedColor(context)
                          : accountTint(selected['kind'] as String),
                      value: selected?['name'] as String?,
                      onTap: sources.isEmpty ? null : _pickSource,
                    ),
                    AccountCell(
                      title: s.loanPaymentDate,
                      glyph: 'g6268583ae',
                      tint: const Color(0xFFFF8797),
                      value: DateFormat('d MMM').format(date),
                      onTap: _pickDate,
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  'Record the payment after paying your card issuer.',
                  style: accountMuted(context, 13),
                ),
                if (error != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    error!,
                    style: accountText(
                      12.5,
                      family: 'Inter',
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ],
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(21, 6, 21, 12),
            child: GlassAction(
              text: 'Record payment',
              leading: const GlassGlyph('g34fcf2b4f', size: 20),
              busy: busy,
              onPressed: debt > 0 ? _save : null,
            ),
          ),
        ],
      ),
    );
  }

  Widget _pair(BuildContext context, String label, String value) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(label, style: accountMuted(context, 12)),
      const SizedBox(height: 5),
      Text(
        value,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: accountText(17, weight: FontWeight.w600, spacing: -.3),
      ),
    ],
  );
}

// ---------------------------------------------------------------------------
// 074 Card payments
// ---------------------------------------------------------------------------

class CardPaymentsPage extends StatefulWidget {
  const CardPaymentsPage({
    super.key,
    required this.db,
    required this.account,
    required this.money,
    required this.hidden,
    required this.onStatement,
  });
  final Ledger db;
  final AccountRow account;
  final String Function(int) money;
  final bool hidden;
  final VoidCallback onStatement;

  @override
  State<CardPaymentsPage> createState() => _CardPaymentsPageState();
}

class _CardPaymentsPageState extends State<CardPaymentsPage> {
  bool loading = true;
  String? error;
  List<AccountRow> payments = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final id = widget.account['id'] as int;
      final rows = await widget.db.history(
        account: id,
        kind: 'transfer',
        limit: 80,
      );
      if (!mounted) return;
      setState(() {
        payments = rows.where((r) => r['destination'] == id).toList();
        loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        loading = false;
        error = AppLocalizations.of(context).failed;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    final first = payments.firstOrNull;
    return AccountGlassPage(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 21),
            child: AccountTopBar(
              title: 'Card payments',
              onBack: () => Navigator.maybePop(context),
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(21, 4, 21, 24),
              children: [
                GlassPanel(
                  light: true,
                  radius: 23,
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                  child: Column(
                    children: [
                      AccountCell(
                        title: widget.account['name'] as String,
                        subtitle: '•••• ${widget.account['last_four'] ?? ''}',
                        glyph: 'gf9c776e1d',
                        tint: accountTint('Credit'),
                      ),
                      Divider(
                        height: 1,
                        color: GlassScope.of(context).hairline,
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: _pair(
                              context,
                              'Last payment',
                              first == null
                                  ? '—'
                                  : widget.money(first['amount'] as int? ?? 0),
                            ),
                          ),
                          Container(
                            width: 1,
                            height: 40,
                            color: GlassScope.of(context).hairline,
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: _pair(
                              context,
                              'Date',
                              first == null
                                  ? '—'
                                  : DateFormat('d MMM').format(
                                      DateTime.fromMillisecondsSinceEpoch(
                                        first['stamp'] as int,
                                      ),
                                    ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                AccountSectionTitle(s.paymentHistory),
                if (loading)
                  const Padding(
                    padding: EdgeInsets.all(26),
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (error != null)
                  Text(error!, style: accountMuted(context, 13))
                else if (payments.isEmpty)
                  GlassPanel(
                    light: true,
                    radius: 23,
                    padding: const EdgeInsets.all(18),
                    child: Text(
                      s.noTransactionsInPeriod,
                      textAlign: TextAlign.center,
                      style: accountMuted(context, 13),
                    ),
                  )
                else
                  AccountGroup(
                    children: [
                      for (final p in payments)
                        AccountCell(
                          title: DateFormat('d MMM yyyy').format(
                            DateTime.fromMillisecondsSinceEpoch(
                              p['stamp'] as int,
                            ),
                          ),
                          subtitle: p['account'] as String? ?? '',
                          glyph: 'g832266c79',
                          tint: const Color(0xFF80CEC4),
                          value: widget.money(p['amount'] as int? ?? 0),
                        ),
                    ],
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(21, 6, 21, 12),
            child: GlassAction(
              text: 'View statement',
              leading: const GlassGlyph('g07d48f577', size: 20),
              onPressed: widget.onStatement,
            ),
          ),
        ],
      ),
    );
  }

  Widget _pair(BuildContext context, String label, String value) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(label, style: accountMuted(context, 12)),
      const SizedBox(height: 5),
      Text(
        value,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: accountText(17, weight: FontWeight.w600),
      ),
    ],
  );
}
