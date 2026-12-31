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
  const AppearancePage({super.key, required this.db, this.onChanged});
  final Ledger db;
  final Future<void> Function()? onChanged;

  @override
  ConsumerState<AppearancePage> createState() => _AppearancePageState();
}

class _AppearancePageState extends ConsumerState<AppearancePage> {
  late ThemeMode theme;
  late GlassSkin skin;
  bool busy = false;

  AppLocalizations get s => AppLocalizations.of(context);
  bool get dark => Theme.of(context).brightness == Brightness.dark;

  @override
  void initState() {
    super.initState();
    theme = ref.read(appearance);
    skin = ref.read(glassSkin);
  }

  Future<void> _apply() async {
    if (busy) return;
    setState(() => busy = true);
    final nextTheme = theme;
    final nextSkin = skin;
    try {
      await widget.db.transaction(() async {
        await widget.db.setting('theme', nextTheme.name);
        await widget.db.setting('glass_skin', nextSkin.name);
      });
      await StartupSkinHint.write(nextSkin);
      if (!mounted) return;
      ref.read(appearance.notifier).change(nextTheme);
      ref.read(glassSkin.notifier).change(nextSkin);
      await widget.onChanged?.call();
      if (mounted) Navigator.pop(context);
    } catch (_) {
      if (!mounted) return;
      setState(() => busy = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(s.failed)));
    }
  }

  Color _accent(GlassSkin option) => dark ? option.link : option.accent;

  Widget _phone(ThemeMode mode) {
    final selected = theme == mode;
    final label = [s.system, s.light, s.dark][mode.index];
    final accent = _accent(skin);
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
                          ? accent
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
                      Icon(Icons.check, size: 13, color: accent),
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
    final scope = GlassScope.of(context);
    return Semantics(
      selected: selected,
      button: true,
      child: InkWell(
        onTap: () => setState(() => skin = option),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: option.accent,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  option == GlassSkin.ruby ? s.rubyBlack : s.cobaltBlue,
                  style: glassText(15, color: scope.ink),
                ),
              ),
              Icon(
                selected
                    ? Icons.check_circle_rounded
                    : Icons.radio_button_unchecked,
                size: 22,
                color: selected ? _accent(option) : scope.secondaryInk,
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scope = GlassScope.of(context);
    return PopScope(
      canPop: !busy,
      child: GlassCanvas(
        child: Scaffold(
          backgroundColor: Colors.transparent,
          appBar: AppBar(
            title: Text(
              s.appearance,
              style: glassText(22, weight: FontWeight.w600, color: scope.ink),
            ),
            foregroundColor: scope.ink,
            backgroundColor: Colors.transparent,
            scrolledUnderElevation: 0,
          ),
          body: SafeArea(
            top: false,
            child: AbsorbPointer(
              absorbing: busy,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                children: [
                  GlassPanel(
                    light: true,
                    radius: 20,
                    padding: const EdgeInsets.all(16),
                    child: Material(
                      type: MaterialType.transparency,
                      child:
                          MediaQuery.textScalerOf(context).scale(12) * 18 >
                              MediaQuery.sizeOf(context).width - 96
                          ? Column(
                              children: [
                                for (final mode in ThemeMode.values)
                                  ListTile(
                                    contentPadding: EdgeInsets.zero,
                                    title: Text(
                                      [s.system, s.light, s.dark][mode.index],
                                      style: glassText(15, color: scope.ink),
                                    ),
                                    selected: theme == mode,
                                    trailing: Icon(
                                      theme == mode
                                          ? Icons.check_circle_rounded
                                          : Icons.radio_button_unchecked,
                                      color: theme == mode
                                          ? _accent(skin)
                                          : scope.secondaryInk,
                                    ),
                                    onTap: () => setState(() => theme = mode),
                                  ),
                              ],
                            )
                          : Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _phone(ThemeMode.system),
                                const SizedBox(width: 12),
                                _phone(ThemeMode.light),
                                const SizedBox(width: 12),
                                _phone(ThemeMode.dark),
                              ],
                            ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    s.glassColour,
                    style: glassText(
                      16,
                      weight: FontWeight.w600,
                      color: scope.ink,
                    ),
                  ),
                  const SizedBox(height: 8),
                  GlassPanel(
                    light: true,
                    radius: 20,
                    padding: EdgeInsets.zero,
                    child: Material(
                      type: MaterialType.transparency,
                      clipBehavior: Clip.antiAlias,
                      borderRadius: BorderRadius.circular(20),
                      child: Column(
                        children: [
                          _glassChoice(GlassSkin.ruby),
                          Divider(
                            height: 1,
                            indent: 60,
                            endIndent: 16,
                            color: scope.hairline,
                          ),
                          _glassChoice(GlassSkin.cobalt),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  GlassAction(
                    text: s.applyAppearance,
                    busy: busy,
                    leading: const GlassGlyph('g38e28494f', size: 20),
                    onPressed: busy ? null : _apply,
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
