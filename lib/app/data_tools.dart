import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:paisaro_glass/paisaro_glass.dart';

import '../core/backup.dart';
import '../core/backup_io.dart';
import '../core/csv_io.dart';
import '../core/database.dart';
import '../core/finance_insights.dart';
import '../core/health.dart';
import '../core/money.dart';
import '../l10n/app_localizations.dart';
import 'account_widgets.dart';
import 'alerts.dart';
import 'design.dart';
import 'groups.dart';
import 'lock.dart';
import 'opening.dart';
import 'prefs.dart';

String _fileStamp(DateTime date) =>
    '${date.year}${date.month.toString().padLeft(2, '0')}${date.day.toString().padLeft(2, '0')}-${date.hour.toString().padLeft(2, '0')}${date.minute.toString().padLeft(2, '0')}';

Future<Uint8List?> _pickBytes(
  AppLocalizations s, {
  int maxBytes = maxDocumentBytes,
}) async {
  final files = await FilePicker.pickFiles(dialogTitle: s.chooseFile);
  if (files.isEmpty) return null;
  return readBackupDocument(files.first.uri, maxBytes: maxBytes);
}

// ---------------------------------------------------------------------------
// Data management hub (092)
// ---------------------------------------------------------------------------

class DataManagementPage extends StatefulWidget {
  final Ledger db;
  final Future<void> Function() onChanged;
  final String Function(String) category;
  final bool hidden;
  const DataManagementPage({
    super.key,
    required this.db,
    required this.onChanged,
    required this.category,
    this.hidden = false,
  });
  @override
  State<DataManagementPage> createState() => _DataManagementPageState();
}

class _DataManagementPageState extends State<DataManagementPage> {
  AppLocalizations get s => AppLocalizations.of(context);
  DateTime? last;
  int records = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final rows = await widget.db.rows(
        "SELECT key,value FROM settings WHERE key IN ('last_backup','last_backup_records')",
      );
      final prefs = {for (final row in rows) row['key']: row['value']};
      if (!mounted) return;
      setState(() {
        final stamp = int.tryParse(prefs['last_backup'] as String? ?? '');
        last = stamp == null
            ? null
            : DateTime.fromMillisecondsSinceEpoch(stamp);
        records =
            int.tryParse(prefs['last_backup_records'] as String? ?? '') ?? 0;
      });
    } catch (_) {
      // No backup yet, or the settings row is unavailable.
    }
  }

  Future<void> _open(Widget page) async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => page));
    if (!mounted) return;
    await _load();
    await widget.onChanged();
  }

  @override
  Widget build(BuildContext context) {
    final material = MaterialLocalizations.of(context);
    return AccountGlassPage(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 21),
            child: AccountTopBar(
              title: s.dataManagement,
              onBack: () => Navigator.maybePop(context),
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(21, 8, 21, 20),
              children: [
                GlassPanel(
                  shine: true,
                  light: true,
                  child: Row(
                    children: [
                      Container(
                        width: 37,
                        height: 37,
                        decoration: BoxDecoration(
                          color: const Color(0xFF80CEC4).withValues(alpha: .09),
                          borderRadius: BorderRadius.circular(13),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: .05),
                          ),
                        ),
                        child: const Center(
                          child: GlassGlyph(
                            'g958be4e99',
                            size: 20,
                            color: Color(0xFF80CEC4),
                          ),
                        ),
                      ),
                      const SizedBox(width: 11),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              s.localProfile,
                              style: accountText(15, weight: FontWeight.w600),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              last == null
                                  ? s.never
                                  : '${s.lastBackup} · ${material.formatMediumDate(last!)}',
                              style: accountText(
                                12,
                                family: 'Inter',
                                color: accountMutedColor(context),
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (records > 0)
                        Text(
                          '$records',
                          style: accountText(
                            13,
                            weight: FontWeight.w600,
                            color: accountLink(context),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                AccountGroup(
                  children: [
                    AccountCell(
                      title: s.categories,
                      glyph: 'gc3af42ae9',
                      tint: const Color(0xFFF7C47C),
                      onTap: () => _open(
                        GroupsPage(
                          db: widget.db,
                          labels: false,
                          hidden: widget.hidden,
                          category: widget.category,
                        ),
                      ),
                    ),
                    AccountCell(
                      title: s.labels,
                      glyph: 'gda397f7d6',
                      tint: const Color(0xFFBCA0FF),
                      onTap: () => _open(
                        GroupsPage(
                          db: widget.db,
                          labels: true,
                          hidden: widget.hidden,
                          category: widget.category,
                        ),
                      ),
                    ),
                    AccountCell(
                      title: s.backupRestore,
                      glyph: 'g09e56a951',
                      tint: const Color(0xFF8DBEFF),
                      onTap: () => _open(
                        BackupPage(
                          db: widget.db,
                          onChanged: widget.onChanged,
                          hidden: widget.hidden,
                        ),
                      ),
                    ),
                    AccountCell(
                      title: s.csvImportExport,
                      glyph: 'g0e6ab9029',
                      tint: const Color(0xFF80CEC4),
                      onTap: () => _open(
                        CsvPage(
                          db: widget.db,
                          onChanged: widget.onChanged,
                          hidden: widget.hidden,
                        ),
                      ),
                    ),
                    AccountCell(
                      title: s.dataHealth,
                      glyph: 'gcd00620c7',
                      tint: const Color(0xFFBCA0FF),
                      onTap: () => _open(
                        DataHealthPage(db: widget.db, hidden: widget.hidden),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                AccountSectionTitle(s.destructiveActions),
                AccountGroup(
                  children: [
                    AccountCell(
                      title: s.eraseAllData,
                      glyph: 'g2faa72663',
                      tint: Theme.of(context).colorScheme.error,
                      onTap: () => _open(
                        EraseDataPage(
                          db: widget.db,
                          onChanged: widget.onChanged,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Text(
                  s.manageYourMoneyOfflineYourRecordsStayOnThisDeviceKeepAnExternalBackupBeforeUninstalling,
                  style: accountText(
                    12.5,
                    family: 'Inter',
                    color: accountMutedColor(context),
                    spacing: .01,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Erase all data (106)
// ---------------------------------------------------------------------------

class EraseDataPage extends ConsumerWidget {
  final Ledger db;
  final Future<void> Function() onChanged;
  const EraseDataPage({super.key, required this.db, required this.onChanged});

  Future<void> _erase(BuildContext context, WidgetRef ref) async {
    final s = AppLocalizations.of(context);
    final first = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(s.eraseAllData),
        content: Text(s.eraseWarning),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(s.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(s.continueLabel),
          ),
        ],
      ),
    );
    if (first != true || !context.mounted) return;
    final controller = TextEditingController();
    var problem = false;
    final second = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, set) => AlertDialog(
          title: Text(s.eraseAllData),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(s.typeToConfirm),
              const SizedBox(height: 8),
              TextField(
                controller: controller,
                autofocus: true,
                decoration: InputDecoration(
                  labelText: s.erasePhrase,
                  errorText: problem ? s.eraseMismatch : null,
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(s.cancel),
            ),
            FilledButton(
              onPressed: () {
                if (controller.text.trim().toUpperCase() !=
                    s.erasePhrase.toUpperCase()) {
                  set(() => problem = true);
                  return;
                }
                Navigator.pop(ctx, true);
              },
              child: Text(s.eraseAllData),
            ),
          ],
        ),
      ),
    );
    controller.dispose();
    if (second != true || !context.mounted) return;
    try {
      if (!await requireAuthentication(context) || !context.mounted) return;
      await cancelAllNotifications();
      await eraseEverything(db);
      await discardProtectedRecovery();
      await clearLock();
      await StartupSkinHint.write(GlassSkin.ruby);
      ref.read(language.notifier).change('en');
      ref.read(appearance.notifier).change(ThemeMode.system);
      ref.read(glassSkin.notifier).change(GlassSkin.ruby);
      await onChanged();
      if (!context.mounted) return;
      Navigator.popUntil(context, (route) => route.isFirst);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(s.erased)));
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(s.eraseFailed)));
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = AppLocalizations.of(context);
    return AccountGlassPage(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 21),
            child: AccountTopBar(
              title: s.eraseAllData,
              onBack: () => Navigator.maybePop(context),
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(21, 8, 21, 20),
              children: [
                GlassPanel(
                  light: true,
                  shine: true,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.delete_forever_outlined,
                        color: Color(0xFFFF8797),
                        size: 30,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          s.eraseWarning,
                          style: accountText(
                            13,
                            family: 'Inter',
                            color: accountMutedColor(context),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                GlassAction(
                  text: s.eraseAllData,
                  danger: true,
                  leading: const GlassGlyph('g2faa72663', size: 20),
                  onPressed: () => _erase(context, ref),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class BackupPage extends StatefulWidget {
  final Ledger db;
  final Future<void> Function() onChanged;
  final Future<Uint8List?> Function()? pickBackup;
  final bool hidden;
  const BackupPage({
    super.key,
    required this.db,
    required this.onChanged,
    this.pickBackup,
    this.hidden = false,
  });
  @override
  State<BackupPage> createState() => _BackupPageState();
}

class _BackupPageState extends State<BackupPage> {
  AppLocalizations get s => AppLocalizations.of(context);
  DateTime? last;
  int records = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final rows = await widget.db.rows(
        "SELECT key,value FROM settings WHERE key IN ('last_backup','last_backup_records')",
      );
      final prefs = {for (final row in rows) row['key']: row['value']};
      if (!mounted) return;
      setState(() {
        final stamp = int.tryParse(prefs['last_backup'] as String? ?? '');
        last = stamp == null
            ? null
            : DateTime.fromMillisecondsSinceEpoch(stamp);
        records =
            int.tryParse(prefs['last_backup_records'] as String? ?? '') ?? 0;
      });
    } catch (_) {
      // A missing settings row simply means no backup has been made yet.
    }
  }

  Future<void> _open(Widget page) async {
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => page),
    );
    if (!mounted) return;
    await _load();
    if (changed == true) await widget.onChanged();
  }

  @override
  Widget build(BuildContext context) {
    final material = MaterialLocalizations.of(context);
    return AccountGlassPage(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 21),
            child: AccountTopBar(
              title: s.backupRestore,
              onBack: () => Navigator.maybePop(context),
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(21, 8, 21, 20),
              children: [
                GlassPanel(
                  shine: true,
                  light: true,
                  child: Row(
                    children: [
                      Container(
                        width: 37,
                        height: 37,
                        decoration: BoxDecoration(
                          color: const Color(0xFF80CEC4).withValues(alpha: .09),
                          borderRadius: BorderRadius.circular(13),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: .05),
                          ),
                        ),
                        child: const Center(
                          child: GlassGlyph(
                            'g09e56a951',
                            size: 20,
                            color: Color(0xFF80CEC4),
                          ),
                        ),
                      ),
                      const SizedBox(width: 11),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              s.lastBackup,
                              style: accountText(15, weight: FontWeight.w600),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              last == null
                                  ? s.never
                                  : '${material.formatMediumDate(last!)} · ${material.formatTimeOfDay(TimeOfDay.fromDateTime(last!))}',
                              style: accountText(
                                12,
                                family: 'Inter',
                                color: accountMutedColor(context),
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (records > 0)
                        Text(
                          '${s.records}: $records',
                          style: accountText(
                            12,
                            weight: FontWeight.w600,
                            color: accountLink(context),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                AccountSectionTitle(s.backupRestore),
                AccountGroup(
                  children: [
                    AccountCell(
                      title: s.exportBackup,
                      glyph: 'g66d57860e',
                      tint: const Color(0xFF8DBEFF),
                      onTap: () => _open(ExportBackupPage(db: widget.db)),
                    ),
                    AccountCell(
                      title: s.restoreBackup,
                      glyph: 'g53f2fe848',
                      tint: const Color(0xFFBCA0FF),
                      onTap: () => _open(
                        RestoreBackupPage(
                          db: widget.db,
                          hidden: widget.hidden,
                          pickBackup: widget.pickBackup,
                          onChanged: widget.onChanged,
                        ),
                      ),
                    ),
                    AccountCell(
                      title: s.restoreRecoveryCopy,
                      subtitle: s.recoveryCopyHelp,
                      glyph: 'gf5ee881c2',
                      tint: const Color(0xFFF7C47C),
                      onTap: () => _open(
                        RecoveryCopyPage(
                          db: widget.db,
                          hidden: widget.hidden,
                          onChanged: widget.onChanged,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                GlassAction(
                  text: s.exportBackup,
                  leading: const GlassGlyph('g09e56a951', size: 20),
                  onPressed: () => _open(ExportBackupPage(db: widget.db)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Export backup (094) and backup saved (095)
// ---------------------------------------------------------------------------

class ExportBackupPage extends StatefulWidget {
  final Ledger db;

  /// Test seam for the native save dialog. Production uses [saveBackupDocument].
  final Future<Uri?> Function(Uint8List bytes)? saveBackup;
  const ExportBackupPage({super.key, required this.db, this.saveBackup});
  @override
  State<ExportBackupPage> createState() => _ExportBackupPageState();
}

class _ExportBackupPageState extends State<ExportBackupPage> {
  AppLocalizations get s => AppLocalizations.of(context);
  final password = TextEditingController(), confirm = TextEditingController();
  bool protect = false, busy = false;
  String? error;

  @override
  void dispose() {
    password.dispose();
    confirm.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (busy) return;
    if (protect) {
      if (password.text.length < 6) {
        setState(() => error = s.passwordRequired);
        return;
      }
      if (password.text != confirm.text) {
        setState(() => error = s.passwordMismatch);
        return;
      }
    }
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final now = DateTime.now();
      final count = await exportVerifiedBackup(
        widget.db,
        password: protect ? password.text : null,
        created: now,
        save: (bytes) =>
            widget.saveBackup?.call(bytes) ??
            saveBackupDocument(
              dialogTitle: s.saveBackup,
              fileName: 'paisaro-${_fileStamp(now)}.paisaro',
              bytes: bytes,
            ),
      );
      if (count == null || !mounted) return;
      await Navigator.pushReplacement(
        context,
        MaterialPageRoute<bool>(
          builder: (_) => BackupSavedPage(created: now, records: count),
        ),
      );
    } on BackupException catch (e) {
      if (!mounted) return;
      final retry = await Navigator.push<bool>(
        context,
        MaterialPageRoute(
          builder: (_) =>
              BackupErrorPage(message: backupErrorText(s, e), onRetry: true),
        ),
      );
      if (retry == true && mounted) {
        setState(() => busy = false);
        await _save();
      }
    } catch (_) {
      if (mounted) setState(() => error = s.backupFailed);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final skin = accountSkin(context);
    return AccountGlassPage(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 21),
            child: AccountTopBar(
              title: s.exportBackup,
              onBack: () => Navigator.maybePop(context),
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(21, 8, 21, 20),
              children: [
                Center(
                  child: Container(
                    width: 78,
                    height: 78,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          skin.accent.withValues(alpha: .59),
                          skin.accent.withValues(alpha: .11),
                        ],
                      ),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: .2),
                      ),
                    ),
                    child: const Center(
                      child: GlassGlyph('g09e56a951', size: 35),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  s.exportBackup,
                  textAlign: TextAlign.center,
                  style: accountText(25, weight: FontWeight.w600, spacing: -.8),
                ),
                const SizedBox(height: 8),
                Text(
                  s.backupSensitive,
                  textAlign: TextAlign.center,
                  style: accountText(
                    13.5,
                    family: 'Inter',
                    color: accountMutedColor(context),
                  ).copyWith(height: 1.55),
                ),
                const SizedBox(height: 20),
                GlassPanel(
                  light: true,
                  child: Column(
                    children: [
                      Material(
                        type: MaterialType.transparency,
                        child: SwitchListTile(
                          activeTrackColor: GlassScope.of(context).skin.accent,
                          activeThumbColor: Colors.white,
                          contentPadding: EdgeInsets.zero,
                          title: Text(
                            s.protectWithPassword,
                            style: accountText(14, weight: FontWeight.w600),
                          ),
                          subtitle: Text(
                            s.backupSensitive,
                            style: accountText(
                              12,
                              family: 'Inter',
                              color: accountMutedColor(context),
                            ),
                          ),
                          value: protect,
                          onChanged: busy
                              ? null
                              : (value) => setState(() => protect = value),
                        ),
                      ),
                      if (protect) ...[
                        TextField(
                          controller: password,
                          obscureText: true,
                          enabled: !busy,
                          decoration: InputDecoration(
                            labelText: s.backupPassword,
                          ),
                        ),
                        const SizedBox(height: 8),
                        TextField(
                          controller: confirm,
                          obscureText: true,
                          enabled: !busy,
                          decoration: InputDecoration(
                            labelText: s.confirmPassword,
                          ),
                        ),
                      ],
                      if (error != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Text(
                            error!,
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.error,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                GlassAction(
                  text: s.saveBackup,
                  busy: busy,
                  leading: const GlassGlyph('g38e28494f', size: 20),
                  onPressed: busy ? null : _save,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class BackupSavedPage extends StatelessWidget {
  final DateTime created;
  final int records;
  const BackupSavedPage({
    super.key,
    required this.created,
    required this.records,
  });

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    final material = MaterialLocalizations.of(context);
    return AccountGlassPage(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 21),
            child: AccountTopBar(
              title: s.backupSaved,
              onBack: () => Navigator.maybePop(context),
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(21, 8, 21, 20),
              children: [
                const SizedBox(height: 10),
                Center(
                  child: Container(
                    width: 92,
                    height: 92,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: const Color(0xFF77E6B6).withValues(alpha: .12),
                      border: Border.all(
                        color: const Color(0xFF77E6B6).withValues(alpha: .4),
                      ),
                    ),
                    child: const Center(
                      child: Icon(
                        Icons.check_rounded,
                        size: 46,
                        color: Color(0xFF77E6B6),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  s.backupSaved,
                  textAlign: TextAlign.center,
                  style: accountText(25, weight: FontWeight.w600, spacing: -.8),
                ),
                const SizedBox(height: 8),
                Text(
                  '${material.formatMediumDate(created)} · ${material.formatTimeOfDay(TimeOfDay.fromDateTime(created))}',
                  textAlign: TextAlign.center,
                  style: accountText(
                    13.5,
                    family: 'Inter',
                    color: accountMutedColor(context),
                  ),
                ),
                const SizedBox(height: 18),
                GlassPanel(
                  light: true,
                  child: Row(
                    children: [
                      Expanded(child: _metric(context, s.records, '$records')),
                      Container(
                        width: 1,
                        height: 34,
                        color: Colors.white.withValues(alpha: .08),
                      ),
                      Expanded(
                        child: _metric(
                          context,
                          s.backup,
                          s.saved,
                          alignEnd: true,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                GlassAction(
                  text: s.close,
                  leading: const GlassGlyph('g38e28494f', size: 20),
                  onPressed: () => Navigator.pop(context, true),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _metric(
    BuildContext context,
    String label,
    String value, {
    bool alignEnd = false,
  }) => Column(
    crossAxisAlignment: alignEnd
        ? CrossAxisAlignment.end
        : CrossAxisAlignment.start,
    children: [
      Text(
        label,
        style: accountText(
          12.5,
          family: 'Inter',
          color: accountMutedColor(context),
        ),
      ),
      const SizedBox(height: 3),
      Text(value, style: accountText(16.5, weight: FontWeight.w600)),
    ],
  );
}

// ---------------------------------------------------------------------------
// Open backup (096), restore preview (097) and recovery copy (098)
// ---------------------------------------------------------------------------

class RestoreBackupPage extends StatefulWidget {
  final Ledger db;
  final bool hidden;
  final Future<Uint8List?> Function()? pickBackup;
  final Future<void> Function() onChanged;
  const RestoreBackupPage({
    super.key,
    required this.db,
    required this.onChanged,
    this.pickBackup,
    this.hidden = false,
  });
  @override
  State<RestoreBackupPage> createState() => _RestoreBackupPageState();
}

class _RestoreBackupPageState extends State<RestoreBackupPage> {
  AppLocalizations get s => AppLocalizations.of(context);
  final password = TextEditingController();
  Uint8List? bytes;
  bool busy = false, needsPassword = false;
  String? error;

  @override
  void dispose() {
    password.dispose();
    super.dispose();
  }

  Future<void> _pick() async {
    if (busy) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final picked = await (widget.pickBackup?.call() ?? _pickBytes(s));
      if (picked == null || !mounted) return;
      bytes = picked;
      password.clear();
      needsPassword = false;
      await _decode();
    } on BackupException catch (e) {
      if (mounted) {
        setState(
          () =>
              error = e.code == 'size' ? s.backupTooLarge : s.backupAccessError,
        );
      }
    } catch (_) {
      if (mounted) setState(() => error = s.backupAccessError);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _decode({String? pass}) async {
    final source = bytes;
    if (source == null) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final data = await decodeBackup(source, password: pass);
      if (!mounted) return;
      final preview = validateSnapshot(data);
      final restored = await Navigator.push<bool>(
        context,
        MaterialPageRoute(
          builder: (_) => RestorePreviewPage(
            db: widget.db,
            hidden: widget.hidden,
            data: data,
            preview: preview,
            legacy: data['integrity'] == null,
            onChanged: widget.onChanged,
          ),
        ),
      );
      if (restored == true && mounted) Navigator.pop(context, true);
    } on BackupException catch (e) {
      if (!mounted) return;
      if (e.code == 'password') {
        setState(() => needsPassword = true);
        if (pass != null) {
          password.clear();
          FocusScope.of(context).unfocus();
          await Navigator.push<bool>(
            context,
            MaterialPageRoute(
              builder: (_) => BackupErrorPage(
                message: backupErrorText(s, e),
                onRetry: true,
              ),
            ),
          );
        }
      } else {
        final retry = await Navigator.push<bool>(
          context,
          MaterialPageRoute(
            builder: (_) =>
                BackupErrorPage(message: backupErrorText(s, e), onRetry: true),
          ),
        );
        if (retry == true && mounted) {
          setState(() => busy = false);
          await _pick();
        }
      }
    } catch (_) {
      if (mounted) setState(() => error = s.backupAccessError);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final skin = accountSkin(context);
    return AccountGlassPage(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 21),
            child: AccountTopBar(
              title: s.restoreBackup,
              onBack: () => Navigator.maybePop(context),
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(21, 8, 21, 20),
              children: [
                Center(
                  child: Container(
                    width: 78,
                    height: 78,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          skin.accent.withValues(alpha: .59),
                          skin.accent.withValues(alpha: .11),
                        ],
                      ),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: .2),
                      ),
                    ),
                    child: const Center(
                      child: GlassGlyph('g53f2fe848', size: 35),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  s.restoreBackup,
                  textAlign: TextAlign.center,
                  style: accountText(25, weight: FontWeight.w600, spacing: -.8),
                ),
                const SizedBox(height: 8),
                Text(
                  s.restoreWarning,
                  textAlign: TextAlign.center,
                  style: accountText(
                    13.5,
                    family: 'Inter',
                    color: accountMutedColor(context),
                  ).copyWith(height: 1.55),
                ),
                const SizedBox(height: 18),
                if (needsPassword) ...[
                  GlassPanel(
                    light: true,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          s.enterBackupPassword,
                          style: accountText(14, weight: FontWeight.w600),
                        ),
                        const SizedBox(height: 8),
                        TextField(
                          controller: password,
                          obscureText: true,
                          autofocus: true,
                          decoration: InputDecoration(
                            labelText: s.backupPassword,
                          ),
                        ),
                        const SizedBox(height: 10),
                        FilledButton(
                          onPressed: busy
                              ? null
                              : () => _decode(pass: password.text),
                          child: Text(s.unlock),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                ],
                if (error != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Text(
                      error!,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ),
                if (busy) const LinearProgressIndicator(),
                GlassAction(
                  text: s.chooseFile,
                  busy: busy,
                  leading: const GlassGlyph('g81e4f7248', size: 20),
                  onPressed: busy ? null : _pick,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class RestorePreviewPage extends StatefulWidget {
  final Ledger db;
  final bool hidden;
  final Map<String, dynamic> data;
  final BackupPreview preview;
  final bool legacy;
  final Future<void> Function() onChanged;
  const RestorePreviewPage({
    super.key,
    required this.db,
    required this.hidden,
    required this.data,
    required this.preview,
    required this.onChanged,
    this.legacy = false,
  });
  @override
  State<RestorePreviewPage> createState() => _RestorePreviewPageState();
}

class _RestorePreviewPageState extends State<RestorePreviewPage> {
  AppLocalizations get s => AppLocalizations.of(context);
  bool busy = false;

  Future<void> _restore() async {
    if (busy) return;
    setState(() => busy = true);
    try {
      if (!await requireAuthentication(context) || !mounted) return;
      try {
        await saveProtectedRecovery(await snapshot(widget.db));
      } catch (_) {
        throw const BackupException('recovery');
      }
      await restoreVerifiedBackup(widget.db, widget.data);
      final skinRows = await widget.db.query(
        "SELECT value FROM settings WHERE key='glass_skin'",
      );
      await StartupSkinHint.syncFromValue(
        skinRows.firstOrNull?['value'] as String?,
      );
      await widget.onChanged();
      if (mounted) Navigator.pop(context, true);
    } on BackupException catch (e) {
      if (!mounted) return;
      final retry = await Navigator.push<bool>(
        context,
        MaterialPageRoute(
          builder: (_) => BackupErrorPage(message: backupErrorText(s, e)),
        ),
      );
      if (retry == true && mounted) _restore();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(s.restoreRefreshFailed)));
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final material = MaterialLocalizations.of(context);
    final preview = widget.preview;
    return AccountGlassPage(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 21),
            child: AccountTopBar(
              title: s.restorePreview,
              onBack: () => Navigator.maybePop(context),
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(21, 8, 21, 20),
              children: [
                GlassPanel(
                  shine: true,
                  light: true,
                  child: Column(
                    children: [
                      _detail(
                        context,
                        s.backupDate,
                        material.formatMediumDate(
                          DateTime.fromMillisecondsSinceEpoch(preview.created),
                        ),
                      ),
                      _detail(context, s.records, '${preview.total}'),
                      _detail(context, s.databaseSchema, '${preview.schema}'),
                      _detail(
                        context,
                        s.netLedger,
                        widget.hidden ? '••••' : rupees(preview.netPaise),
                      ),
                    ],
                  ),
                ),
                if (widget.legacy) ...[
                  const SizedBox(height: 12),
                  Text(
                    s.backupLegacyWarning,
                    style: accountText(
                      12.5,
                      family: 'Inter',
                      color: accountMutedColor(context),
                    ),
                  ),
                ],
                const SizedBox(height: 14),
                Text(
                  s.restoreWarning,
                  style: accountText(
                    13,
                    family: 'Inter',
                    color: Theme.of(context).colorScheme.error,
                  ),
                ),
                const SizedBox(height: 12),
                GlassPanel(
                  light: true,
                  child: Row(
                    children: [
                      const Icon(Icons.shield_outlined, size: 20),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(s.saveSafetyCopy, style: accountText(13)),
                      ),
                      const Icon(
                        Icons.check_circle_outline,
                        size: 18,
                        color: Color(0xFF77E6B6),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                GlassAction(
                  text: s.restoreNow,
                  busy: busy,
                  leading: const GlassGlyph('g38e28494f', size: 20),
                  onPressed: busy ? null : _restore,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _detail(BuildContext context, String label, String value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: accountText(
              12.5,
              family: 'Inter',
              color: accountMutedColor(context),
            ),
          ),
        ),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: accountText(14, weight: FontWeight.w600, spacing: -.28),
          ),
        ),
      ],
    ),
  );
}

class RecoveryCopyPage extends StatefulWidget {
  final Ledger db;
  final bool hidden;
  final Future<void> Function() onChanged;
  const RecoveryCopyPage({
    super.key,
    required this.db,
    required this.onChanged,
    this.hidden = false,
  });
  @override
  State<RecoveryCopyPage> createState() => _RecoveryCopyPageState();
}

class _RecoveryCopyPageState extends State<RecoveryCopyPage> {
  AppLocalizations get s => AppLocalizations.of(context);
  bool busy = false;
  String? error;

  Future<void> _open() async {
    if (busy) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final data = await readProtectedRecovery();
      if (!mounted) return;
      final preview = validateSnapshot(data);
      final restored = await Navigator.push<bool>(
        context,
        MaterialPageRoute(
          builder: (_) => RestorePreviewPage(
            db: widget.db,
            hidden: widget.hidden,
            data: data,
            preview: preview,
            legacy: data['integrity'] == null,
            onChanged: widget.onChanged,
          ),
        ),
      );
      if (restored == true && mounted) Navigator.pop(context, true);
    } on BackupException catch (e) {
      if (!mounted) return;
      final retry = await Navigator.push<bool>(
        context,
        MaterialPageRoute(
          builder: (_) => BackupErrorPage(message: backupErrorText(s, e)),
        ),
      );
      if (retry == true && mounted) _open();
    } catch (_) {
      if (mounted) setState(() => error = s.backupRecoveryError);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AccountGlassPage(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 21),
            child: AccountTopBar(
              title: s.restoreRecoveryCopy,
              onBack: () => Navigator.maybePop(context),
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(21, 8, 21, 20),
              children: [
                GlassPanel(
                  shine: true,
                  light: true,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.history,
                        color: Color(0xFFF7C47C),
                        size: 26,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          s.recoveryCopyHelp,
                          style: accountText(
                            13,
                            family: 'Inter',
                            color: accountMutedColor(context),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                if (error != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Text(
                      error!,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ),
                if (busy) ...[
                  const SizedBox(height: 12),
                  const LinearProgressIndicator(),
                ],
                const SizedBox(height: 18),
                GlassAction(
                  text: s.restoreRecoveryCopy,
                  busy: busy,
                  leading: const GlassGlyph('gf5ee881c2', size: 20),
                  onPressed: busy ? null : _open,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Backup error (107)
// ---------------------------------------------------------------------------

class BackupErrorPage extends StatelessWidget {
  final String message;
  final bool onRetry;
  const BackupErrorPage({
    super.key,
    required this.message,
    this.onRetry = false,
  });

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    return AccountGlassPage(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 21),
            child: AccountTopBar(
              title: s.backupRestore,
              onBack: () => Navigator.maybePop(context, false),
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(21, 8, 21, 20),
              children: [
                const SizedBox(height: 10),
                Center(
                  child: Container(
                    width: 92,
                    height: 92,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: const Color(0xFFFF8797).withValues(alpha: .12),
                      border: Border.all(
                        color: const Color(0xFFFF8797).withValues(alpha: .4),
                      ),
                    ),
                    child: const Center(
                      child: Icon(
                        Icons.error_outline,
                        size: 44,
                        color: Color(0xFFFF8797),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  s.backupRestore,
                  textAlign: TextAlign.center,
                  style: accountText(25, weight: FontWeight.w600, spacing: -.8),
                ),
                const SizedBox(height: 10),
                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: accountText(
                    13.5,
                    family: 'Inter',
                    color: accountMutedColor(context),
                  ).copyWith(height: 1.55),
                ),
                const SizedBox(height: 20),
                if (onRetry)
                  GlassAction(
                    text: s.retry,
                    leading: const GlassGlyph('gf03a8df64', size: 20),
                    onPressed: () => Navigator.pop(context, true),
                  ),
                const SizedBox(height: 10),
                TextButton(
                  onPressed: () => Navigator.pop(context, false),
                  child: Text(s.close),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

String backupErrorText(AppLocalizations s, BackupException error) =>
    switch (error.code) {
      'password' => s.wrongPassword,
      'version' => s.unsupportedVersion,
      'integrity' => s.backupIntegrityError,
      'incomplete' => s.backupIncomplete,
      'access' => s.backupAccessError,
      'recovery' => s.backupRecoveryError,
      'currency' => s.currencyUnsupported,
      'write' => s.backupWriteError,
      _ => s.invalidBackup,
    };

// ---------------------------------------------------------------------------
// CSV import and export
// ---------------------------------------------------------------------------

class CsvPage extends StatefulWidget {
  final Ledger db;
  final Future<void> Function() onChanged;
  final bool hidden;
  final DateTimeRange? initialRange;
  final int? initialAccount;
  final HistoryScope? initialScope;
  final VoidCallback? onHistory;
  final Future<Uint8List?> Function()? pickCsv;
  const CsvPage({
    this.pickCsv,
    super.key,
    required this.db,
    required this.onChanged,
    this.hidden = false,
    this.initialRange,
    this.initialAccount,
    this.initialScope,
    this.onHistory,
  });
  @override
  State<CsvPage> createState() => _CsvPageState();
}

class _CsvPageState extends State<CsvPage> {
  AppLocalizations get s => AppLocalizations.of(context);
  CsvTable? table;
  CsvColumnMap? map;
  CsvPlan? plan;
  bool busy = false;
  String? error;
  int version = 0;
  final accounts = <int, String>{};
  final categories = <int, String>{};
  final labels = <int, String>{};
  DateTimeRange? exportRange;
  int? exportAccount;
  HistoryScope? exportScope;

  @override
  void initState() {
    super.initState();
    exportScope = widget.initialScope;
    exportRange =
        widget.initialRange ??
        (widget.initialScope?.start == null || widget.initialScope?.end == null
            ? null
            : DateTimeRange(
                start: widget.initialScope!.start!,
                // Report scopes store an exclusive end; the picker is inclusive.
                end: widget.initialScope!.end!.subtract(
                  const Duration(days: 1),
                ),
              ));
    exportAccount = widget.initialAccount ?? widget.initialScope?.account;
    _loadLookups();
  }

  Future<void> _loadLookups() async {
    final a = await widget.db.rows(
      'SELECT id,name FROM accounts ORDER BY name',
    );
    final c = await widget.db.rows(
      'SELECT id,name FROM categories ORDER BY name',
    );
    final l = await widget.db.rows('SELECT id,name FROM labels ORDER BY name');
    if (!mounted) return;
    setState(() {
      accounts
        ..clear()
        ..addEntries(
          a.map((r) => MapEntry(r['id'] as int, r['name'] as String)),
        );
      categories
        ..clear()
        ..addEntries(
          c.map((r) => MapEntry(r['id'] as int, r['name'] as String)),
        );
      labels
        ..clear()
        ..addEntries(
          l.map((r) => MapEntry(r['id'] as int, r['name'] as String)),
        );
    });
  }

  Future<void> _pick() async {
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final bytes =
          await (widget.pickCsv?.call() ??
              _pickBytes(s, maxBytes: maxCsvBytes));
      if (bytes == null || !mounted) return;
      setState(() {
        version++;
        table = null;
        map = null;
        plan = null;
      });
      final parsed = await parseCsvBytes(bytes);
      if (!mounted) return;
      if (parsed.headers.isEmpty) {
        setState(() => error = s.noRows);
        return;
      }
      setState(() {
        table = parsed;
        map = CsvColumnMap.detect(parsed.headers);
        plan = null;
        error = null;
      });
      await _recompute();
    } on JsonInsteadOfCsv {
      if (!mounted) return;
      final message = s.localeName.startsWith('hi')
          ? 'यह JSON फ़ाइल है। CSV चुनें या बैकअप के लिए “${s.restoreBackup}” इस्तेमाल करें।'
          : 'This is a JSON file. Choose a CSV file or use “${s.restoreBackup}” for a backup.';
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
    } on CsvLimitException {
      if (mounted) setState(() => error = s.csvTooLarge);
    } on BackupException catch (e) {
      if (mounted) {
        setState(() => error = e.code == 'size' ? s.csvTooLarge : s.csvFailed);
      }
    } on FormatException {
      if (mounted) setState(() => error = s.csvEncodingError);
    } catch (_) {
      if (mounted) setState(() => error = s.csvFailed);
    } finally {
      if (mounted) {
        setState(() {
          busy = false;
          if (error != null) {
            version++;
            table = null;
            map = null;
            plan = null;
          }
        });
      }
    }
  }

  Future<void> _recompute() async {
    final current = table;
    final mapping = map;
    if (current == null || mapping == null) return;
    // Do not offer the previous mapping while a new preview is pending.
    final marker = ++version;
    setState(() => plan = null);
    if (!mapping.complete) return;
    try {
      final result = await planCsv(widget.db, current, mapping);
      if (!mounted || marker != version) return;
      setState(() {
        plan = result;
        error = null;
      });
    } catch (_) {
      if (mounted && marker == version) setState(() => error = s.csvFailed);
    }
  }

  String _scopeSummary() {
    final scope = exportScope;
    if (scope == null) return '';
    return [
      if (scope.query.trim().isNotEmpty) '“${scope.query.trim()}”',
      if (scope.kind != null) scope.kind!,
      if (scope.category != null) categories[scope.category] ?? '',
      if (scope.label != null) labels[scope.label] ?? '',
      if (scope.minimum != null) '≥ ${rupees(scope.minimum!)}',
      if (scope.maximum != null) '≤ ${rupees(scope.maximum!)}',
    ].where((part) => part.isNotEmpty).join(' · ');
  }

  Future<void> _export() async {
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final scope = exportScope;
      final csv = scope == null
          ? await exportCsv(
              widget.db,
              start: exportRange?.start,
              end: exportRange == null
                  ? null
                  : DateTime(
                      exportRange!.end.year,
                      exportRange!.end.month,
                      exportRange!.end.day + 1,
                    ),
              account: exportAccount,
            )
          : await exportHistoryScope(
              widget.db,
              HistoryScope(
                query: scope.query,
                kind: scope.kind,
                account: exportAccount,
                category: scope.category,
                label: scope.label,
                minimum: scope.minimum,
                maximum: scope.maximum,
                start: exportRange?.start ?? scope.start,
                end: exportRange == null
                    ? scope.end
                    : DateTime(
                        exportRange!.end.year,
                        exportRange!.end.month,
                        exportRange!.end.day + 1,
                      ),
              ),
            );
      final uri = await FilePicker.saveFile(
        dialogTitle: s.exportCsv,
        fileName: 'paisaro-${_fileStamp(DateTime.now())}.csv',
        bytes: utf8.encode(csv),
        mimeType: 'text/csv',
      );
      if (uri == null || !mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(s.csvExported)));
    } catch (_) {
      if (mounted) setState(() => error = s.csvFailed);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _apply() async {
    final current = plan;
    if (current == null || current.valid.isEmpty) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(s.importCsv),
        content: Text(
          '${s.validRows}: ${current.valid.length}\n'
          '${s.duplicateRows}: ${current.duplicates}\n'
          '${s.invalidRows}: ${current.invalid.length}\n\n'
          '${s.importConfirm}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(s.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(s.applyImport),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => busy = true);
    try {
      final added = await applyCsv(widget.db, current.valid);
      await widget.onChanged();
      if (!mounted) return;
      setState(() {
        table = null;
        map = null;
        plan = null;
      });
      final action = await Navigator.push<String>(
        context,
        MaterialPageRoute(
          builder: (_) => CsvImportSummaryPage(
            added: added,
            duplicates: current.duplicates,
            invalid: current.invalid.length,
            canViewHistory: widget.onHistory != null,
          ),
        ),
      );
      if (!mounted) return;
      if (action == 'history') {
        widget.onHistory?.call();
        if (mounted) Navigator.maybePop(context);
      }
    } catch (_) {
      if (mounted) setState(() => error = s.csvFailed);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  String _issue(String code) => switch (code) {
    'date' => s.csvDate,
    'amount' => s.csvAmount,
    'type' => s.csvType,
    'account' => s.csvAccount,
    'archived' => s.csvArchived,
    'destination' => s.csvDestination,
    'sameLedger' => s.csvSameLedger,
    _ => s.csvCategory,
  };

  InputDecoration _fieldStyle(String label) {
    final scope = GlassScope.of(context);
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(color: scope.hairline),
    );
    return InputDecoration(
      labelText: label,
      labelStyle: glassText(14, color: scope.secondaryInk),
      floatingLabelStyle: glassText(16, color: scope.link),
      filled: true,
      fillColor: scope.ink.withValues(alpha: .04),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      enabledBorder: border,
      focusedBorder: border.copyWith(borderSide: BorderSide(color: scope.link)),
    );
  }

  Widget _mappingRow(String label, int? current, void Function(int?) update) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: DropdownButtonFormField<int?>(
          key: ValueKey('$label-$current-${table?.hashCode}'),
          initialValue: current,
          isExpanded: true,
          decoration: _fieldStyle(label),
          style: glassText(15, color: GlassScope.of(context).ink),
          dropdownColor: GlassScope.of(context).light
              ? Colors.white
              : GlassScope.of(context).skin.paper,
          hint: Text(
            s.ignore,
            style: glassText(15, color: GlassScope.of(context).ink),
          ),
          items: [
            DropdownMenuItem<int?>(value: null, child: Text(s.ignore)),
            for (var i = 0; i < (table?.headers.length ?? 0); i++)
              DropdownMenuItem<int?>(
                value: i,
                child: Text(
                  table!.headers[i].isEmpty ? '${i + 1}' : table!.headers[i],
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
          ],
          onChanged: busy
              ? null
              : (v) {
                  update(v);
                  _recompute();
                },
        ),
      );

  @override
  Widget build(BuildContext context) {
    final scope = GlassScope.of(context);
    final accent = scope.light ? scope.link : scope.skin.accent;
    final primary = FilledButton.styleFrom(
      backgroundColor: accent,
      foregroundColor: Colors.white,
      disabledBackgroundColor: scope.ink.withValues(alpha: .08),
      disabledForegroundColor: scope.secondaryInk,
      minimumSize: const Size(0, 52),
      shape: const StadiumBorder(),
    );
    final secondary = OutlinedButton.styleFrom(
      foregroundColor: scope.link,
      minimumSize: const Size(0, 52),
      side: BorderSide(color: scope.link.withValues(alpha: .4)),
      shape: const StadiumBorder(),
    );
    final material = MaterialLocalizations.of(context);
    final currentTable = table;
    final currentMap = map;
    final currentPlan = plan;
    return AccountGlassPage(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 21),
            child: AccountTopBar(
              title:
                  MediaQuery.textScalerOf(context).scale(18) * 12 >
                      MediaQuery.sizeOf(context).width - 138
                  ? 'CSV'
                  : s.csvImportExport,
              onBack: () => Navigator.maybePop(context),
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
              children: [
                if (error != null) ...[
                  GlassPanel(
                    light: true,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.error_outline,
                          color: Theme.of(context).colorScheme.error,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            error!,
                            style: accountText(
                              12.5,
                              family: 'Inter',
                              color: Theme.of(context).colorScheme.error,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                ],
                AccountSectionTitle(s.exportCsv),
                GlassPanel(
                  light: true,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (_scopeSummary().isNotEmpty) ...[
                        Text(
                          '${s.filters}: ${_scopeSummary()}',
                          style: accountMuted(context, 12),
                        ),
                        const SizedBox(height: 8),
                      ],
                      OutlinedButton.icon(
                        style: secondary,
                        icon: const Icon(Icons.date_range),
                        label: Text(
                          exportRange == null
                              ? '${s.dateRange} · ${s.all}'
                              : '${material.formatShortDate(exportRange!.start)} – ${material.formatShortDate(exportRange!.end)}',
                        ),
                        onPressed: () async {
                          final picked = await showDateRangePicker(
                            context: context,
                            firstDate: DateTime(1900),
                            lastDate: DateTime(2200),
                            initialDateRange: exportRange,
                          );
                          if (picked != null && mounted) {
                            setState(() => exportRange = picked);
                          }
                        },
                      ),
                      const SizedBox(height: 16),
                      DropdownButtonFormField<int>(
                        key: ValueKey(exportAccount),
                        initialValue: exportAccount ?? 0,
                        isExpanded: true,
                        decoration: _fieldStyle(s.account),
                        style: glassText(15, color: scope.ink),
                        dropdownColor: scope.light
                            ? Colors.white
                            : scope.skin.paper,
                        items: [
                          DropdownMenuItem(value: 0, child: Text(s.all)),
                          for (final entry in accounts.entries)
                            DropdownMenuItem(
                              value: entry.key,
                              child: Text(
                                entry.value,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                        ],
                        onChanged: (v) =>
                            setState(() => exportAccount = v == 0 ? null : v),
                      ),
                      const SizedBox(height: 16),
                      FilledButton.icon(
                        style: primary,
                        onPressed: busy ? null : _export,
                        icon: const Icon(Icons.download),
                        label: Text(s.exportCsv),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                AccountSectionTitle(s.importCsv),
                GlassPanel(
                  light: true,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      OutlinedButton.icon(
                        style: secondary,
                        onPressed: busy ? null : _pick,
                        icon: const Icon(Icons.upload),
                        label: Text(s.chooseFile),
                      ),
                      if (busy) ...[
                        const SizedBox(height: 8),
                        LinearProgressIndicator(color: scope.link),
                      ],
                      if (currentTable != null && currentMap != null) ...[
                        const SizedBox(height: 24),
                        Text(
                          s.columnMapping,
                          style: accountText(13, weight: FontWeight.w600),
                        ),
                        const SizedBox(height: 16),
                        _mappingRow(
                          s.dateColumn,
                          currentMap.date,
                          (v) => currentMap.date = v,
                        ),
                        _mappingRow(
                          s.timeColumn,
                          currentMap.time,
                          (v) => currentMap.time = v,
                        ),
                        _mappingRow(
                          s.typeColumn,
                          currentMap.type,
                          (v) => currentMap.type = v,
                        ),
                        _mappingRow(
                          s.amountColumn,
                          currentMap.amount,
                          (v) => currentMap.amount = v,
                        ),
                        _mappingRow(
                          s.accountColumn,
                          currentMap.account,
                          (v) => currentMap.account = v,
                        ),
                        _mappingRow(
                          s.destinationColumn,
                          currentMap.destination,
                          (v) => currentMap.destination = v,
                        ),
                        _mappingRow(
                          s.categoryColumn,
                          currentMap.category,
                          (v) => currentMap.category = v,
                        ),
                        _mappingRow(
                          s.labelsColumn,
                          currentMap.labels,
                          (v) => currentMap.labels = v,
                        ),
                        _mappingRow(
                          s.noteColumn,
                          currentMap.note,
                          (v) => currentMap.note = v,
                        ),
                        if (!currentMap.complete)
                          Text(
                            s.columnMappingRequired,
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.error,
                            ),
                          ),
                      ],
                    ],
                  ),
                ),
                if (currentPlan != null) ...[
                  const SizedBox(height: 24),
                  AccountSectionTitle(s.restorePreview),
                  GlassPanel(
                    light: true,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (final (label, value) in [
                          (s.rowsTotal, currentPlan.total),
                          (s.validRows, currentPlan.valid.length),
                          (s.duplicateRows, currentPlan.duplicates),
                          (s.invalidRows, currentPlan.invalid.length),
                        ])
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 4),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    label,
                                    style: accountMuted(context, 14),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Text(
                                  '$value',
                                  style: accountText(
                                    15,
                                    weight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        Divider(height: 24, color: scope.hairline),
                        for (final record in currentPlan.valid.take(10))
                          ListTile(
                            dense: true,
                            title: Text(
                              '${material.formatShortDate(record.date)} · ${accounts[record.account] ?? record.account}',
                            ),
                            subtitle: Text(
                              record.kind == 'transfer'
                                  ? '${s.transfer} → ${accounts[record.destination] ?? record.destination}'
                                  : categories[record.category] ?? record.note,
                            ),
                            trailing: MoneyText(
                              widget.hidden ? '••••' : rupees(record.amount),
                            ),
                          ),
                        for (final issue in currentPlan.invalid.take(15))
                          ListTile(
                            dense: true,
                            leading: const Icon(Icons.error_outline),
                            title: Text('${s.invalidRow} ${issue.row}'),
                            subtitle: Text(_issue(issue.code)),
                          ),
                        const SizedBox(height: 8),
                        FilledButton.icon(
                          style: primary,
                          onPressed: busy || currentPlan.valid.isEmpty
                              ? null
                              : _apply,
                          icon: const Icon(Icons.check),
                          label: Text(s.applyImport),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// CSV import summary (103)
// ---------------------------------------------------------------------------

class CsvImportSummaryPage extends StatelessWidget {
  final int added, duplicates, invalid;
  final bool canViewHistory;
  const CsvImportSummaryPage({
    super.key,
    required this.added,
    required this.duplicates,
    required this.invalid,
    this.canViewHistory = false,
  });

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    return AccountGlassPage(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 21),
            child: AccountTopBar(
              title: s.importSummary,
              onBack: () => Navigator.maybePop(context),
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(21, 8, 21, 20),
              children: [
                const SizedBox(height: 10),
                Center(
                  child: Container(
                    width: 92,
                    height: 92,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: const Color(0xFF77E6B6).withValues(alpha: .12),
                      border: Border.all(
                        color: const Color(0xFF77E6B6).withValues(alpha: .4),
                      ),
                    ),
                    child: const Center(
                      child: Icon(
                        Icons.check_rounded,
                        size: 46,
                        color: Color(0xFF77E6B6),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  s.importSummary,
                  textAlign: TextAlign.center,
                  style: accountText(25, weight: FontWeight.w600, spacing: -.8),
                ),
                const SizedBox(height: 8),
                Text(
                  s.csvImportExport,
                  textAlign: TextAlign.center,
                  style: accountText(
                    13.5,
                    family: 'Inter',
                    color: accountMutedColor(context),
                  ),
                ),
                const SizedBox(height: 18),
                GlassPanel(
                  light: true,
                  child: Column(
                    children: [
                      _row(
                        context,
                        s.importSummary,
                        '$added',
                        const Color(0xFF77E6B6),
                      ),
                      Divider(
                        height: 1,
                        color: Colors.white.withValues(alpha: .06),
                      ),
                      _row(
                        context,
                        s.duplicatesSkipped,
                        '$duplicates',
                        accountMutedColor(context),
                      ),
                      Divider(
                        height: 1,
                        color: Colors.white.withValues(alpha: .06),
                      ),
                      _row(
                        context,
                        s.invalidRows,
                        '$invalid',
                        const Color(0xFFFF8797),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                if (canViewHistory)
                  GlassAction(
                    text: s.history,
                    leading: const GlassGlyph('g9e4431c0c', size: 20),
                    onPressed: () => Navigator.pop(context, 'history'),
                  ),
                if (canViewHistory) const SizedBox(height: 10),
                GlassAction(
                  text: s.close,
                  leading: const GlassGlyph('g38e28494f', size: 20),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _row(BuildContext context, String label, String value, Color tint) =>
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 9),
        child: Row(
          children: [
            Expanded(
              child: Text(label, style: accountText(13, family: 'Inter')),
            ),
            Text(
              value,
              style: accountText(15, weight: FontWeight.w600, color: tint),
            ),
          ],
        ),
      );
}

// ---------------------------------------------------------------------------
// Data health
// ---------------------------------------------------------------------------

class DataHealthPage extends StatefulWidget {
  final Ledger db;
  final bool hidden;
  const DataHealthPage({super.key, required this.db, this.hidden = false});
  @override
  State<DataHealthPage> createState() => _DataHealthPageState();
}

class _DataHealthPageState extends State<DataHealthPage> {
  AppLocalizations get s => AppLocalizations.of(context);
  late Future<List<HealthIssue>> issues;
  int checked = 0;

  @override
  void initState() {
    super.initState();
    issues = checkHealth(widget.db);
    _count();
  }

  Future<void> _count() async {
    try {
      final rows = await widget.db.query('SELECT COUNT(*) n FROM events');
      if (mounted) setState(() => checked = rows.first['n'] as int);
    } catch (_) {
      // The count is presentational; the checks themselves still run.
    }
  }

  void _rerun() {
    setState(() {
      issues = checkHealth(widget.db);
    });
    _count();
  }

  String _title(String code) => switch (code) {
    'invalidAmount' => s.healthInvalidAmount,
    'unknownKind' => s.healthUnknownKind,
    'missingEntries' => s.healthMissingEntries,
    'brokenTransfer' => s.healthBrokenTransfer,
    'categoryKind' => s.healthCategoryKind,
    'duplicate' => s.healthDuplicate,
    'iouBalance' => s.healthIouBalance,
    'loanSchedule' => s.healthLoanSchedule,
    'installmentCount' => s.healthInstallmentCount,
    'badBankLink' => s.healthBadBankLink,
    'orphanEntry' => s.healthOrphanEntry,
    _ => s.healthForeignKey,
  };

  String _hint(String code) => switch (code) {
    'invalidAmount' => s.healthInvalidAmountHint,
    'unknownKind' => s.healthUnknownKindHint,
    'missingEntries' => s.healthMissingEntriesHint,
    'brokenTransfer' => s.healthBrokenTransferHint,
    'categoryKind' => s.healthCategoryKindHint,
    'duplicate' => s.healthDuplicateHint,
    'iouBalance' => s.healthIouBalanceHint,
    'loanSchedule' => s.healthLoanScheduleHint,
    'installmentCount' => s.healthInstallmentCountHint,
    'badBankLink' => s.healthBadBankLinkHint,
    'orphanEntry' => s.healthOrphanEntryHint,
    _ => s.healthForeignKeyHint,
  };

  String _detail(HealthIssue issue) => widget.hidden
      ? (issue.event != null
            ? 'ID ${issue.event}'
            : issue.account != null
            ? 'ID ${issue.account}'
            : '••••')
      : issue.detail;

  Future<void> _review(HealthIssue issue) async {
    if (issue.event == null) {
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(_title(issue.code)),
          content: Text('${_hint(issue.code)}\n\n${_detail(issue)}'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(s.close),
            ),
          ],
        ),
      );
      return;
    }
    final rows = await widget.db.query(
      'SELECT e.*,a.name account,c.name category FROM events e JOIN accounts a ON a.id=e.source LEFT JOIN categories c ON c.id=e.category WHERE e.id=?',
      [issue.event],
    );
    if (!mounted || rows.isEmpty) return;
    final event = rows.first;
    final related = await widget.db.query(
      """SELECT e.id,e.stamp,e.amount,e.note,a.name account FROM events e JOIN accounts a ON a.id=e.source WHERE e.kind=? AND e.amount=? AND e.source=? AND COALESCE(e.destination,0)=COALESCE(?,0) AND lower(e.note)=lower(?) AND date(e.stamp/1000,'unixepoch','localtime')=date(?/1000,'unixepoch','localtime') ORDER BY e.id""",
      [
        event['kind'],
        event['amount'],
        event['source'],
        event['destination'],
        event['note'],
        event['stamp'],
      ],
    );
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(_title(issue.code)),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(_hint(issue.code)),
              const SizedBox(height: 12),
              for (final row in related)
                ListTile(
                  dense: true,
                  title: Text(
                    MaterialLocalizations.of(ctx).formatMediumDate(
                      DateTime.fromMillisecondsSinceEpoch(row['stamp']),
                    ),
                  ),
                  subtitle: Text(
                    widget.hidden
                        ? '${row['account']} · ID ${row['id']}'
                        : '${row['account']} · ${row['note'] ?? ''}\nID ${row['id']}',
                  ),
                  trailing: MoneyText(
                    widget.hidden ? '••••' : rupees(row['amount']),
                  ),
                ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(s.close)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AccountGlassPage(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 21),
            child: AccountTopBar(
              title: s.dataHealth,
              onBack: () => Navigator.maybePop(context),
              actionGlyph: 'gf03a8df64',
              actionLabel: s.rerun,
              onAction: _rerun,
            ),
          ),
          Expanded(
            child: FutureBuilder(
              future: issues,
              builder: (ctx, snap) {
                if (snap.hasError) {
                  return Center(child: Text(s.failed));
                }
                if (!snap.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                final rows = snap.data!;
                final grouped = <String, List<HealthIssue>>{};
                for (final issue in rows) {
                  grouped.putIfAbsent(issue.code, () => []).add(issue);
                }
                final healthy = rows.isEmpty;
                return ListView(
                  padding: const EdgeInsets.fromLTRB(21, 8, 21, 20),
                  children: [
                    GlassPanel(
                      shine: true,
                      light: true,
                      child: Row(
                        children: [
                          Container(
                            width: 37,
                            height: 37,
                            decoration: BoxDecoration(
                              color: const Color(0xFF80CEC4)
                                  .withValues(alpha: .09),
                              borderRadius: BorderRadius.circular(13),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: .05),
                              ),
                            ),
                            child: const Center(
                              child: GlassGlyph(
                                'gcd00620c7',
                                size: 20,
                                color: Color(0xFF80CEC4),
                              ),
                            ),
                          ),
                          const SizedBox(width: 11),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  healthy ? s.noHealthIssues : s.healthIssues,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: accountText(
                                    15,
                                    weight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '${s.records}: $checked',
                                  style: accountText(
                                    12,
                                    family: 'Inter',
                                    color: accountMutedColor(context),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (!healthy)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFF8797)
                                    .withValues(alpha: .09),
                                borderRadius: BorderRadius.circular(50),
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: .05),
                                ),
                              ),
                              child: Text(
                                '${rows.length}',
                                style: accountText(
                                  11.4,
                                  weight: FontWeight.w600,
                                  color: const Color(0xFFFF8797),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    AccountSectionTitle(s.dataHealth),
                    if (healthy)
                      GlassPanel(
                        light: true,
                        child: Row(
                          children: [
                            const Icon(
                              Icons.verified_outlined,
                              color: Color(0xFF77E6B6),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                s.noHealthIssues,
                                style: accountText(13),
                              ),
                            ),
                          ],
                        ),
                      )
                    else
                      for (final entry in grouped.entries) ...[
                        AccountSectionTitle(
                          '${_title(entry.key)} (${entry.value.length})',
                        ),
                        for (final issue in entry.value)
                          AccountCell(
                            title: _detail(issue),
                            subtitle: _hint(entry.key),
                            glyph: 'gcd00620c7',
                            tint: const Color(0xFFFF8797),
                            onTap: () => _review(issue),
                          ),
                      ],
                    const SizedBox(height: 16),
                    Text(
                      s.noAutomaticChanges,
                      style: accountText(
                        12.5,
                        family: 'Inter',
                        color: accountMutedColor(context),
                        spacing: .01,
                      ),
                    ),
                    const SizedBox(height: 18),
                    GlassAction(
                      text: s.rerun,
                      leading: const GlassGlyph('gf03a8df64', size: 20),
                      onPressed: _rerun,
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
