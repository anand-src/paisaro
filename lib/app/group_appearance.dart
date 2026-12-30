import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';

const labelIcons = [
  Icons.label_outline,
  Icons.school_outlined,
  Icons.home_outlined,
  Icons.people_outline,
  Icons.person_outline,
  Icons.favorite_border,
  Icons.work_outline,
  Icons.account_balance_wallet_outlined,
  Icons.account_balance_outlined,
  Icons.payments_outlined,
  Icons.shopping_bag_outlined,
  Icons.local_grocery_store_outlined,
  Icons.restaurant_outlined,
  Icons.directions_bus_outlined,
  Icons.medical_services_outlined,
  Icons.bolt_outlined,
  Icons.flight_outlined,
  Icons.card_giftcard_outlined,
  Icons.movie_outlined,
  Icons.subscriptions_outlined,
  Icons.phone_android_outlined,
  Icons.trending_up_outlined,
  Icons.receipt_long_outlined,
  Icons.savings_outlined,
];

class GroupGlyph extends StatefulWidget {
  const GroupGlyph({
    super.key,
    required this.artwork,
    required this.icon,
    required this.color,
    this.size = 24,
  });
  final String? artwork;
  final IconData icon;
  final Color color;
  final double size;
  @override
  State<GroupGlyph> createState() => _GroupGlyphState();
}

class _GroupGlyphState extends State<GroupGlyph> {
  Uint8List? bytes;

  /// Decoded artwork is shared between rows; the same 128px PNG otherwise
  /// allocates a new byte list (and image-cache key) on every rebuild.
  static final _artworkCache = <String, Uint8List>{};
  static Uint8List? _decodeArtwork(String? encoded) {
    if (encoded == null || encoded.length > 100000) return null;
    final cached = _artworkCache[encoded];
    if (cached != null) return cached;
    try {
      final decoded = base64Decode(encoded);
      if (_artworkCache.length >= 64) _artworkCache.clear();
      _artworkCache[encoded] = decoded;
      return decoded;
    } on FormatException {
      return null;
    }
  }

  @override
  void initState() {
    super.initState();
    decode();
  }

  @override
  void didUpdateWidget(GroupGlyph old) {
    super.didUpdateWidget(old);
    if (old.artwork != widget.artwork) decode();
  }

  void decode() {
    bytes = _decodeArtwork(widget.artwork);
  }

  @override
  Widget build(BuildContext context) {
    final surface = Theme.of(context).colorScheme.surface;
    var ink = widget.color;
    final pivot = surface.computeLuminance() > .4 ? Colors.black : Colors.white;
    for (var i = 0; i < 6; i++) {
      final a = ink.computeLuminance(), b = surface.computeLuminance();
      if ((a > b ? (a + .05) / (b + .05) : (b + .05) / (a + .05)) >= 3) break;
      ink = Color.lerp(ink, pivot, .25)!;
    }
    final fallback = Icon(widget.icon, color: ink, size: widget.size);
    if (bytes == null) return fallback;
    return Image.memory(
      bytes!,
      width: widget.size,
      height: widget.size,
      fit: BoxFit.contain,
      excludeFromSemantics: true,
      errorBuilder: (_, _, _) => fallback,
    );
  }
}

class GroupColourPicker extends StatelessWidget {
  const GroupColourPicker({
    super.key,
    required this.value,
    required this.onChanged,
  });
  final int value;
  final ValueChanged<int>? onChanged;
  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    final hsv = HSVColor.fromColor(Color(value));
    return ExpansionTile(
      title: Text(s.customColour),
      children: [
        Text(
          '#${value.toRadixString(16).padLeft(8, '0').substring(2).toUpperCase()}',
        ),
        Text(s.colourHue),
        Slider(
          value: hsv.hue / 360,
          semanticFormatterCallback: (v) =>
              '${s.colourHue} ${(v * 360).round()}°',
          onChanged: onChanged == null
              ? null
              : (v) => onChanged!(hsv.withHue(v * 360).toColor().toARGB32()),
        ),
        Text(s.colourSaturation),
        Slider(
          value: hsv.saturation,
          semanticFormatterCallback: (v) =>
              '${s.colourSaturation} ${(v * 100).round()}%',
          onChanged: onChanged == null
              ? null
              : (v) => onChanged!(hsv.withSaturation(v).toColor().toARGB32()),
        ),
        Text(s.colourBrightness),
        Slider(
          value: hsv.value,
          semanticFormatterCallback: (v) =>
              '${s.colourBrightness} ${(v * 100).round()}%',
          onChanged: onChanged == null
              ? null
              : (v) => onChanged!(hsv.withValue(v).toColor().toARGB32()),
        ),
      ],
    );
  }
}
