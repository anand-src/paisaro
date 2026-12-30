import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../l10n/app_localizations.dart';
import 'design.dart';
import 'group_appearance.dart';

class CategorySelection extends StatelessWidget {
  const CategorySelection({
    super.key,
    required this.rows,
    required this.selected,
    required this.name,
    required this.onSelected,
    required this.onAdd,
  });
  final List<Map<String, dynamic>> rows;
  final int? selected;
  final String Function(String) name;
  final ValueChanged<int>? onSelected;
  final VoidCallback? onAdd;

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final scaler = MediaQuery.textScalerOf(context);
    const style = TextStyle(fontSize: 12, height: 1.15);
    return LayoutBuilder(
      builder: (context, box) {
        double textWidth(String value) {
          final painter = TextPainter(
            text: TextSpan(text: value, style: style),
            textDirection: Directionality.of(context),
            textScaler: scaler,
          )..layout();
          final width = painter.width;
          painter.dispose();
          return width;
        }

        final titles = rows.map((r) => name(r['name'] as String)).toList();
        final longest = titles.isEmpty
            ? 0.0
            : titles.map(textWidth).reduce(math.max);
        // Longest single word: when a label cannot fit on one line it should
        // still break at a space instead of inside a word.
        final longestWord = titles.isEmpty
            ? 0.0
            : titles
                  .expand((t) => t.split(RegExp(r'\s+')))
                  .map(textWidth)
                  .fold<double>(0, math.max);

        double labelWidth(int columns) =>
            (box.maxWidth - (columns - 1) * 8) / columns - 26;

        // Largest column count whose cells still fit the longest label.
        var columns = 5;
        while (columns > 1 && labelWidth(columns) < longest) {
          columns--;
        }
        final singleLine = labelWidth(columns) >= longest;
        final wordsFit = labelWidth(columns) >= longestWord;
        // At two columns even one word does not fit: use a full-width list.
        final asList = !wordsFit && columns <= 2;
        final maxLines = singleLine ? 1 : (wordsFit ? 2 : 3);
        final width = asList
            ? box.maxWidth
            : (box.maxWidth - (columns - 1) * 8) / columns;
        final chipHeight = 34 + scaler.scale(12) * 1.15 * maxLines;

        Widget label(Widget icon, String title, bool checked) => SizedBox(
          width: asList ? null : (width - 26).clamp(1, double.infinity),
          height: chipHeight,
          child: Stack(
            children: [
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  icon,
                  const SizedBox(height: 6),
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    maxLines: maxLines,
                    overflow: TextOverflow.ellipsis,
                    style: style,
                  ),
                ],
              ),
              if (checked)
                Positioned(
                  top: 0,
                  right: 0,
                  child: Icon(
                    Icons.check_circle,
                    size: 15,
                    color: scheme.primary,
                  ),
                ),
            ],
          ),
        );
        Widget chip(Map<String, dynamic> row) => Tooltip(
          message: name(row['name']),
          child: ChoiceChip(
            showCheckmark: false,
            selected: selected == row['id'],
            side: BorderSide(
              color: selected == row['id']
                  ? scheme.primary
                  : scheme.outlineVariant,
              width: selected == row['id'] ? 2 : 1,
            ),
            labelPadding: const EdgeInsets.symmetric(vertical: 7),
            label: label(
              GroupGlyph(
                artwork: row['artwork'],
                icon: row['symbol'] == null
                    ? categoryIconFor(
                        row['name'],
                        row['icon'] as int? ?? 0,
                        scheme,
                      )
                    : labelIcons[(row['symbol'] as int).clamp(
                        0,
                        labelIcons.length - 1,
                      )],
                color: row['tint'] == null
                    ? Brand.categoryPalette[(row['color'] as int? ?? 0).clamp(
                        0,
                        4,
                      )]
                    : Color(row['tint']),
                size: 23,
              ),
              name(row['name']),
              selected == row['id'],
            ),
            onSelected: onSelected == null
                ? null
                : (_) {
                    HapticFeedback.selectionClick();
                    onSelected!(row['id']);
                  },
          ),
        );
        final add = ActionChip(
          side: BorderSide(color: scheme.primary),
          backgroundColor: scheme.secondaryContainer,
          labelPadding: const EdgeInsets.symmetric(vertical: 7),
          label: label(
            Icon(Icons.add, size: 23, color: scheme.primary),
            s.addCategory,
            false,
          ),
          onPressed: onAdd,
        );
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(s.category, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            if (asList)
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final row in rows)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: chip(row),
                    ),
                  add,
                ],
              )
            else
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final row in rows)
                    SizedBox(width: width, child: chip(row)),
                  SizedBox(width: width, child: add),
                ],
              ),
          ],
        );
      },
    );
  }
}
