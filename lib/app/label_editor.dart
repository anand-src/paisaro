import 'package:flutter/material.dart';

import '../core/database.dart';
import '../l10n/app_localizations.dart';
import 'design.dart';

const labelIcons = [
  Icons.label_outline,
  Icons.school_outlined,
  Icons.home_outlined,
  Icons.people_outline,
  Icons.person_outline,
  Icons.favorite_border,
  Icons.work_outline,
];

/// Shared by label management and the composer, without a page/composer cycle.
Future<bool> editLabel(
  BuildContext context,
  Ledger db, [
  Map<String, dynamic>? row,
]) async {
  final s = AppLocalizations.of(context);
  var name = row?['name'] as String? ?? '';
  var color = row?['color'] as int? ?? 0;
  var busy = false;
  final savedIcon = row == null
      ? <Map<String, dynamic>>[]
      : await db.query('SELECT value FROM settings WHERE key=?', [
          'label_icon_${row['id']}',
        ]);
  if (!context.mounted) return false;
  var icon =
      (int.tryParse(savedIcon.firstOrNull?['value'] as String? ?? '') ?? 0)
          .clamp(0, labelIcons.length - 1);
  String? error;
  return await showDialog<bool>(
        context: context,
        builder: (dialog) => StatefulBuilder(
          builder: (dialog, set) => AlertDialog(
            title: Text(row == null ? s.addLabel : s.editLabel),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    initialValue: name,
                    onChanged: (value) => name = value,
                    autofocus: true,
                    maxLength: 80,
                    textCapitalization: TextCapitalization.sentences,
                    enabled: !busy,
                    decoration: InputDecoration(labelText: s.groupName),
                  ),
                  Wrap(
                    children: [
                      for (var i = 0; i < Brand.categoryPalette.length; i++)
                        IconButton(
                          tooltip: '${s.primaryColor} ${i + 1}',
                          isSelected: color == i,
                          onPressed: busy ? null : () => set(() => color = i),
                          icon: Icon(
                            color == i ? Icons.check_circle : Icons.circle,
                            color: Brand.categoryPalette[i],
                          ),
                        ),
                    ],
                  ),
                  Wrap(
                    children: [
                      for (var i = 0; i < labelIcons.length; i++)
                        IconButton(
                          tooltip: '${s.labels} ${i + 1}',
                          isSelected: icon == i,
                          onPressed: busy ? null : () => set(() => icon = i),
                          icon: Icon(labelIcons[i]),
                        ),
                    ],
                  ),
                  if (error != null)
                    Text(
                      error!,
                      style: TextStyle(
                        color: Theme.of(dialog).colorScheme.error,
                      ),
                    ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: busy ? null : () => Navigator.pop(dialog, false),
                child: Text(s.cancel),
              ),
              FilledButton(
                onPressed: busy
                    ? null
                    : () async {
                        set(() {
                          busy = true;
                          error = null;
                        });
                        try {
                          if (name.trim().isEmpty) {
                            throw const FormatException();
                          }
                          await db.transaction(() async {
                            await db.saveGroup(
                              label: true,
                              name: name,
                              color: color,
                              id: row?['id'] as int?,
                            );
                            final id =
                                row?['id'] ??
                                (await db.query(
                                  'SELECT id FROM labels WHERE name=? COLLATE NOCASE',
                                  [name.trim()],
                                )).first['id'];
                            await db.setting('label_icon_$id', icon.toString());
                          });
                          if (dialog.mounted) Navigator.pop(dialog, true);
                        } catch (_) {
                          if (dialog.mounted) {
                            set(() {
                              busy = false;
                              error = s.labelNameError;
                            });
                          }
                        }
                      },
                child: Text(s.save),
              ),
            ],
          ),
        ),
      ) ??
      false;
}
