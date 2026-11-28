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
  });
  final Map<String, dynamic> row;
  final bool hidden;
  final String Function(String) categoryName, eventType;
  final VoidCallback onTap;
  final String? amountOverride;

  @override
  Widget build(BuildContext context) {
    final c = Brand.colors(context);
    final kind = row['kind'] as String;
    final category = categoryName(row['title'] as String? ?? eventType(kind));
    final note = (row['note'] as String? ?? '').trim();
    final name = note.isEmpty ? category : note;
    final stamp = DateTime.fromMillisecondsSinceEpoch(row['stamp'] as int);
    final date =
        '${MaterialLocalizations.of(context).formatShortDate(stamp)}\n${MaterialLocalizations.of(context).formatTimeOfDay(TimeOfDay.fromDateTime(stamp))}';
    final raw = rupees(row['amount'] as int);
    final amount = hidden
        ? '••••'
        : amountOverride ??
              '${kind == 'income' || kind == 'adjustment_up'
                  ? '+'
                  : kind == 'expense' || kind == 'adjustment_down'
                  ? '−'
                  : ''}$raw';
    final color = kind == 'income'
        ? c.income
        : kind == 'expense'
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
          maxLines: 1,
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
                '$category · ${row['account']}${kind == 'transfer' && row['target'] != null ? ' → ${row['target']}' : ''}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textTheme.labelMedium?.copyWith(
                  color: c.muted,
                  fontWeight: FontWeight.w400,
                ),
              ),
            ),
          ],
        ),
        if (tags.isNotEmpty)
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
    Widget financial() => Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        MoneyText(amount, style: amountStyle, align: TextAlign.right),
        const SizedBox(height: 3),
        Text(
          date,
          style: textTheme.labelMedium?.copyWith(
            color: c.muted,
            fontWeight: FontWeight.w400,
          ),
        ),
      ],
    );
    return Semantics(
      container: true,
      excludeSemantics: true,
      onTap: onTap,
      button: true,
      label:
          '$name, $category, ${row['account']}${kind == 'transfer' && row['target'] != null ? ' → ${row['target']}' : ''}, $amount, $date${tags.isEmpty ? '' : ', $tags'}',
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
                tintOverride: row['category_color'] is int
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
              if (stack) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        icon,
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
                  icon,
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
