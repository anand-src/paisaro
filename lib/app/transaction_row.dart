import 'package:flutter/material.dart';

import '../core/money.dart';
import 'design.dart';

/// Compact finance row shared by Search and full Transactions. Other modules
/// retain their existing cards; no ledger semantics are inferred from colors.
class TransactionRow extends StatelessWidget {
  const TransactionRow({
    super.key,
    required this.row,
    required this.hidden,
    required this.categoryName,
    required this.eventType,
    required this.onTap,
    this.amountOverride,
    this.preferCategory = false,
  });
  final Map<String, dynamic> row;
  final bool hidden;
  final String Function(String) categoryName, eventType;
  final VoidCallback onTap;
  final String? amountOverride;
  final bool preferCategory;

  @override
  Widget build(BuildContext context) {
    final c = Brand.colors(context);
    final kind = row['kind'] as String;
    final category = categoryName(row['title'] as String? ?? eventType(kind));
    final note = (row['note'] as String? ?? '').trim();
    final accountText =
        '${row['account']}${kind == 'transfer' && row['target'] != null ? ' → ${row['target']}' : ''}';
    // Reference identity (Home groups and full Transactions): bold category
    // on top, account/method · note below. A missing category title promotes
    // the note, and a note is never repeated twice. Search keeps its
    // note-first identity unchanged.
    final String name;
    final String subtitle;
    if (preferCategory) {
      name = category.trim().isNotEmpty
          ? category
          : (note.isNotEmpty ? note : eventType(kind));
      subtitle = [
        accountText,
        if (note.isNotEmpty && note != name) note,
      ].join(' · ');
    } else {
      name = note.isEmpty ? category : note;
      subtitle = '$category · $accountText';
    }
    final stamp = DateTime.fromMillisecondsSinceEpoch(row['stamp'] as int);
    final local = MaterialLocalizations.of(context);
    final shortDate = local.formatShortDate(stamp);
    final time = local.formatTimeOfDay(TimeOfDay.fromDateTime(stamp));
    final dark = Theme.of(context).brightness == Brightness.dark;
    final date = '$shortDate\n$time';
    final raw = rupees(row['amount'] as int);
    final amount = hidden
        ? '••••'
        : amountOverride ??
              '${kind == 'income' || kind == 'adjustment_up'
                  ? '+'
                  : kind == 'expense' || kind == 'adjustment_down'
                  ? '−'
                  : ''}$raw';
    // Grouped lists colour-code the sign (income green, expense red,
    // transfers neutral); Search keeps its previous monochrome amounts.
    final color = !preferCategory
        ? (kind == 'income'
              ? c.income
              : Theme.of(context).colorScheme.onSurface)
        : (kind == 'income' || kind == 'adjustment_up')
        ? c.income
        : (kind == 'expense' || kind == 'adjustment_down')
        ? c.expense
        : Theme.of(context).colorScheme.onSurface;
    final tags = row['label_names'] as String? ?? '';
    final textTheme = Theme.of(context).textTheme;
    final amountStyle = textTheme.titleMedium!.copyWith(
      color: color,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    Widget identity() => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          name,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 3),
        Row(
          children: [
            Icon(
              AccountCardView.icons[(row['account_icon'] as int? ?? 0).clamp(
                0,
                4,
              )],
              size: 12,
              color: c.muted,
            ),
            const SizedBox(width: 4),
            Expanded(
              child: Text(
                subtitle,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: textTheme.labelMedium?.copyWith(
                  color: c.muted,
                  fontWeight: FontWeight.w400,
                ),
              ),
            ),
          ],
        ),
        if (tags.isNotEmpty && !preferCategory)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Row(
              children: [
                Icon(Icons.label_outline, size: 12, color: c.muted),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    tags,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.labelSmall?.copyWith(
                      color: c.muted,
                      fontWeight: FontWeight.w400,
                      letterSpacing: 0,
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
    // Grouped rows show the signed amount only; the precise date/time stays
    // in the details opened by the tap.
    Widget financial() => Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        MoneyText(amount, style: amountStyle, align: TextAlign.right),
        if (!preferCategory) ...[
          const SizedBox(height: 3),
          Text(
            date,
            style: textTheme.labelMedium?.copyWith(
              color: c.muted,
              fontWeight: FontWeight.w400,
            ),
          ),
        ],
      ],
    );
    return Semantics(
      container: true,
      excludeSemantics: true,
      onTap: onTap,
      button: true,
      label:
          '$name, $subtitle, $amount, $shortDate $time${tags.isEmpty ? '' : ', $tags'}',
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: LayoutBuilder(
            builder: (context, box) {
              final painter = TextPainter(
                text: TextSpan(text: amount, style: amountStyle),
                textDirection: Directionality.of(context),
                textScaler: MediaQuery.textScalerOf(context),
              )..layout();
              final stack =
                  MediaQuery.textScalerOf(context).scale(15) > 22 ||
                  painter.width > box.maxWidth * .45;
              painter.dispose();
              final icon = CategoryGlyph(
                row['title'] as String? ?? 'Transfer',
                size: 40,
                artwork: row['category_artwork'] as String?,
                symbol: row['category_symbol'] as int?,
                tintOverride: row['category_tint'] is int
                    ? Color(row['category_tint'])
                    : row['category_color'] is int
                    ? Brand.categoryPalette[(row['category_color'] as int)
                          .clamp(0, 4)]
                    : null,
                iconOverride: row['category_icon'] is int
                    ? categoryIconFor(
                        row['title'] as String,
                        row['category_icon'] as int,
                        Theme.of(context).colorScheme,
                      )
                    : null,
              );
              final shownIcon = Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: dark
                      ? Colors.white.withValues(alpha: .06)
                      : Colors.black.withValues(alpha: .04),
                  border: Border.all(
                    color: dark ? Colors.white12 : Colors.black12,
                  ),
                ),
                child: Center(child: icon),
              );
              if (stack) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        shownIcon,
                        const SizedBox(width: 10),
                        Expanded(child: identity()),
                      ],
                    ),
                    const SizedBox(height: 8),
                    financial(),
                  ],
                );
              }
              return Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  shownIcon,
                  const SizedBox(width: 10),
                  Expanded(child: identity()),
                  const SizedBox(width: 12),
                  financial(),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
