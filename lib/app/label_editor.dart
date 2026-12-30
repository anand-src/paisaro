import 'dart:convert';

import 'group_appearance.dart';
export 'group_appearance.dart';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:paisaro_glass/paisaro_glass.dart';

import '../core/backup_io.dart';
import '../core/database.dart';
import '../l10n/app_localizations.dart';
import 'design.dart';
import 'image_thumbnail.dart';

/// Shared by label management and the composer, without a page/composer cycle.
Future<bool> editLabel(
  BuildContext context,
  Ledger db, [
  Map<String, dynamic>? row,
]) async {
  return await editFinanceGroup(context, db, row: row) != null;
}

Future<int?> editFinanceGroup(
  BuildContext context,
  Ledger db, {
  Map<String, dynamic>? row,
  String? categoryKind,
}) async {
  final label = categoryKind == null;
  final savedIcon = row == null || !label
      ? <Map<String, dynamic>>[]
      : await db.query('SELECT value FROM settings WHERE key=?', [
          'label_icon_${row['id']}',
        ]);
  if (!context.mounted) return null;
  return Navigator.push<int>(
    context,
    MaterialPageRoute(
      builder: (_) => _GroupEditorPage(
        db: db,
        row: row,
        label: label,
        categoryKind: categoryKind,
        savedIcon: int.tryParse(
          savedIcon.firstOrNull?['value'] as String? ?? '',
        ),
      ),
    ),
  );
}

class _GroupEditorPage extends StatefulWidget {
  const _GroupEditorPage({
    required this.db,
    required this.row,
    required this.label,
    required this.categoryKind,
    required this.savedIcon,
  });
  final Ledger db;
  final Map<String, dynamic>? row;
  final bool label;
  final String? categoryKind;
  final int? savedIcon;

  @override
  State<_GroupEditorPage> createState() => _GroupEditorPageState();
}

class _GroupEditorPageState extends State<_GroupEditorPage> {
  AppLocalizations get s => AppLocalizations.of(context);
  late final TextEditingController _name;
  late int _color;
  late int _icon;
  late int? _symbol;
  late int? _tint;
  late String? _artwork;
  late bool _archived;
  bool _busy = false;
  String? _error;

  List<Color> get _swatches => [
    ...Brand.categoryPalette,
    Colors.red,
    Colors.orange,
    Colors.yellow,
    Colors.pink,
    Colors.teal,
    Colors.blueGrey,
  ];

  @override
  void initState() {
    super.initState();
    final row = widget.row;
    _name = TextEditingController(text: row?['name'] as String? ?? '');
    _color = row?['color'] as int? ?? 0;
    _icon = (widget.savedIcon ?? 0).clamp(0, labelIcons.length - 1);
    _symbol = row?['symbol'] as int? ?? (widget.label ? _icon : null);
    _tint = row?['tint'] as int?;
    _artwork = row?['artwork'] as String?;
    _archived = row?['archived'] == 1;
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Color get _tintColor =>
      _tint == null ? Brand.categoryPalette[_color] : Color(_tint!);

  IconData get _iconData => _symbol == null
      ? categoryIconFor(
          _name.text,
          widget.row?['icon'] ?? 0,
          Theme.of(context).colorScheme,
        )
      : labelIcons[_symbol!.clamp(0, labelIcons.length - 1)];

  Future<void> _pickArtwork() async {
    try {
      final files = await FilePicker.pickFiles(type: FileType.image);
      if (files.isEmpty) return;
      final bytes = await readBackupDocument(
        files.first.uri,
        maxBytes: maxPhotoBytes,
      );
      final thumb = await pngThumbnail(bytes, 128);
      if (mounted) setState(() => _artwork = base64Encode(thumb));
    } catch (_) {
      if (mounted) setState(() => _error = s.profilePhotoError);
    }
  }

  Future<void> _save() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      if (_name.text.trim().isEmpty) throw const FormatException();
      final id = await widget.db.transaction(() async {
        final saved = await widget.db.saveGroup(
          label: widget.label,
          name: _name.text,
          color: _color,
          id: widget.row?['id'],
          kind: widget.categoryKind ?? 'expense',
          archived: _archived,
          icon: widget.label
              ? 0
              : switch (_symbol) {
                  12 => 1,
                  10 => 2,
                  13 => 3,
                  2 => 4,
                  _ => widget.row?['icon'] ?? 0,
                },
        );
        final table = widget.label ? 'labels' : 'categories';
        await widget.db.customStatement(
          'UPDATE $table SET symbol=?,tint=?,artwork=? WHERE id=?',
          [_symbol, _tint, _artwork, saved],
        );
        if (widget.label) {
          await widget.db.setting(
            'label_icon_$saved',
            (_symbol ?? 0).toString(),
          );
        }
        return saved;
      });
      if (mounted) Navigator.pop(context, id);
    } catch (_) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = s.groupNameError;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final skin = GlassScope.of(context).skin;
    final title = widget.label
        ? (widget.row == null ? s.addLabel : s.editLabel)
        : (widget.row == null ? s.addCategory : s.category);
    final previewName = _name.text.trim().isEmpty ? title : _name.text;
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: GlassCanvas(
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: SizedBox(
                  height: 55,
                  child: Row(
                    children: [
                      SizedBox.square(
                        dimension: 48,
                        child: Center(
                          child: GlassTap(
                            label: MaterialLocalizations.of(context)
                                .backButtonTooltip,
                            onTap: () => Navigator.maybePop(context),
                            child: GlassPanel(
                              light: true,
                              radius: 30,
                              padding: EdgeInsets.zero,
                              child: const SizedBox.square(
                                dimension: 41,
                                child: Center(
                                  child: GlassGlyph('g7bd42deba', size: 20),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      Expanded(
                        child: Text(
                          title,
                          textAlign: TextAlign.center,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: glassText(
                            18,
                            weight: FontWeight.w600,
                            spacing: -0.55,
                          ),
                        ),
                      ),
                      const SizedBox(width: 48),
                    ],
                  ),
                ),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
                  children: [
                    GlassPanel(
                      light: true,
                      shine: true,
                      radius: 17,
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        children: [
                          Container(
                            width: 48,
                            height: 48,
                            decoration: BoxDecoration(
                              color: _tintColor.withValues(alpha: 0.09),
                              borderRadius: BorderRadius.circular(15),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.047),
                              ),
                            ),
                            child: Center(
                              child: GroupGlyph(
                                artwork: _artwork,
                                icon: _iconData,
                                size: 26,
                                color: _tintColor,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  previewName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: glassText(15, weight: FontWeight.w600),
                                ),
                                Text(
                                  widget.label ? s.labels : s.category,
                                  style: glassText(
                                    12,
                                    family: 'Inter',
                                    color: GlassScope.of(context).secondaryInk,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    GlassPanel(
                      light: true,
                      radius: 17,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 15,
                        vertical: 10,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.label ? s.groupName : s.category,
                            style: glassText(
                              12,
                              family: 'Inter',
                              color: GlassScope.of(context).secondaryInk,
                            ),
                          ),
                          TextFormField(
                            controller: _name,
                            cursorColor: GlassScope.of(context).link,
                            autofocus: widget.row == null,
                            maxLength: 80,
                            textCapitalization: TextCapitalization.sentences,
                            enabled: !_busy,
                            onChanged: (_) => setState(() {}),
                            style: glassText(15),
                            decoration: const GlassInputDecoration(
                              isDense: true,
                              counterText: '',
                              contentPadding: EdgeInsets.only(top: 4),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(2, 22, 2, 10),
                      child: Text(
                        s.icon,
                        style: glassText(
                          16,
                          weight: FontWeight.w600,
                          spacing: -0.45,
                        ),
                      ),
                    ),
                    LayoutBuilder(
                      builder: (context, box) {
                        final columns = ((box.maxWidth + 10) / 58)
                            .floor()
                            .clamp(1, 6);
                        final size = ((box.maxWidth + 10) / columns - 10)
                            .floorToDouble()
                            .clamp(48.0, 56.0);
                        return Wrap(
                          spacing: 10,
                          runSpacing: 10,
                          children: [
                            for (var i = 0; i < labelIcons.length; i++)
                              _IconChoice(
                                size: size,
                                icon: labelIcons[i],
                                selected: _symbol == i && _artwork == null,
                                onTap: _busy
                                    ? null
                                    : () => setState(() {
                                        _symbol = i;
                                        _artwork = null;
                                      }),
                              ),
                            _IconChoice(
                              size: size,
                              icon: Icons.add_photo_alternate_outlined,
                              selected: _artwork != null,
                              onTap: _busy ? null : _pickArtwork,
                            ),
                            if (_artwork != null)
                              _IconChoice(
                                size: size,
                                icon: Icons.delete_outline,
                                selected: false,
                                onTap: _busy
                                    ? null
                                    : () => setState(() => _artwork = null),
                              ),
                          ],
                        );
                      },
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(2, 22, 2, 10),
                      child: Text(
                        s.primaryColor,
                        style: glassText(
                          16,
                          weight: FontWeight.w600,
                          spacing: -0.45,
                        ),
                      ),
                    ),
                    Wrap(
                      spacing: 12,
                      runSpacing: 12,
                      children: [
                        for (final (i, swatch) in _swatches.indexed)
                          GlassTap(
                            label: '${s.primaryColor} ${i + 1}',
                            selected:
                                _tintColor.toARGB32() == swatch.toARGB32(),
                            onTap: _busy
                                ? null
                                : () => setState(() {
                                    _tint = swatch.toARGB32();
                                    if (i < Brand.categoryPalette.length) {
                                      _color = i;
                                    }
                                  }),
                            child: Container(
                              width: 32,
                              height: 32,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: swatch,
                                border: Border.all(
                                  color:
                                      _tintColor.toARGB32() == swatch.toARGB32()
                                      ? Colors.white
                                      : Colors.white.withValues(alpha: 0.12),
                                ),
                              ),
                              child: _tintColor.toARGB32() == swatch.toARGB32()
                                  ? Icon(
                                      Icons.check,
                                      size: 18,
                                      color: swatch.computeLuminance() > .35
                                          ? Brand.ink
                                          : Colors.white,
                                    )
                                  : null,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    GroupColourPicker(
                      value: _tintColor.toARGB32(),
                      onChanged: _busy
                          ? null
                          : (value) => setState(() => _tint = value),
                    ),
                    if (!widget.label && widget.row != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 12),
                        child: GlassPanel(
                          light: true,
                          radius: 17,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 15,
                            vertical: 6,
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(s.archived, style: glassText(14)),
                              ),
                              Switch.adaptive(
                                value: _archived,
                                activeThumbColor: skin.accent,
                                onChanged: _busy
                                    ? null
                                    : (value) =>
                                          setState(() => _archived = value),
                              ),
                            ],
                          ),
                        ),
                      ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(4, 14, 4, 0),
                      child: Text(
                        s.labelInfoHelp,
                        style: glassText(
                          12.5,
                          family: 'Inter',
                          color: GlassScope.of(context).secondaryInk,
                          spacing: 0.01,
                        ),
                      ),
                    ),
                    if (_error != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 10),
                        child: Text(
                          _error!,
                          style: glassText(
                            12.5,
                            family: 'Inter',
                            color: GlassScope.of(context).negative,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 6, 20, 18),
                child: SizedBox(
                  width: double.infinity,
                  height: 55,
                  child: FilledButton(
                    onPressed: _busy ? null : _save,
                    style: FilledButton.styleFrom(
                      backgroundColor: skin.accent,
                      foregroundColor: Colors.white,
                      shape: const StadiumBorder(),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const GlassGlyph(
                          'g38e28494f',
                          size: 20,
                          color: Colors.white,
                        ),
                        const SizedBox(width: 9),
                        Text(
                          _busy ? s.saving : s.save,
                          style: glassText(
                            16,
                            family: 'DM',
                            weight: FontWeight.w600,
                            spacing: -0.3,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _IconChoice extends StatelessWidget {
  const _IconChoice({
    required this.size,
    required this.icon,
    required this.selected,
    required this.onTap,
  });
  final double size;
  final IconData icon;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final skin = GlassScope.of(context).skin;
    return GlassTap(
      onTap: onTap,
      selected: selected,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(15),
          gradient: selected
              ? LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Color.alphaBlend(
                      Colors.white.withValues(alpha: 0.3),
                      skin.accent,
                    ),
                    skin.accent,
                  ],
                )
              : const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0x11FFFFFF), Color(0x05FFFFFF)],
                ),
          border: Border.all(
            color: selected
                ? Colors.white.withValues(alpha: .19)
                : GlassScope.of(context).hairline,
          ),
        ),
        child: Icon(
          icon,
          size: 24,
          color: selected
              ? Colors.white
              : GlassScope.of(context).light
              ? GlassScope.of(context).ink
              : const Color(0xFFE9E4EA),
        ),
      ),
    );
  }
}
