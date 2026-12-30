import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:paisaro_glass/paisaro_glass.dart';

import '../core/database.dart';
import '../l10n/app_localizations.dart';
import 'opening.dart';
import 'prefs.dart';

/// Dedicated appearance page matching reference state 029.
///
/// Changes are a local draft until Apply. Back/cancel leaves the saved
/// preferences untouched.
class AppearancePage extends ConsumerStatefulWidget {
  const AppearancePage({
    super.key,
    required this.db,
    required this.opaqueNavigation,
    this.onChanged,
  });
  final Ledger db;
  final bool opaqueNavigation;
  final Future<void> Function()? onChanged;

  @override
  ConsumerState<AppearancePage> createState() => _AppearancePageState();
}

class _AppearancePageState extends ConsumerState<AppearancePage> {
  late ThemeMode theme;
  late GlassSkin skin;
  late bool opaque;
  late String locale;
  bool busy = false;

  AppLocalizations get s => AppLocalizations.of(context);
  bool get dark => Theme.of(context).brightness == Brightness.dark;

  @override
  void initState() {
    super.initState();
    theme = ref.read(appearance);
    skin = ref.read(glassSkin);
    locale = ref.read(language);
    opaque = widget.opaqueNavigation;
  }

  Future<void> _apply() async {
    if (busy) return;
    setState(() => busy = true);
    ref.read(appearance.notifier).change(theme);
    ref.read(glassSkin.notifier).change(skin);
    ref.read(language.notifier).change(locale);
    await widget.db.setting('theme', theme.name);
    await widget.db.setting('glass_skin', skin.name);
    await StartupSkinHint.write(skin);
    await widget.db.setting('language', locale);
    await widget.db.setting('opaque_navigation', opaque.toString());
    await widget.onChanged?.call();
    if (mounted) Navigator.pop(context);
  }

  Widget _panel(Widget child, {bool filled = false, EdgeInsets? padding}) {
    return GlassPanel(
      light: true,
      filled: filled,
      radius: 23,
      padding: padding ?? const EdgeInsets.all(14),
      child: child,
    );
  }

  Widget _heading(String text) => Padding(
    padding: const EdgeInsets.fromLTRB(4, 8, 4, 10),
    child: Text(
      text,
      style: TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.w700,
        color: Theme.of(context).colorScheme.onSurface,
      ),
    ),
  );

  Widget _phone(ThemeMode mode) {
    final selected = theme == mode;
    final label = [s.system, s.light, s.dark][mode.index];
    final accent = skin == GlassSkin.ruby
        ? const Color(0xFFFF8797)
        : const Color(0xFFB8CCFF);
    final ruby = skin == GlassSkin.ruby;
    final colors = switch (mode) {
      ThemeMode.light =>
        ruby
            ? [const Color(0xFFFBEFF3), const Color(0xFFF3C6D2)]
            : [const Color(0xFFF2F7FF), const Color(0xFFC9DBF7)],
      ThemeMode.dark => [skin.canvas, skin.accent],
      ThemeMode.system => [
        ruby ? const Color(0xFFFBEFF3) : const Color(0xFFF2F7FF),
        skin.accent,
      ],
    };
    final barColor = mode == ThemeMode.dark
        ? Colors.white.withValues(alpha: .55)
        : skin.accent.withValues(alpha: .45);
    final barSoft = mode == ThemeMode.dark
        ? Colors.white.withValues(alpha: .30)
        : skin.accent.withValues(alpha: .26);
    return Expanded(
      child: Semantics(
        button: true,
        selected: selected,
        label: label,
        child: InkWell(
          onTap: () => setState(() => theme = mode),
          borderRadius: BorderRadius.circular(14),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Column(
              children: [
                Container(
                  height: 104,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: colors,
                    ),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: selected
                          ? (dark
                                ? accent
                                : Theme.of(context).colorScheme.primary)
                          : (dark
                                ? Colors.white24
                                : Theme.of(context).colorScheme.outlineVariant),
                      width: selected ? 2 : 1,
                    ),
                  ),
                  child: Column(
                    children: [
                      const SizedBox(height: 8),
                      Container(
                        width: 22,
                        height: 4,
                        decoration: BoxDecoration(
                          color: barColor,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                      const Spacer(),
                      for (var i = 0; i < 3; i++)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(10, 0, 10, 5),
                          child: Container(
                            height: 7,
                            decoration: BoxDecoration(
                              color: barSoft,
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                        ),
                      const SizedBox(height: 4),
                    ],
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Flexible(
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: dark
                              ? Colors.white
                              : Theme.of(context).colorScheme.onSurface,
                        ),
                      ),
                    ),
                    if (selected) ...[
                      const SizedBox(width: 3),
                      Icon(
                        Icons.check,
                        size: 13,
                        color: dark
                            ? accent
                            : Theme.of(context).colorScheme.primary,
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _glassChoice(GlassSkin option) {
    final selected = skin == option;
    final accent = option == GlassSkin.ruby
        ? const Color(0xFFFF8797)
        : const Color(0xFFB8CCFF);
    final label = option == GlassSkin.ruby ? s.rubyBlack : s.cobaltBlue;
    return Expanded(
      child: Semantics(
        button: true,
        selected: selected,
        label: label,
        child: InkWell(
          onTap: () => setState(() => skin = option),
          borderRadius: BorderRadius.circular(16),
          child: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: selected
                    ? accent
                    : (dark
                          ? Colors.white24
                          : Theme.of(context).colorScheme.outlineVariant),
                width: selected ? 2 : 1,
              ),
              color: dark ? const Color(0x33101018) : null,
            ),
            child: Column(
              children: [
                Container(
                  height: 54,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        option.canvas,
                        Color.alphaBlend(
                          option.accent.withValues(alpha: .75),
                          option.canvas,
                        ),
                      ],
                    ),
                  ),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(20),
                      color: option.accent.withValues(alpha: .55),
                      border: Border.all(color: Colors.white24),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.home_outlined,
                          size: 14,
                          color: Colors.white,
                        ),
                        SizedBox(width: 8),
                        Icon(
                          Icons.bar_chart_rounded,
                          size: 14,
                          color: Colors.white,
                        ),
                        SizedBox(width: 8),
                        Icon(
                          Icons.pie_chart_outline,
                          size: 14,
                          color: Colors.white,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 7),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: dark
                        ? Colors.white
                        : Theme.of(context).colorScheme.onSurface,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ink = dark ? Colors.white : Theme.of(context).colorScheme.onSurface;
    final muted = dark
        ? const Color(0xFFB9B3BE)
        : Theme.of(context).colorScheme.onSurfaceVariant;
    return Scaffold(
      appBar: AppBar(
        centerTitle: true,
        title: Text(s.appearance),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Center(
              child: Text(
                [s.system, s.light, s.dark][theme.index],
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: dark ? const Color(0xFFFF8797) : null,
                ),
              ),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: EdgeInsets.fromLTRB(
          20,
          0,
          20,
          18 + MediaQuery.viewInsetsOf(context).bottom,
        ),
        children: [
          _heading(s.appearance),
          _panel(
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _phone(ThemeMode.system),
                const SizedBox(width: 10),
                _phone(ThemeMode.light),
                const SizedBox(width: 10),
                _phone(ThemeMode.dark),
              ],
            ),
          ),
          _heading(s.glassColour),
          Row(
            children: [
              _glassChoice(GlassSkin.ruby),
              const SizedBox(width: 12),
              _glassChoice(GlassSkin.cobalt),
            ],
          ),
          const SizedBox(height: 18),
          _heading(s.navigation),
          _panel(
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              secondary: Icon(Icons.layers_outlined, color: muted),
              title: Text(s.opaqueNavigation, style: TextStyle(color: ink)),
              subtitle: Text(
                s.opaqueNavigationHelp,
                style: TextStyle(color: muted),
              ),
              value: opaque,
              onChanged: (value) => setState(() => opaque = value),
            ),
          ),
          const SizedBox(height: 18),
          _heading(s.language),
          _panel(
            Row(
              children: [
                Icon(Icons.language, color: muted),
                const SizedBox(width: 12),
                Expanded(
                  child: DropdownButton<String>(
                    isExpanded: true,
                    underline: const SizedBox.shrink(),
                    value: locale,
                    // Explicit app font: the dropdown otherwise inherits the
                    // platform default instead of Inter/Devanagari.
                    style: TextStyle(
                      color: ink,
                      fontFamily: 'Inter',
                      fontFamilyFallback: const ['NotoSansDevanagari'],
                    ),
                    items: [
                      DropdownMenuItem(
                        value: 'en',
                        child: Text(
                          s.english,
                          style: TextStyle(
                            color: ink,
                            fontFamily: 'Inter',
                            fontFamilyFallback: const ['NotoSansDevanagari'],
                          ),
                        ),
                      ),
                      DropdownMenuItem(
                        value: 'hi',
                        child: Text(
                          s.hindi,
                          style: TextStyle(
                            color: ink,
                            fontFamily: 'Inter',
                            fontFamilyFallback: const ['NotoSansDevanagari'],
                          ),
                        ),
                      ),
                    ],
                    onChanged: (value) {
                      if (value != null) setState(() => locale = value);
                    },
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          GlassAction(
            text: s.applyAppearance,
            busy: busy,
            leading: const GlassGlyph('g34fcf2b4f', size: 20),
            onPressed: busy ? null : _apply,
          ),
        ],
      ),
    );
  }
}
