import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paisaro/app/design.dart';

void main() {
  test(
    'measure foreground contrast for both themes and glass extremes',
    () async {
      final results = <Map<String, Object>>[];
      for (final brightness in Brightness.values) {
        final theme = Brand.theme(brightness);
        expect(
          theme.appBarTheme.systemOverlayStyle!.statusBarIconBrightness,
          brightness == Brightness.dark ? Brightness.light : Brightness.dark,
        );
        expect(
          theme
              .appBarTheme
              .systemOverlayStyle!
              .systemNavigationBarIconBrightness,
          brightness == Brightness.dark ? Brightness.light : Brightness.dark,
        );
        final colors = theme.extension<PaisaroColors>()!;
        final surfaces = {
          'surface': colors.surface,
          'background': theme.scaffoldBackgroundColor,
        };
        for (final surface in surfaces.entries) {
          final foregrounds = {
            'ink': theme.colorScheme.onSurface,
            'muted': colors.muted,
            'income': colors.income,
            'expense': colors.expense,
            'transfer': colors.transfer,
            'warning': colors.warning,
          };
          for (final foreground in foregrounds.entries) {
            final a = foreground.value.computeLuminance();
            final b = surface.value.computeLuminance();
            final ratio = a > b ? (a + .05) / (b + .05) : (b + .05) / (a + .05);
            results.add({
              'theme': brightness.name,
              'foreground': foreground.key,
              'surface': surface.key,
              'ratio': ratio,
            });
          }
        }
        final dark = brightness == Brightness.dark;
        for (final entry in {
          'income': colors.income,
          'expense': colors.expense,
          'warning': colors.warning,
          'custom green label': Brand.primaryDeep,
        }.entries) {
          final fill = Color.alphaBlend(
            entry.value.withValues(alpha: dark ? .20 : .11),
            colors.surface,
          );
          final fg = Brand.statusForeground(entry.value, brightness);
          final a = fg.computeLuminance(), b = fill.computeLuminance();
          results.add({
            'theme': brightness.name,
            'foreground': 'status ${entry.key}',
            'surface': 'tinted status',
            'ratio': a > b ? (a + .05) / (b + .05) : (b + .05) / (a + .05),
          });
        }
        final glass = Color.alphaBlend(
          colors.surface.withValues(alpha: dark ? .94 : .92),
          dark ? Colors.white : Colors.black,
        );
        for (final entry in {
          'nav inactive': dark ? colors.muted : const Color(0xFF526175),
          'nav active': dark ? Brand.darkPrimary : Brand.primary,
        }.entries) {
          final a = entry.value.computeLuminance(),
              b = glass.computeLuminance();
          results.add({
            'theme': brightness.name,
            'foreground': entry.key,
            'surface': 'worst-case glass',
            'ratio': a > b ? (a + .05) / (b + .05) : (b + .05) / (a + .05),
          });
        }
      }
      await File('docs/contrast-v4.json')
          .writeAsString(const JsonEncoder.withIndent('  ').convert(results));
      for (final pair in results) {
        expect(
          pair['ratio'],
          greaterThanOrEqualTo(4.5),
          reason: '${pair['theme']} ${pair['foreground']}/${pair['surface']}',
        );
      }
    },
  );
}
