import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../core/backup.dart';
import '../core/backup_io.dart';
import '../core/csv_io.dart';
import '../core/database.dart';
import '../core/health.dart';
import '../core/money.dart';
import '../l10n/app_localizations.dart';
import 'design.dart';
import 'lock.dart';

String _fileStamp(DateTime date) =>
    '${date.year}${date.month.toString().padLeft(2, '0')}${date.day.toString().padLeft(2, '0')}-${date.hour.toString().padLeft(2, '0')}${date.minute.toString().padLeft(2, '0')}';

Future<Uint8List?> _pickBytes(AppLocalizations s) async {
  final files = await FilePicker.pickFiles(dialogTitle: s.chooseFile);
  if (files.isEmpty) return null;
  return readBackupDocument(files.first.uri);
}

// ---------------------------------------------------------------------------
// Backup and restore
// ---------------------------------------------------------------------------

class BackupPage extends StatefulWidget {
  final Ledger db;
  final Future<void> Function() onChanged;
  final Future<Uint8List?> Function()? pickBackup;
  const BackupPage({
    super.key,
    required this.db,
    required this.onChanged,
    this.pickBackup,
  });
  @override
  State<BackupPage> createState() => _BackupPageState();
}

class _BackupPageState extends State<BackupPage> {
  AppLocalizations get s => AppLocalizations.of(context);
  bool busy = false;
  String? error;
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
        last = int.tryParse(prefs['last_backup'] ?? '') == null
            ? null
            : DateTime.fromMillisecondsSinceEpoch(
                int.parse(prefs['last_backup'] as String),
              );
        records = int.tryParse(prefs['last_backup_records'] ?? '') ?? 0;
      });
    } catch (_) {
      // A missing settings row simply means no backup has been made yet.
    }
  }

  Future<void> _export() async {
    if (busy) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await _exportOnce();
    } on BackupException catch (e) {
      if (mounted) setState(() => error = _backupError(e));
    } catch (_) {
      if (mounted) setState(() => error = s.backupFailed);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _exportOnce() async {
    final password = TextEditingController();
    final confirm = TextEditingController();
    var protect = false;
    String? problem;
    final accepted = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, set) => AlertDialog(
          title: Text(s.exportBackup),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(s.protectWithPassword),
                  subtitle: Text(s.backupSensitive),
                  value: protect,
                  onChanged: (v) => set(() => protect = v),
                ),
                if (protect) ...[
                  TextField(
                    controller: password,
                    obscureText: true,
                    decoration: InputDecoration(labelText: s.backupPassword),
                  ),
                  TextField(
                    controller: confirm,
                    obscureText: true,
                    decoration: InputDecoration(labelText: s.confirmPassword),
                  ),
                ],
                if (problem != null)
                  Text(
                    problem!,
                    style: TextStyle(color: Theme.of(ctx).colorScheme.error),
                  ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(s.cancel),
            ),
            FilledButton(
              onPressed: () {
                if (protect) {
                  if (password.text.length < 6) {
                    set(() => problem = s.passwordRequired);
                    return;
                  }
                  if (password.text != confirm.text) {
                    set(() => problem = s.passwordMismatch);
                    return;
                  }
                }
                Navigator.pop(ctx, true);
              },
              child: Text(s.saveBackup),
            ),
          ],
        ),
      ),
    );
    final backupPassword = protect ? password.text : null;
    password.dispose();
    confirm.dispose();
    if (accepted != true || !mounted) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final now = DateTime.now();
      final count = await exportVerifiedBackup(
        widget.db,
        password: backupPassword,
        created: now,
        save: (bytes) => saveBackupDocument(
          dialogTitle: s.saveBackup,
          fileName: 'paisaro-${_fileStamp(now)}.paisaro',
          bytes: bytes,
        ),
      );
      if (count == null) return;
      if (!mounted) return;
      setState(() {
        last = now;
        records = count;
      });
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(s.backupSaved)));
    } on BackupException catch (e) {
      if (mounted) setState(() => error = _backupError(e));
    } catch (_) {
      if (mounted) setState(() => error = s.backupFailed);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _restore({bool recovery = false}) async {
    if (busy) return;
    setState(() {
      busy = true;
      error = null;
    });
    Map<String, dynamic>? data;
    BackupPreview? preview;
    var applied = false;
    try {
      if (recovery) {
        data = await readProtectedRecovery();
      } else {
        final bytes = await (widget.pickBackup?.call() ?? _pickBytes(s));
        if (bytes == null || !mounted) return;
        try {
          data = await decodeBackup(bytes);
        } on BackupException catch (e) {
          if (e.code != 'password') rethrow;
          final password = await _askPassword();
          if (password == null || !mounted) return;
          data = await decodeBackup(bytes, password: password);
        }
      }
      if (!mounted) return;
      preview = validateSnapshot(data);
      final choice = await _confirmRestore(
        preview,
        legacy: data['integrity'] == null,
      );
      if (choice == null || !choice.$1 || !mounted) return;
      if (!await requireAuthentication(context) || !mounted) return;
      try {
        await saveProtectedRecovery(await snapshot(widget.db));
      } catch (_) {
        throw const BackupException('recovery');
      }
      await restoreVerifiedBackup(widget.db, data);
      applied = true;
      await widget.onChanged();
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(s.restoreSuccess)));
      Navigator.pop(context);
    } on BackupException catch (e) {
      if (mounted) setState(() => error = _backupError(e));
    } catch (_) {
      if (mounted) {
        setState(
          () => error = applied ? s.restoreRefreshFailed : s.backupRestoreSafe,
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<String?> _askPassword() async {
    final controller = TextEditingController();
    var wrong = false;
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, set) => AlertDialog(
          title: Text(s.enterBackupPassword),
          content: TextField(
            controller: controller,
            obscureText: true,
            autofocus: true,
            decoration: InputDecoration(
              labelText: s.backupPassword,
              errorText: wrong ? s.wrongPassword : null,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(s.cancel),
            ),
            FilledButton(
              onPressed: () {
                if (controller.text.isEmpty) {
                  set(() => wrong = true);
                  return;
                }
                Navigator.pop(ctx, controller.text);
              },
              child: Text(s.unlock),
            ),
          ],
        ),
      ),
    );
    controller.dispose();
    return result;
  }

  Future<(bool, bool)?> _confirmRestore(
    BackupPreview preview, {
    bool legacy = false,
  }) {
    var safety = true;
    return showDialog<(bool, bool)>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, set) => AlertDialog(
          title: Text(s.restorePreview),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${s.backupDate}: ${MaterialLocalizations.of(ctx).formatMediumDate(DateTime.fromMillisecondsSinceEpoch(preview.created))}',
                ),
                Text('${s.records}: ${preview.total}'),
                Text('${s.databaseSchema}: ${preview.schema}'),
                Text('${s.netLedger}: ${rupees(preview.netPaise)}'),
                if (legacy) Text(s.backupLegacyWarning),
                const SizedBox(height: 12),
                Text(
                  s.restoreWarning,
                  style: TextStyle(color: Theme.of(ctx).colorScheme.error),
                ),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  value: safety,
                  onChanged: null,
                  title: Text(s.saveSafetyCopy),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, (false, safety)),
              child: Text(s.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, (true, safety)),
              child: Text(s.restoreNow),
            ),
          ],
        ),
      ),
    );
  }

  String _backupError(BackupException error) => switch (error.code) {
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

  @override
  Widget build(BuildContext context) {
    final material = MaterialLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(s.backupRestore)),
      body: ListView(
        padding: Brand.inset,
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    s.lastBackup,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  Text(
                    last == null
                        ? s.never
                        : '${material.formatMediumDate(last!)} · ${material.formatTimeOfDay(TimeOfDay.fromDateTime(last!))}',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  if (records > 0) Text('${s.records}: $records'),
                  const SizedBox(height: 8),
                  Text(
                    s.manageYourMoneyOfflineYourRecordsStayOnThisDeviceKeepAnExternalBackupBeforeUninstalling,
                    style: TextStyle(
                      fontSize: 13,
                      color: Brand.colors(context).muted,
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (error != null)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Text(
                error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: busy ? null : _export,
            icon: const Icon(Icons.upload_file),
            label: Text(s.exportBackup),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: busy ? null : _restore,
            icon: const Icon(Icons.restore),
            label: Text(s.restoreBackup),
          ),
          const SizedBox(height: 16),
          Text(
            s.recoveryCopyHelp,
            style: Theme.of(context).textTheme.bodySmall,
          ),
          TextButton.icon(
            onPressed: busy ? null : () => _restore(recovery: true),
            icon: const Icon(Icons.history),
            label: Text(s.restoreRecoveryCopy),
          ),
          if (busy) const LinearProgressIndicator(),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// CSV import and export
// ---------------------------------------------------------------------------

class CsvPage extends StatefulWidget {
  final Ledger db;
  final Future<void> Function() onChanged;
  const CsvPage({super.key, required this.db, required this.onChanged});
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
  DateTimeRange? exportRange;
  int? exportAccount;

  @override
  void initState() {
    super.initState();
    _loadLookups();
  }

  Future<void> _loadLookups() async {
    final a = await widget.db.rows(
      'SELECT id,name FROM accounts ORDER BY name',
    );
    final c = await widget.db.rows(
      'SELECT id,name FROM categories ORDER BY name',
    );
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
    });
  }

  Future<void> _pick() async {
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final bytes = await _pickBytes(s);
      if (bytes == null || !mounted) return;
      final parsed = parseCsv(utf8.decode(bytes, allowMalformed: true));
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
    } catch (_) {
      if (mounted) setState(() => error = s.csvFailed);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _recompute() async {
    final current = table;
    final mapping = map;
    if (current == null || mapping == null) return;
    if (!mapping.complete) {
      setState(() => plan = null);
      return;
    }
    final marker = ++version;
    try {
      final result = await planCsv(widget.db, current, mapping);
      if (!mounted || marker != version) return;
      setState(() {
        plan = result;
        error = null;
      });
    } catch (_) {
      if (mounted) setState(() => error = s.csvFailed);
    }
  }

  Future<void> _export() async {
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final csv = await exportCsv(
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
      );
      final uri = await FilePicker.saveFile(
        dialogTitle: s.exportCsv,
        fileName: 'paisaro-${_fileStamp(DateTime.now())}.csv',
        bytes: Uint8List.fromList(utf8.encode(csv)),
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
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '${s.importSummary}: $added · ${s.duplicatesSkipped} ${current.duplicates}',
          ),
        ),
      );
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

  Widget _mappingRow(String label, int? current, void Function(int?) update) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: DropdownButtonFormField<int?>(
          key: ValueKey('$label-$current-${table?.hashCode}'),
          initialValue: current,
          isExpanded: true,
          decoration: InputDecoration(labelText: label),
          items: [
            DropdownMenuItem<int?>(value: null, child: Text(s.ignore)),
            for (var i = 0; i < (table?.headers.length ?? 0); i++)
              DropdownMenuItem<int?>(
                value: i,
                child: Text(
                  table!.headers[i].isEmpty ? '${i + 1}' : table!.headers[i],
                ),
              ),
          ],
          onChanged: (v) {
            update(v);
            _recompute();
          },
        ),
      );

  @override
  Widget build(BuildContext context) {
    final material = MaterialLocalizations.of(context);
    final currentTable = table;
    final currentMap = map;
    final currentPlan = plan;
    return Scaffold(
      appBar: AppBar(title: Text(s.csvImportExport)),
      body: ListView(
        padding: Brand.inset,
        children: [
          if (error != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
          SectionHeader(s.exportCsv),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            icon: const Icon(Icons.date_range),
            label: Text(
              exportRange == null
                  ? s.all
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
          const SizedBox(height: 12),
          DropdownButtonFormField<int>(
            initialValue: 0,
            isExpanded: true,
            decoration: InputDecoration(labelText: s.account),
            items: [
              DropdownMenuItem(value: 0, child: Text(s.all)),
              for (final entry in accounts.entries)
                DropdownMenuItem(value: entry.key, child: Text(entry.value)),
            ],
            onChanged: (v) => setState(() => exportAccount = v == 0 ? null : v),
          ),
          const SizedBox(height: 8),
          FilledButton.icon(
            onPressed: busy ? null : _export,
            icon: const Icon(Icons.download),
            label: Text(s.exportCsv),
          ),
          const Divider(height: 32),
          SectionHeader(s.importCsv),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: busy ? null : _pick,
            icon: const Icon(Icons.upload),
            label: Text(s.chooseFile),
          ),
          if (busy) const LinearProgressIndicator(),
          if (currentTable != null && currentMap != null) ...[
            const SizedBox(height: 12),
            Text(s.columnMapping),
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
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            if (currentPlan != null) ...[
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  Chip(label: Text('${s.rowsTotal}: ${currentPlan.total}')),
                  Chip(
                    label: Text('${s.validRows}: ${currentPlan.valid.length}'),
                  ),
                  Chip(
                    label: Text(
                      '${s.duplicateRows}: ${currentPlan.duplicates}',
                    ),
                  ),
                  Chip(
                    label: Text(
                      '${s.invalidRows}: ${currentPlan.invalid.length}',
                    ),
                  ),
                ],
              ),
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
                  trailing: MoneyText(rupees(record.amount)),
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
                onPressed: busy || currentPlan.valid.isEmpty ? null : _apply,
                icon: const Icon(Icons.check),
                label: Text(s.applyImport),
              ),
            ],
          ],
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Data health
// ---------------------------------------------------------------------------

class DataHealthPage extends StatefulWidget {
  final Ledger db;
  const DataHealthPage({super.key, required this.db});
  @override
  State<DataHealthPage> createState() => _DataHealthPageState();
}

class _DataHealthPageState extends State<DataHealthPage> {
  AppLocalizations get s => AppLocalizations.of(context);
  late Future<List<HealthIssue>> issues;

  @override
  void initState() {
    super.initState();
    issues = checkHealth(widget.db);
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

  IconData _icon(String code) => switch (code) {
    'duplicate' => Icons.copy_all_outlined,
    'invalidAmount' || 'unknownKind' => Icons.help_outline,
    'loanSchedule' || 'installmentCount' => Icons.calendar_month_outlined,
    'badBankLink' => Icons.account_balance_outlined,
    _ => Icons.link_off,
  };

  Future<void> _review(HealthIssue issue) async {
    if (issue.event == null) {
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(_title(issue.code)),
          content: Text('${_hint(issue.code)}\n\n${issue.detail}'),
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
                    '${row['account']} · ${row['note'] ?? ''}\nID ${row['id']}',
                  ),
                  trailing: MoneyText(rupees(row['amount'])),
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
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(s.dataHealth),
      actions: [
        IconButton(
          tooltip: s.rerun,
          onPressed: () => setState(() {
            issues = checkHealth(widget.db);
          }),
          icon: const Icon(Icons.refresh),
        ),
      ],
    ),
    body: FutureBuilder(
      future: issues,
      builder: (ctx, snap) {
        if (snap.hasError) return Center(child: Text(s.failed));
        if (!snap.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final rows = snap.data!;
        if (rows.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.verified_outlined,
                    size: 48,
                    color: Brand.incomeOf(context),
                  ),
                  const SizedBox(height: 12),
                  Text(s.noHealthIssues, textAlign: TextAlign.center),
                ],
              ),
            ),
          );
        }
        final grouped = <String, List<HealthIssue>>{};
        for (final issue in rows) {
          grouped.putIfAbsent(issue.code, () => []).add(issue);
        }
        return ListView(
          padding: Brand.inset,
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  '${s.healthIssues}: ${rows.length}\n${s.noAutomaticChanges}',
                ),
              ),
            ),
            for (final entry in grouped.entries) ...[
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 16, 4, 4),
                child: Text(
                  '${_title(entry.key)} (${entry.value.length})',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Text(_hint(entry.key)),
              ),
              for (final issue in entry.value)
                ListTile(
                  leading: Icon(_icon(entry.key)),
                  title: Text(issue.detail),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => _review(issue),
                ),
            ],
          ],
        );
      },
    ),
  );
}
