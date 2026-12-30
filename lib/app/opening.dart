import 'dart:io';

import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';
import 'package:paisaro_glass/paisaro_glass.dart';
import 'package:path_provider/path_provider.dart';

/// Completes when the first ledger load has resolved, either with data or with
/// the existing safe error flow. The opening holds its final pose until then.
final ValueNotifier<bool> startupLedgerReady = ValueNotifier<bool>(false);

/// The committed skin once the ledger has resolved it. Null while unresolved:
/// the opening stays neutral rather than guessing Ruby.
final ValueNotifier<GlassSkin?> startupResolvedSkin = ValueNotifier<GlassSkin?>(
  null,
);

/// Backgrounds defined by the approved motion source.
const openingRubyBackground = Color(0xFF080407);
const openingCobaltBackground = Color(0xFF030613);

/// Neutral surface for the system splash and for an unreadable preference:
/// it advertises neither Ruby nor Cobalt.
const openingNeutralBackground = Color(0xFF0B0A0D);

const openingRubyAsset = 'assets/branding/paisaro_opening_ruby.json';
const openingCobaltAsset = 'assets/branding/paisaro_opening_cobalt.json';

String openingAssetFor(GlassSkin skin) =>
    skin == GlassSkin.cobalt ? openingCobaltAsset : openingRubyAsset;

Color openingBackgroundFor(GlassSkin skin) =>
    skin == GlassSkin.cobalt ? openingCobaltBackground : openingRubyBackground;

/// A minimal startup mirror of the committed, non-sensitive `glass_skin`
/// setting. The ledger stays the source of truth; this file only lets a cold
/// launch choose the opening before the database is available.
///
/// - absent file: fresh install, so use the existing Ruby default
/// - valid value: that committed choice
/// - invalid or unreadable file: last known valid choice, otherwise neutral
///
/// Callers must never write here because a read failed.
class StartupSkinHint {
  StartupSkinHint._();

  static const fileName = 'paisaro_startup_glass_skin';
  static GlassSkin? _lastKnown;
  static File? _file;

  static Future<File> _handle() async {
    final cached = _file;
    if (cached != null) return cached;
    final folder = await getApplicationSupportDirectory();
    return _file = File('${folder.path}${Platform.pathSeparator}$fileName');
  }

  static GlassSkin? _parse(String value) => switch (value.trim()) {
    'ruby' => GlassSkin.ruby,
    'cobalt' => GlassSkin.cobalt,
    _ => null,
  };

  static Future<GlassSkin?> read() async {
    try {
      final file = await _handle();
      if (!await file.exists()) {
        _lastKnown = null;
        // An existing ledger without a mirror must not be guessed as Ruby:
        // a saved Cobalt choice would be falsely advertised. Show the neutral
        // surface until the ledger resolves. A confirmed fresh install keeps
        // the existing Ruby default.
        return await _ledgerExists() ? null : GlassSkin.ruby;
      }
      final parsed = _parse(await file.readAsString());
      if (parsed != null) _lastKnown = parsed;
      return parsed ?? _lastKnown;
    } catch (_) {
      return _lastKnown;
    }
  }

  /// Whether a ledger already exists on this device. On any doubt, report true
  /// so the startup surface stays neutral instead of guessing a colour.
  static Future<bool> _ledgerExists() async {
    try {
      final documents = await getApplicationDocumentsDirectory();
      return await File(
        '${documents.path}${Platform.pathSeparator}paisaro.sqlite',
      ).exists();
    } catch (_) {
      return true;
    }
  }

  static Future<void> write(GlassSkin skin) async {
    _lastKnown = skin;
    try {
      final file = await _handle();
      await file.parent.create(recursive: true);
      await file.writeAsString(skin.name, flush: true);
    } catch (_) {
      // The database remains authoritative; the next launch falls back to
      // its last known mirror or the neutral surface.
    }
  }

  static Future<void> clear() async {
    _lastKnown = null;
    try {
      final file = await _handle();
      if (await file.exists()) await file.delete();
    } catch (_) {
      // A stale mirror is harmless: the next successful ledger load rewrites
      // it, and absence of the ledger must never be treated as a setting.
    }
  }

  /// Re-reads the committed colour from the ledger after Apply, restore or
  /// reset and refreshes the mirror without creating a second preference.
  static Future<void> syncFromValue(String? value) async {
    final skin = _parse(value ?? '') ?? GlassSkin.ruby;
    await write(skin);
  }
}

/// Plays the approved opening exactly once on a cold launch, above the normal
/// startup router and lock gate. It never restarts on rebuilds, theme changes,
/// rotation or resume.
class StartupGate extends StatefulWidget {
  const StartupGate({
    super.key,
    required this.initialSkin,
    required this.child,
  });

  /// Resolved before the first frame. Null means unreadable, not absent.
  final GlassSkin? initialSkin;
  final Widget child;

  @override
  State<StartupGate> createState() => _StartupGateState();
}

class _StartupGateState extends State<StartupGate>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  GlassSkin? _skin;
  bool _started = false;
  bool _played = false;
  bool _done = false;
  bool _reduced = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    );
    startupResolvedSkin.addListener(_resolved);
    startupLedgerReady.addListener(_ready);
  }

  void _resolved() {
    final value = startupResolvedSkin.value;
    if (!mounted || value == null || _skin != null) return;
    setState(() => _skin = value);
  }

  void _ready() {
    // A failed ledger load may never resolve a skin; release the neutral
    // surface into the existing safe error flow instead of stranding it.
    if (!mounted || !startupLedgerReady.value || _skin != null || _done) {
      return;
    }
    setState(() => _done = true);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    _reduced = MediaQuery.disableAnimationsOf(context);
    _skin = widget.initialSkin;
    // The notifier is process-wide: a previous launch (or a widget test that
    // already ran an app) may have left it true before this gate mounted.
    // Without a notification the cover would never lift, so settle it now.
    if (startupLedgerReady.value) _done = true;
  }

  /// Starts only after the composition has loaded, so the exact original
  /// motion always begins at frame 0 rather than at a truncated offset.
  void _play() {
    if (_played) return;
    _played = true;
    if (_reduced) {
      // Final pose at frame 119, and no forced wait beyond startup.
      _controller.value = 119 / 120;
      if (mounted) setState(() => _done = true);
      return;
    }
    _controller.forward().whenComplete(() {
      if (mounted && _controller.isCompleted) setState(() => _done = true);
    });
  }

  @override
  void dispose() {
    startupResolvedSkin.removeListener(_resolved);
    startupLedgerReady.removeListener(_ready);
    _controller.dispose();
    super.dispose();
  }

  Widget _cover() {
    final skin = _skin;
    final background = skin == null
        ? openingNeutralBackground
        : openingBackgroundFor(skin);
    return ColoredBox(
      color: background,
      child: skin == null
          ? const SizedBox.shrink()
          : Semantics(
              image: true,
              label: 'Paisaro',
              child: ExcludeSemantics(
                child: Lottie.asset(
                  openingAssetFor(skin),
                  controller: _controller,
                  fit: BoxFit.contain,
                  alignment: Alignment.center,
                  repeat: false,
                  onLoaded: (_) => _play(),
                  errorBuilder: (context, error, stackTrace) {
                    // A broken asset must never strand the user: let the
                    // existing startup flow continue underneath.
                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      if (mounted && !_done) setState(() => _done = true);
                    });
                    return const SizedBox.shrink();
                  },
                ),
              ),
            ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: startupLedgerReady,
      builder: (context, ready, _) {
        return Stack(
          fit: StackFit.expand,
          children: [
            widget.child,
            if (!(_done && ready)) Positioned.fill(child: _cover()),
          ],
        );
      },
    );
  }
}
