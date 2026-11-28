import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:local_auth/local_auth.dart';

import '../core/backup.dart';
import '../core/backup_io.dart';
import '../core/database.dart';
import '../core/lock_crypto.dart';
import '../l10n/app_localizations.dart';
import 'alerts.dart';
import 'app_version.dart';
import 'data_tools.dart';
import 'design.dart';
import 'glass_icon.dart';
import 'groups.dart';
import 'lock.dart';
import 'prefs.dart';
import 'profile.dart';

class SettingsPage extends ConsumerStatefulWidget {
  final Ledger db;
  final List<Map<String, dynamic>> accounts;
  final bool hidden;
  final String Function(int) money;
  final String Function(String) category;
  final Future<void> Function() onChanged;
  const SettingsPage({
    super.key,
    required this.db,
    required this.accounts,
    required this.hidden,
    required this.money,
    required this.category,
    required this.onChanged,
  });
  @override
  ConsumerState<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends ConsumerState<SettingsPage> {
  AppLocalizations get s => AppLocalizations.of(context);
  late bool _hidden = widget.hidden;
  late List<Map<String, dynamic>> _accounts = widget.accounts;
  bool _opaqueNavigation = false;
  String _profileName = '';
  Uint8List? _profilePhoto;

  @override
  void initState() {
    super.initState();
    _loadNavigation();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    try {
      final rows = await widget.db.query(
        'SELECT key,value FROM settings WHERE key IN (?,?)',
        ['profile_name', 'profile_photo'],
      );
      final values = {for (final row in rows) row['key']: row['value']};
      Uint8List? photo;
      final encoded = values['profile_photo'] as String?;
      if (encoded != null && encoded.isNotEmpty) {
        try {
          photo = base64Decode(encoded);
        } on FormatException {
          // A damaged thumbnail must not prevent access to Settings.
        }
      }
      if (mounted) {
        setState(() {
          _profileName = (values['profile_name'] as String? ?? '').trim();
          _profilePhoto = photo;
        });
      }
    } catch (_) {
      // Keep the localized profile entry available if preferences cannot load.
    }
  }

  Future<void> _openProfile() async {
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => ProfilePage(db: widget.db)),
    );
    if (!mounted || changed != true) return;
    await _loadProfile();
    await widget.onChanged();
  }

  Future<void> _loadNavigation() async {
    final prefs = await widget.db.query(
      'SELECT value FROM settings WHERE key=?',
      ['opaque_navigation'],
    );
    if (mounted) {
      setState(() => _opaqueNavigation = prefs.firstOrNull?['value'] == 'true');
    }
  }

  Future<void> _save(String key, String value) async {
    await widget.db.setting(key, value);
    if (mounted && key == 'hidden') {
      setState(() => _hidden = value == 'true');
    }
    if (mounted && key == 'opaque_navigation') {
      setState(() => _opaqueNavigation = value == 'true');
    }
    await widget.onChanged();
  }

  Future<void> _chooseDefault() async {
    final active = _accounts.where((a) => a['archived'] == 0).toList();
    if (active.isEmpty) return;
    final picked = await showDialog<int>(
      context: context,
      builder: (ctx) {
        final current =
            active.where((r) => r['preferred'] == 1).firstOrNull?['id'] ??
            active.first['id'];
        return SimpleDialog(
          title: Text(s.defaultAccount),
          children: [
            for (final a in active)
              ListTile(
                title: Text(a['name']),
                trailing: a['id'] == current
                    ? Icon(Icons.check_circle, color: Brand.incomeOf(context))
                    : const Icon(Icons.circle_outlined),
                onTap: () => Navigator.pop(ctx, a['id'] as int),
              ),
          ],
        );
      },
    );
    if (picked == null) return;
    final row = _accounts.firstWhere((a) => a['id'] == picked);
    await widget.db.updateAccount(
      picked,
      row['name'],
      archived: false,
      included: row['included'] == 1,
      preferred: true,
    );
    final updated = await widget.db.rows('SELECT * FROM accounts ORDER BY id');
    if (mounted) setState(() => _accounts = updated);
    await widget.onChanged();
  }

  Future<void> _erase() async {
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
    if (first != true || !mounted) return;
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
    if (second != true || !mounted) return;
    try {
      if (!await requireAuthentication(context) || !mounted) return;
      await cancelAllNotifications();
      await eraseEverything(widget.db);
      await discardProtectedRecovery();
      await clearLock();
      ref.read(language.notifier).change('en');
      ref.read(appearance.notifier).change(ThemeMode.system);
      await widget.onChanged();
      if (!mounted) return;
      Navigator.popUntil(context, (route) => route.isFirst);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(s.erased)));
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(s.eraseFailed)));
      }
    }
  }

  Widget _group(String title, List<Widget> children) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 8, 4, 4),
          child: SectionHeader(title),
        ),
        Card(child: Column(children: children)),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final defaultAccount = _accounts
        .where((a) => a['preferred'] == 1)
        .firstOrNull?['name'];
    return Scaffold(
      appBar: AppBar(title: Text(s.settings)),
      body: ListView(
        padding: Brand.inset,
        children: [
          _group(s.localProfile, [
            ListTile(
              leading: CircleAvatar(
                child: _profilePhoto == null
                    ? const Icon(Icons.person_outline)
                    : ClipOval(
                        child: Image.memory(
                          _profilePhoto!,
                          width: 40,
                          height: 40,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) =>
                              const Icon(Icons.person_outline),
                        ),
                      ),
              ),
              title: Text(
                _profileName.isEmpty ? s.localProfile : _profileName,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: _openProfile,
            ),
          ]),
          _group(s.appearanceAndLanguage, [
            ListTile(
              leading: const GlassIcon(Icons.language, size: 32),
              title: Text(s.language),
              trailing: DropdownButton<String>(
                value: ref.watch(language),
                items: [
                  DropdownMenuItem(value: 'en', child: Text(s.english)),
                  DropdownMenuItem(value: 'hi', child: Text(s.hindi)),
                ],
                onChanged: (v) {
                  if (v == null) return;
                  ref.read(language.notifier).change(v);
                  _save('language', v);
                },
              ),
            ),
            ListTile(
              leading: const GlassIcon(Icons.brightness_6_outlined, size: 32),
              title: Text(s.appearance),
              trailing: DropdownButton<ThemeMode>(
                value: ref.watch(appearance),
                items: ThemeMode.values
                    .map(
                      (v) => DropdownMenuItem(
                        value: v,
                        child: Text([s.system, s.light, s.dark][v.index]),
                      ),
                    )
                    .toList(),
                onChanged: (v) {
                  if (v == null) return;
                  ref.read(appearance.notifier).change(v);
                  _save('theme', v.name);
                },
              ),
            ),
          ]),
          _group(s.navigation, [
            SwitchListTile(
              secondary: const GlassIcon(Icons.layers_outlined, size: 32),
              title: Text(s.opaqueNavigation),
              subtitle: Text(s.opaqueNavigationHelp),
              value: _opaqueNavigation,
              onChanged: (v) => _save('opaque_navigation', v.toString()),
            ),
          ]),
          _group(s.accounts, [
            ListTile(
              leading: const GlassIcon(Icons.star_outline, size: 32),
              title: Text(s.defaultAccount),
              subtitle: Text(defaultAccount ?? '—'),
              onTap: _chooseDefault,
            ),
            SwitchListTile(
              secondary: const GlassIcon(Icons.visibility_outlined, size: 32),
              title: Text(s.toggleAmounts),
              value: !_hidden,
              onChanged: (v) => _save('hidden', (!v).toString()),
            ),
          ]),
          _group(s.security, [
            ListTile(
              leading: const GlassIcon(Icons.notifications_outlined, size: 32),
              title: Text(s.notifications),
              onTap: () async {
                await Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => AlertsPage(
                      db: widget.db,
                      money: widget.money,
                      category: widget.category,
                      onChanged: widget.onChanged,
                    ),
                  ),
                );
                await widget.onChanged();
              },
            ),
            ListTile(
              leading: const GlassIcon(Icons.lock_outline, size: 32),
              title: Text(s.appLock),
              onTap: () async {
                await Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const LockSettingsPage()),
                );
                await widget.onChanged();
              },
            ),
          ]),
          _group(s.dataManagement, [
            ListTile(
              leading: const GlassIcon(Icons.category_outlined, size: 32),
              title: Text(s.categories),
              onTap: () async {
                await Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => GroupsPage(
                      db: widget.db,
                      labels: false,
                      hidden: _hidden,
                      category: widget.category,
                    ),
                  ),
                );
                await widget.onChanged();
              },
            ),
            ListTile(
              leading: const GlassIcon(Icons.label_outline, size: 32),
              title: Text(s.labels),
              onTap: () async {
                await Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => GroupsPage(
                      db: widget.db,
                      labels: true,
                      hidden: _hidden,
                      category: widget.category,
                    ),
                  ),
                );
                await widget.onChanged();
              },
            ),
            ListTile(
              leading: const GlassIcon(Icons.backup_outlined, size: 32),
              title: Text(s.backupRestore),
              onTap: () async {
                await Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) =>
                        BackupPage(db: widget.db, onChanged: widget.onChanged),
                  ),
                );
                await widget.onChanged();
              },
            ),
            ListTile(
              leading: const GlassIcon(Icons.table_chart_outlined, size: 32),
              title: Text(s.csvImportExport),
              onTap: () async {
                await Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) =>
                        CsvPage(db: widget.db, onChanged: widget.onChanged),
                  ),
                );
                await widget.onChanged();
              },
            ),
            ListTile(
              leading: const GlassIcon(
                Icons.health_and_safety_outlined,
                size: 32,
              ),
              title: Text(s.dataHealth),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => DataHealthPage(db: widget.db),
                ),
              ),
            ),
          ]),
          _group(s.destructiveActions, [
            ListTile(
              leading: Icon(
                Icons.delete_forever_outlined,
                color: Theme.of(context).colorScheme.error,
              ),
              title: Text(
                s.eraseAllData,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
              onTap: _erase,
            ),
          ]),
          _group(s.legal, [
            ListTile(
              leading: const Icon(Icons.privacy_tip_outlined),
              title: Text(s.privacyPolicy),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) =>
                      LegalPage(title: s.privacyPolicy, body: s.privacyBody),
                ),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.description_outlined),
              title: Text(s.termsConditions),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) =>
                      LegalPage(title: s.termsConditions, body: s.termsBody),
                ),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.info_outline),
              title: Text(s.aboutPaisaro),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const AboutPage()),
              ),
            ),
          ]),
        ],
      ),
    );
  }
}

class LockSettingsPage extends StatefulWidget {
  const LockSettingsPage({super.key});
  @override
  State<LockSettingsPage> createState() => _LockSettingsPageState();
}

class _LockSettingsPageState extends State<LockSettingsPage> {
  AppLocalizations get s => AppLocalizations.of(context);
  LockConfig config = const LockConfig();
  bool ready = false;
  bool working = false;
  String? error;
  final auth = LocalAuthentication();

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final value = await loadLockConfig();
      if (!mounted) return;
      setState(() {
        config = value;
        ready = true;
        error = null;
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          ready = false;
          error = s.lockStorageError;
        });
      }
    }
  }

  Future<void> _secure(Future<void> Function() action) async {
    if (working) return;
    setState(() => working = true);
    try {
      final current = await loadLockConfig();
      if (!mounted) return;
      if ((current.enabled || current.hasPin) &&
          !await requireAuthentication(context, force: true)) {
        return;
      }
      if (!mounted) return;
      await action();
    } catch (_) {
      if (mounted) setState(() => error = s.lockStorageError);
    } finally {
      if (mounted) setState(() => working = false);
    }
  }

  Future<String?> _askPin({bool change = false}) async {
    final first = TextEditingController();
    final second = TextEditingController();
    String? problem;
    final pin = await showDialog<String>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, set) => AlertDialog(
          title: Text(change ? s.changePin : s.setPin),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: first,
                  autofocus: true,
                  obscureText: true,
                  maxLength: pinMaxLength,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: s.pin,
                    counterText: '',
                  ),
                ),
                TextField(
                  controller: second,
                  obscureText: true,
                  maxLength: pinMaxLength,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: s.confirmPin,
                    counterText: '',
                    errorText: problem,
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(s.cancel),
            ),
            FilledButton(
              onPressed: () {
                if (!validPin(first.text)) {
                  set(() => problem = s.pinInvalid);
                  return;
                }
                if (first.text != second.text) {
                  set(() => problem = s.pinMismatch);
                  return;
                }
                Navigator.pop(ctx, first.text);
              },
              child: Text(s.save),
            ),
          ],
        ),
      ),
    );
    first.dispose();
    second.dispose();
    return pin;
  }

  Future<void> _toggle(bool enabled) async {
    if (enabled) {
      if (!config.hasPin) {
        final pin = await _askPin();
        if (pin == null) return;
        await storePin(pin);
      } else {
        await saveLockConfig(enabled: true);
      }
    } else {
      await saveLockConfig(enabled: false);
    }
    await _load();
  }

  Future<void> _biometrics(bool enabled) async {
    if (enabled) {
      var supported = false;
      try {
        supported =
            await auth.canCheckBiometrics &&
            await auth.isDeviceSupported() &&
            (await auth.getAvailableBiometrics()).isNotEmpty;
      } catch (_) {
        supported = false;
      }
      if (!await authenticateBiometric(s.enterPin)) {
        if (mounted) setState(() => error = s.bioUnavailableHelp);
        return;
      }
      if (!supported) {
        if (mounted) {
          setState(() => error = s.biometricsUnavailable);
        }
        return;
      }
    }
    await saveLockConfig(biometric: enabled);
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(s.appLock)),
      body: !ready
          ? Center(
              child: error == null
                  ? const CircularProgressIndicator()
                  : Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(error!),
                        TextButton(onPressed: _load, child: Text(s.retry)),
                      ],
                    ),
            )
          : AbsorbPointer(
              absorbing: working,
              child: ListView(
                padding: Brand.inset,
                children: [
                  Card(
                    child: Column(
                      children: [
                        SwitchListTile(
                          secondary: const Icon(Icons.lock_outline),
                          title: Text(s.appLock),
                          subtitle: Text(s.lockDoesNotEncrypt),
                          value: config.enabled,
                          onChanged: (value) => _secure(() => _toggle(value)),
                        ),
                        ListTile(
                          leading: const Icon(Icons.dialpad),
                          title: Text(config.hasPin ? s.changePin : s.setPin),
                          onTap: () => _secure(() async {
                            final pin = await _askPin(change: config.hasPin);
                            if (pin == null) return;
                            await storePin(pin);
                            await _load();
                          }),
                        ),
                        SwitchListTile(
                          secondary: const Icon(Icons.fingerprint),
                          title: Text(s.biometrics),
                          value: config.biometric,
                          onChanged: config.enabled
                              ? (value) => _secure(() => _biometrics(value))
                              : null,
                        ),
                        ListTile(
                          leading: const Icon(Icons.timer_outlined),
                          title: Text(s.lockAfter),
                          trailing: DropdownButton<int>(
                            value: config.timeout.inSeconds,
                            items: [
                              for (final seconds in {
                                0,
                                30,
                                60,
                                300,
                                900,
                                config.timeout.inSeconds,
                              })
                                DropdownMenuItem(
                                  value: seconds,
                                  child: Text(
                                    seconds == 0
                                        ? s.immediately
                                        : seconds == 30
                                        ? s.lockThirtySeconds
                                        : '${seconds ~/ 60} ${s.minutes}',
                                  ),
                                ),
                            ],
                            onChanged: config.enabled
                                ? (v) async {
                                    if (v == null) return;
                                    await _secure(() async {
                                      await saveLockConfig(timeoutSeconds: v);
                                      await _load();
                                    });
                                  }
                                : null,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (error != null)
                    Text(
                      error!,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  const SizedBox(height: 8),
                  if (config.enabled)
                    OutlinedButton.icon(
                      onPressed: lockController.lockNow,
                      icon: const Icon(Icons.lock_clock),
                      label: Text(s.lockNow),
                    ),
                ],
              ),
            ),
    );
  }
}

class LegalPage extends StatelessWidget {
  final String title, body;
  const LegalPage({super.key, required this.title, required this.body});
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(title)),
    body: ListView(padding: Brand.inset, children: [SelectableText(body)]),
  );
}

class AboutPage extends StatelessWidget {
  const AboutPage({super.key});
  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(s.aboutPaisaro)),
      body: ListView(
        padding: Brand.inset,
        children: [
          const SizedBox(height: 12),
          Center(
            child: CircleAvatar(
              radius: 40,
              backgroundColor: theme.colorScheme.primaryContainer,
              child: Icon(
                Icons.savings_outlined,
                size: 40,
                color: theme.colorScheme.onPrimaryContainer,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Center(child: Text(s.brand, style: theme.textTheme.headlineMedium)),
          Center(child: Text(s.tagline, style: theme.textTheme.titleMedium)),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(s.aboutBody),
                  const SizedBox(height: 12),
                  Text('${s.version}: $appVersion'),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          ListTile(
            leading: const Icon(Icons.article_outlined),
            title: Text(s.licenses),
            onTap: () => showLicensePage(
              context: context,
              applicationName: s.brand,
              applicationVersion: appVersion,
            ),
          ),
        ],
      ),
    );
  }
}
