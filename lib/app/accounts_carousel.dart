import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import 'design.dart';

/// Accounts-only presentation. Native PageView owns drag tracking and snapping;
/// the ledger selection is committed only after scrolling settles.
class AccountsCarousel extends StatelessWidget {
  const AccountsCarousel({
    super.key,
    required this.controller,
    required this.accounts,
    required this.index,
    required this.onSelected,
    required this.total,
    required this.money,
    required this.typeLabel,
    required this.chart,
    required this.onManage,
    required this.hidden,
    required this.onVisibility,
  });

  final PageController controller;
  final List<Map<String, dynamic>> accounts;
  final int index, total;
  final bool hidden;
  final String Function(int) money;
  final String Function(String) typeLabel;
  final ValueChanged<int> onSelected;
  final ValueChanged<Map<String, dynamic>> onManage;
  final VoidCallback onVisibility;
  final Widget chart;

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    final count = accounts.length;
    void go(int page) {
      if (!controller.hasClients) return;
      if (MediaQuery.disableAnimationsOf(context)) {
        controller.jumpToPage(page);
        onSelected(page);
      } else {
        controller.animateToPage(
          page,
          duration: const Duration(milliseconds: 260),
          curve: Curves.easeOutCubic,
        );
      }
    }

    // At most seven 44dp touch targets, even with hundreds of accounts.
    final start = (index - 3).clamp(0, math.max(0, count - 7)).toInt();
    final end = math.min(count, start + 7);
    return Column(
      children: [
        LayoutBuilder(
          builder: (context, box) {
            final width = box.maxWidth * controller.viewportFraction - 12;
            final height = AccountCarouselCard.heightFor(context, width);
            return SizedBox(
              height: height,
              child: NotificationListener<ScrollEndNotification>(
                onNotification: (notice) {
                  if (notice.depth == 0 && controller.hasClients) {
                    onSelected(
                      (controller.page ?? index.toDouble()).round().clamp(
                        0,
                        count - 1,
                      ),
                    );
                  }
                  return false;
                },
                child: PageView.builder(
                  key: const ValueKey('accounts-carousel'),
                  controller: controller,
                  itemCount: count,
                  itemBuilder: (context, page) {
                    final account = accounts[page];
                    final name = account['name'] as String;
                    final kind = account['kind'] as String;
                    return Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      child: AccountCarouselCard(
                        key: ValueKey('account-card-${account['id']}'),
                        name: name,
                        subtitle: account['archived'] == 1
                            ? s.archived
                            : typeLabel(kind),
                        balanceLabel: kind == 'Credit'
                            ? s.outstanding
                            : account['bank_id'] != null
                            ? s.sharedBankBalance
                            : s.totalBalance,
                        balance: money(
                          kind == 'Credit'
                              ? (-(account['balance'] as int)).clamp(0, 1 << 62)
                              : account['balance'] as int,
                        ),
                        color: account['color'] as int?,
                        icon: AccountCardView
                            .icons[(account['icon'] as int).clamp(0, 4)],
                        holder: account['holder'] as String? ?? '',
                        lastFour: account['last_four'] as String? ?? '',
                        chart: page == index ? chart : null,
                        pageLabel: s.accountPageLabel(name, page + 1, count),
                        preferred: account['preferred'] == 1,
                        onManage: () => onManage(account),
                        hidden: hidden,
                        onVisibility: onVisibility,
                      ),
                    );
                  },
                ),
              ),
            );
          },
        ),
        SizedBox(
          height: 44,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var page = start; page < end; page++)
                Semantics(
                  selected: page == index,
                  button: true,
                  label: s.accountPageLabel(
                    accounts[page]['name'] as String,
                    page + 1,
                    count,
                  ),
                  child: InkWell(
                    key: ValueKey('account-page-${accounts[page]['id']}'),
                    onTap: () => go(page),
                    borderRadius: BorderRadius.circular(20),
                    child: SizedBox(
                      width: 44,
                      height: 44,
                      child: Center(
                        child: AnimatedContainer(
                          duration: Brand.motion(context, Brand.fast),
                          width: page == index ? 18 : 6,
                          height: 6,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(3),
                            color: page == index
                                ? Theme.of(context).colorScheme.primary
                                : Brand.colors(context).border,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class AccountCarouselCard extends StatelessWidget {
  const AccountCarouselCard({
    super.key,
    required this.name,
    required this.subtitle,
    required this.balance,
    required this.balanceLabel,
    required this.icon,
    required this.pageLabel,
    required this.hidden,
    required this.onVisibility,
    this.color,
    this.chart,
    this.onManage,
    this.holder = '',
    this.lastFour = '',
    this.preferred = false,
  });
  final String name,
      subtitle,
      balance,
      balanceLabel,
      holder,
      lastFour,
      pageLabel;
  final int? color;
  final IconData icon;
  final Widget? chart;
  final VoidCallback? onManage;
  final VoidCallback onVisibility;
  final bool hidden, preferred;

  static double heightFor(BuildContext context, double width) =>
      math.max(184, width / 1.8) +
      (MediaQuery.textScalerOf(context).scale(14) - 14).clamp(0, 42) * 11;

  static const overviewColors = [Color(0xFF352285), Color(0xFF7350F5)];
  static const gradients = [
    [Color(0xFF145C39), Color(0xFF083E29)],
    [Color(0xFF244F92), Color(0xFF0C2348)],
    [Color(0xFF4A1F33), Color(0xFF7A3959)],
    [Color(0xFF4B3416), Color(0xFF785225)],
    [Color(0xFF2A2747), Color(0xFF46436D)],
  ];

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    final colors = color == null
        ? overviewColors
        : gradients[color!.clamp(0, 4)];
    return Semantics(
      container: true,
      label: pageLabel,
      child: Material(
        color: Colors.transparent,
        child: Ink(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: colors,
            ),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: Colors.white.withValues(alpha: .14)),
          ),
          child: InkWell(
            onTap: onManage,
            borderRadius: BorderRadius.circular(22),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: .16),
                          borderRadius: BorderRadius.circular(9),
                        ),
                        child: Icon(icon, color: Colors.white, size: 20),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              name,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 17,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Text(
                              subtitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white70,
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (preferred)
                        const Padding(
                          padding: EdgeInsets.only(top: 8),
                          child: Icon(
                            Icons.star_rounded,
                            color: Colors.white70,
                            size: 14,
                          ),
                        ),
                      SizedBox(
                        width: 32,
                        height: 32,
                        child: IconButton(
                          padding: EdgeInsets.zero,
                          tooltip: onManage == null
                              ? s.toggleAmounts
                              : s.manageAccount,
                          onPressed: onManage ?? onVisibility,
                          icon: Icon(
                            onManage == null
                                ? hidden
                                      ? Icons.visibility_off_outlined
                                      : Icons.visibility_outlined
                                : Icons.more_vert,
                            color: Colors.white,
                            size: 20,
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (holder.isNotEmpty || lastFour.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text(
                        [
                          if (holder.isNotEmpty) holder,
                          if (lastFour.isNotEmpty) '•••• $lastFour',
                        ].join(' · '),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 11,
                        ),
                      ),
                    ),
                  Expanded(
                    child: chart == null
                        ? const SizedBox.shrink()
                        : LayoutBuilder(
                            builder: (context, box) => Center(
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: SizedBox(
                                  width: box.maxWidth,
                                  height: 28,
                                  child: chart,
                                ),
                              ),
                            ),
                          ),
                  ),
                  Text(
                    balanceLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.white70, fontSize: 11),
                  ),
                  const SizedBox(height: 2),
                  OneLineAccountMoney(
                    balance,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 28,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Never splits a minus sign, grouping, or decimal fraction across lines.
class OneLineAccountMoney extends StatelessWidget {
  const OneLineAccountMoney(this.value, {super.key, required this.style});
  final String value;
  final TextStyle style;
  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.centerLeft,
    child: FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerLeft,
      child: MoneyText(value, maxLines: 1, style: style),
    ),
  );
}
