import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:local_auth/local_auth.dart';
import 'package:paisaro_glass/paisaro_glass.dart';

import '../core/database.dart';
import '../l10n/app_localizations.dart';
import 'alerts.dart';
import 'app_version.dart';
import 'appearance_page.dart';
import 'data_tools.dart';
import 'design.dart';
import 'glass_icon.dart';
import 'lock.dart';
import 'opening.dart';
import 'pin_panel.dart';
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
  late final List<Map<String, dynamic>> _accounts = widget.accounts;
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
      MaterialPageRoute(
        builder: (_) => _ProfileOverviewPage(
          db: widget.db,
          opaqueNavigation: _opaqueNavigation,
          onChanged: widget.onChanged,
        ),
      ),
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
    if (key == 'glass_skin') {
      await StartupSkinHint.write(
        value == 'cobalt' ? GlassSkin.cobalt : GlassSkin.ruby,
      );
    }
    if (mounted && key == 'hidden') {
      setState(() => _hidden = value == 'true');
    }
    if (mounted && key == 'opaque_navigation') {
      setState(() => _opaqueNavigation = value == 'true');
    }
    await widget.onChanged();
  }

  Future<void> _erase() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) =>
            EraseDataPage(db: widget.db, onChanged: widget.onChanged),
      ),
    );
  }

  String _initials(String name) {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .take(2);
    return parts.map((part) => part.substring(0, 1)).join().toUpperCase();
  }

  Widget _group(String title, List<Widget> children) => Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(2, 10, 2, 8),
          child: Text(
            title,
            style: glassText(16, weight: FontWeight.w600, spacing: -0.45),
          ),
        ),
        GlassPanel(
          light: true,
          radius: 23,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 3),
          child: Column(
            children: [
              for (var i = 0; i < children.length; i++) ...[
                if (i > 0)
                  Divider(
                    height: 1,
                    indent: 49,
                    color: Colors.white.withValues(alpha: 0.09),
                  ),
                // ListTile paints ink on the nearest Material; without this
                // transparent one the panel's decorated background hides it.
                Material(type: MaterialType.transparency, child: children[i]),
              ],
            ],
          ),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final defaultAccount = _accounts
        .where((a) => a['preferred'] == 1)
        .firstOrNull?['name'];
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: Text(s.settings),
        backgroundColor: Colors.transparent,
      ),
      body: GlassCanvas(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          children: [
            _group(s.localProfile, [
              ListTile(
                leading: CircleAvatar(
                  backgroundColor: Theme.of(context).colorScheme.primary
                      .withValues(alpha: .18),
                  child: _profilePhoto == null
                      ? _profileName.trim().isEmpty
                            ? const Icon(Icons.person_outline)
                            : Text(
                                _initials(_profileName),
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: Theme.of(context).colorScheme.primary,
                                ),
                              )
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
                leading: const GlassIcon(Icons.palette_outlined, size: 32),
                title: Text(s.appearance),
                trailing: const Icon(Icons.chevron_right),
                onTap: () async {
                  await Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => AppearancePage(
                        db: widget.db,
                        opaqueNavigation: _opaqueNavigation,
                        onChanged: widget.onChanged,
                      ),
                    ),
                  );
                  if (mounted) setState(() {});
                },
              ),
              ListTile(
                leading: const GlassIcon(Icons.language, size: 32),
                title: Text(s.language),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => LanguagePage(db: widget.db),
                  ),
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
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            s.glassColour,
                            style: Theme.of(context).textTheme.titleSmall,
                          ),
                        ),
                        Text(
                          s.glassPreview,
                          style: TextStyle(
                            fontSize: 12,
                            color: Theme.of(context)
                                .colorScheme
                                .onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: GlassSkinChoiceCard(
                            skin: GlassSkin.ruby,
                            label: s.rubyBlack,
                            selected: ref.watch(glassSkin) == GlassSkin.ruby,
                            onTap: () {
                              ref
                                  .read(glassSkin.notifier)
                                  .change(GlassSkin.ruby);
                              _save('glass_skin', 'ruby');
                            },
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: GlassSkinChoiceCard(
                            skin: GlassSkin.cobalt,
                            label: s.cobaltBlue,
                            selected: ref.watch(glassSkin) == GlassSkin.cobalt,
                            onTap: () {
                              ref
                                  .read(glassSkin.notifier)
                                  .change(GlassSkin.cobalt);
                              _save('glass_skin', 'cobalt');
                            },
                          ),
                        ),
                      ],
                    ),
                  ],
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
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => DefaultAccountPage(
                      db: widget.db,
                      accounts: _accounts,
                      onChanged: widget.onChanged,
                    ),
                  ),
                ),
              ),
              ListTile(
                leading: const GlassIcon(Icons.visibility_outlined, size: 32),
                title: Text(s.showAmounts),
                trailing: Switch(
                  value: !_hidden,
                  onChanged: (v) => _save('hidden', (!v).toString()),
                ),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => AmountPrivacyPage(
                      db: widget.db,
                      hidden: _hidden,
                      accounts: _accounts,
                      onChanged: widget.onChanged,
                    ),
                  ),
                ),
              ),
            ]),
            _group(s.security, [
              ListTile(
                leading: const GlassIcon(
                  Icons.notifications_outlined,
                  size: 32,
                ),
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
                leading: const GlassIcon(Icons.storage_outlined, size: 32),
                title: Text(s.dataManagement),
                subtitle: Text(s.dataAndBackup),
                onTap: () async {
                  await Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => DataManagementPage(
                        db: widget.db,
                        onChanged: widget.onChanged,
                        category: widget.category,
                        hidden: _hidden,
                      ),
                    ),
                  );
                  await widget.onChanged();
                },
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
                title: Text(s.privacyTerms),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const PrivacyTermsPage()),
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

  Future<String?> _askPin({bool change = false}) => Navigator.push<String>(
    context,
    MaterialPageRoute(builder: (_) => PinSetupPage(change: change)),
  );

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
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: Text(s.appLock),
        backgroundColor: Colors.transparent,
      ),
      body: GlassCanvas(
        child: !ready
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
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                  children: [
                    GlassPanel(
                      light: true,
                      radius: 23,
                      padding: const EdgeInsets.symmetric(vertical: 3),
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
      ),
    );
  }
}

class LegalPage extends StatelessWidget {
  final String title, body;
  const LegalPage({super.key, required this.title, required this.body});
  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Colors.transparent,
    appBar: AppBar(title: Text(title), backgroundColor: Colors.transparent),
    body: GlassCanvas(
      child: PageWidth(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          children: [
            GlassPanel(
              light: true,
              radius: 23,
              padding: const EdgeInsets.all(18),
              child: SelectableText(
                body,
                style: glassText(13.5, family: 'Inter', spacing: 0.01),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class AboutPage extends StatelessWidget {
  const AboutPage({super.key});
  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: Text(s.aboutPaisaro),
        backgroundColor: Colors.transparent,
      ),
      body: GlassCanvas(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          children: [
            Center(child: PaisaroMark(size: 80)),
            const SizedBox(height: 12),
            Center(
              child: Text(
                s.brand,
                style: glassText(25, weight: FontWeight.w600, spacing: -0.8),
              ),
            ),
            Center(
              child: Text(
                s.tagline,
                textAlign: TextAlign.center,
                style: glassText(
                  13.5,
                  family: 'Inter',
                  color: GlassScope.of(context).secondaryInk,
                ),
              ),
            ),
            const SizedBox(height: 18),
            GlassPanel(
              light: true,
              radius: 23,
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    s.aboutBody,
                    style: glassText(13.5, family: 'Inter', spacing: 0.01),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    '${s.version}: $appVersion',
                    style: glassText(
                      12.5,
                      family: 'Inter',
                      color: GlassScope.of(context).secondaryInk,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            GlassPanel(
              light: true,
              radius: 23,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 3),
              child: ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(
                  Icons.article_outlined,
                  color: GlassScope.of(context).link,
                ),
                title: Text(
                  s.licenses,
                  style: glassText(14, weight: FontWeight.w500),
                ),
                trailing: GlassGlyph(
                  'g869254026',
                  size: 16,
                  color: Colors.white.withValues(alpha: 0.576),
                ),
                onTap: () => showLicensePage(
                  context: context,
                  applicationName: s.brand,
                  applicationVersion: appVersion,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Compact preview of the two glass colours, matching state 029.
class GlassSkinChoiceCard extends StatelessWidget {
  const GlassSkinChoiceCard({
    super.key,
    required this.skin,
    required this.label,
    required this.selected,
    required this.onTap,
  });
  final GlassSkin skin;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final highlight = skin == GlassSkin.ruby
        ? const Color(0xFFFF8797)
        : const Color(0xFFB8CCFF);
    final line = Theme.of(context).colorScheme.outlineVariant;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: AnimatedContainer(
          duration: Brand.motion(context, Brand.fast),
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: selected ? highlight : line,
              width: selected ? 2 : 1,
            ),
            color: Theme.of(context).colorScheme.surfaceContainerHighest,
          ),
          child: Column(
            children: [
              Container(
                height: 56,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      skin.canvas,
                      Color.alphaBlend(
                        skin.accent.withValues(alpha: .75),
                        skin.canvas,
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
                    color: skin.accent.withValues(alpha: .55),
                    border: Border.all(color: Colors.white24),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.home_outlined, size: 14, color: Colors.white),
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
              const SizedBox(height: 8),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: Theme.of(context).colorScheme.onSurface,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProfileOverviewPage extends StatefulWidget {
  const _ProfileOverviewPage({
    required this.db,
    required this.opaqueNavigation,
    required this.onChanged,
  });
  final Ledger db;
  final bool opaqueNavigation;
  final Future<void> Function() onChanged;

  @override
  State<_ProfileOverviewPage> createState() => _ProfileOverviewPageState();
}

class _ProfileOverviewPageState extends State<_ProfileOverviewPage> {
  AppLocalizations get s => AppLocalizations.of(context);
  String _name = '';
  Uint8List? _photo;
  int _accounts = 0, _labels = 0, _loans = 0;
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final settings = await widget.db.query(
      'SELECT key,value FROM settings WHERE key IN (?,?)',
      ['profile_name', 'profile_photo'],
    );
    final values = {for (final row in settings) row['key']: row['value']};
    Uint8List? photo;
    final encoded = values['profile_photo'] as String?;
    if (encoded != null && encoded.isNotEmpty) {
      try {
        photo = base64Decode(encoded);
      } on FormatException {
        photo = null;
      }
    }
    final accounts = (await widget.db.rows(
      'SELECT COUNT(*) n FROM accounts WHERE archived=0',
    )).single;
    final labels = (await widget.db.rows('SELECT COUNT(*) n FROM labels'))
        .single;
    final loans = (await widget.db.rows('SELECT COUNT(*) n FROM loans')).single;
    if (!mounted) return;
    setState(() {
      _name = (values['profile_name'] as String? ?? '').trim();
      _photo = photo;
      _accounts = (accounts['n'] as num).toInt();
      _labels = (labels['n'] as num).toInt();
      _loans = (loans['n'] as num).toInt();
      _ready = true;
    });
  }

  String get _initials {
    final parts = _name
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .take(2);
    return parts.map((part) => part.substring(0, 1)).join().toUpperCase();
  }

  Future<void> _edit() async {
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => ProfilePage(db: widget.db)),
    );
    if (changed == true) {
      await _load();
      await widget.onChanged();
    }
  }

  Widget _cell({
    required String glyph,
    required String title,
    required Color tint,
    required VoidCallback onTap,
  }) => GlassTap(
    label: title,
    onTap: onTap,
    child: ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 62),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 7),
        child: Row(
          children: [
            Container(
              width: 37,
              height: 37,
              decoration: BoxDecoration(
                color: tint.withValues(alpha: 0.09),
                borderRadius: BorderRadius.circular(13),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.047),
                ),
              ),
              child: Center(child: GlassGlyph(glyph, size: 20, color: tint)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: glassText(14, weight: FontWeight.w500, spacing: -0.2),
              ),
            ),
            GlassGlyph(
              'g869254026',
              size: 16,
              color: Colors.white.withValues(alpha: 0.576),
            ),
          ],
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final skin = GlassScope.of(context).skin;
    final divider = Divider(
      height: 1,
      indent: 49,
      color: Colors.white.withValues(alpha: 0.09),
    );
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
                          s.myProfile,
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
                      SizedBox.square(
                        dimension: 48,
                        child: Center(
                          child: GlassTap(
                            label: s.editProfile,
                            onTap: _edit,
                            child: GlassPanel(
                              light: true,
                              radius: 30,
                              padding: EdgeInsets.zero,
                              child: const SizedBox.square(
                                dimension: 41,
                                child: Center(
                                  child: GlassGlyph('ge34180ca8', size: 20),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Expanded(
                child: !_ready
                    ? const Center(child: CircularProgressIndicator())
                    : ListView(
                        padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
                        children: [
                          SizedBox(
                            height: 140,
                            child: Center(
                              child: Stack(
                                alignment: Alignment.center,
                                children: [
                                  Container(
                                    width: 138,
                                    height: 138,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: Colors.white.withValues(
                                          alpha: 0.05,
                                        ),
                                      ),
                                    ),
                                  ),
                                  Container(
                                    width: 104,
                                    height: 104,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: Colors.white.withValues(
                                          alpha: 0.07,
                                        ),
                                      ),
                                    ),
                                  ),
                                  Container(
                                    width: 78,
                                    height: 78,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      gradient: LinearGradient(
                                        begin: Alignment.topLeft,
                                        end: Alignment.bottomRight,
                                        colors: [
                                          Color.alphaBlend(
                                            Colors.white.withValues(alpha: 0.3),
                                            skin.accent,
                                          ),
                                          skin.accent.withValues(alpha: 0.45),
                                        ],
                                      ),
                                      border: Border.all(
                                        color: Colors.white.withValues(
                                          alpha: 0.2,
                                        ),
                                      ),
                                    ),
                                    child: ClipOval(
                                      child: _photo == null
                                          ? Center(
                                              child: Text(
                                                _initials.isEmpty
                                                    ? 'P'
                                                    : _initials,
                                                style: glassText(
                                                  31,
                                                  weight: FontWeight.w600,
                                                ),
                                              ),
                                            )
                                          : Image.memory(
                                              _photo!,
                                              fit: BoxFit.cover,
                                              errorBuilder: (_, _, _) => Center(
                                                child: Text(
                                                  _initials,
                                                  style: glassText(
                                                    31,
                                                    weight: FontWeight.w600,
                                                  ),
                                                ),
                                              ),
                                            ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          Text(
                            _name.isEmpty ? s.localProfile : _name,
                            textAlign: TextAlign.center,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: glassText(
                              25,
                              weight: FontWeight.w600,
                              spacing: -0.8,
                            ),
                          ),
                          Text(
                            '${s.localProfile} · ${s.thisDevice}',
                            textAlign: TextAlign.center,
                            style: glassText(
                              13.5,
                              family: 'Inter',
                              color: GlassScope.of(context).secondaryInk,
                              spacing: -0.18,
                            ),
                          ),
                          const SizedBox(height: 22),
                          GlassPanel(
                            light: true,
                            shine: true,
                            radius: 23,
                            padding: const EdgeInsets.all(16),
                            child: IntrinsicHeight(
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  for (final (i, entry) in [
                                    (s.accounts, '$_accounts'),
                                    (s.labels, '$_labels'),
                                    (s.loans, '$_loans'),
                                  ].indexed) ...[
                                    if (i > 0)
                                      Container(
                                        width: 1,
                                        color: Colors.white.withValues(
                                          alpha: 0.075,
                                        ),
                                      ),
                                    Expanded(
                                      child: Padding(
                                        padding: EdgeInsets.only(
                                          left: i == 0 ? 0 : 16,
                                        ),
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              entry.$1,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: glassText(
                                                12.5,
                                                family: 'Inter',
                                                color: GlassScope.of(context)
                                                    .secondaryInk,
                                              ),
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              entry.$2,
                                              style: glassText(
                                                16.5,
                                                weight: FontWeight.w600,
                                                spacing: -0.35,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.fromLTRB(2, 22, 2, 10),
                            child: Text(
                              s.preferences,
                              style: glassText(
                                16,
                                weight: FontWeight.w600,
                                spacing: -0.45,
                              ),
                            ),
                          ),
                          GlassPanel(
                            light: true,
                            radius: 23,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 3,
                            ),
                            child: Column(
                              children: [
                                _cell(
                                  glyph: 'gf4078de79',
                                  title: s.appearance,
                                  tint: const Color(0xFFBCA0FF),
                                  onTap: () async {
                                    await Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) => AppearancePage(
                                          db: widget.db,
                                          opaqueNavigation:
                                              widget.opaqueNavigation,
                                          onChanged: widget.onChanged,
                                        ),
                                      ),
                                    );
                                    if (mounted) setState(() {});
                                  },
                                ),
                                divider,
                                _cell(
                                  glyph: 'g78aacce3c',
                                  title: s.language,
                                  tint: const Color(0xFF8DBEFF),
                                  onTap: () async {
                                    await Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) => AppearancePage(
                                          db: widget.db,
                                          opaqueNavigation:
                                              widget.opaqueNavigation,
                                          onChanged: widget.onChanged,
                                        ),
                                      ),
                                    );
                                  },
                                ),
                                divider,
                                _cell(
                                  glyph: 'gcd00620c7',
                                  title: s.appLock,
                                  tint: const Color(0xFF80CEC4),
                                  onTap: () => Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => const LockSettingsPage(),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.fromLTRB(4, 14, 4, 0),
                            child: Text(
                              s.profileLocalHelp,
                              style: glassText(
                                12.5,
                                family: 'Inter',
                                color: GlassScope.of(context).secondaryInk,
                                spacing: 0.01,
                              ),
                            ),
                          ),
                        ],
                      ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 6, 20, 18),
                child: GlassAction(
                  text: s.editProfile,
                  leading: const GlassGlyph('ge34180ca8', size: 20),
                  onPressed: _edit,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class PrivacyTermsPage extends StatelessWidget {
  const PrivacyTermsPage({super.key});
  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    final skin = GlassScope.of(context).skin;
    Widget cell({
      required String glyph,
      required Color tint,
      required String title,
      required String subtitle,
      required VoidCallback onTap,
    }) => GlassTap(
      label: title,
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 62),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 7),
          child: Row(
            children: [
              Container(
                width: 37,
                height: 37,
                decoration: BoxDecoration(
                  color: tint.withValues(alpha: 0.09),
                  borderRadius: BorderRadius.circular(13),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.047),
                  ),
                ),
                child: Center(child: GlassGlyph(glyph, size: 20, color: tint)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: glassText(
                        14,
                        weight: FontWeight.w500,
                        spacing: -0.2,
                      ),
                    ),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: glassText(
                        12,
                        family: 'Inter',
                        color: GlassScope.of(context).secondaryInk,
                        spacing: -0.1,
                      ),
                    ),
                  ],
                ),
              ),
              GlassGlyph(
                'g869254026',
                size: 16,
                color: Colors.white.withValues(alpha: 0.576),
              ),
            ],
          ),
        ),
      ),
    );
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
                          s.privacyTerms,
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
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
                  children: [
                    SizedBox(
                      height: 140,
                      child: Center(
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            Container(
                              width: 138,
                              height: 138,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.05),
                                ),
                              ),
                            ),
                            Container(
                              width: 108,
                              height: 108,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.07),
                                ),
                              ),
                            ),
                            Container(
                              width: 78,
                              height: 78,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: [
                                    Color.alphaBlend(
                                      Colors.white.withValues(alpha: 0.35),
                                      skin.accent,
                                    ),
                                    skin.accent.withValues(alpha: 0.55),
                                  ],
                                ),
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.2),
                                ),
                              ),
                              child: const Center(
                                child: Icon(
                                  Icons.verified_user_outlined,
                                  size: 34,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    Text(
                      s.yourDataInPaisaro,
                      textAlign: TextAlign.center,
                      style: glassText(
                        25,
                        weight: FontWeight.w600,
                        spacing: -0.8,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      s.reviewLocalData,
                      textAlign: TextAlign.center,
                      style: glassText(
                        13.5,
                        family: 'Inter',
                        color: GlassScope.of(context).secondaryInk,
                        spacing: -0.18,
                      ),
                    ),
                    const SizedBox(height: 22),
                    GlassPanel(
                      light: true,
                      radius: 23,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 3,
                      ),
                      child: Column(
                        children: [
                          cell(
                            glyph: 'gcd00620c7',
                            tint: const Color(0xFF80CEC4),
                            title: s.privacyPolicy,
                            subtitle: s.localDataPermissions,
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => LegalPage(
                                  title: s.privacyPolicy,
                                  body: s.privacyBody,
                                ),
                              ),
                            ),
                          ),
                          Divider(
                            height: 1,
                            indent: 49,
                            color: Colors.white.withValues(alpha: 0.09),
                          ),
                          cell(
                            glyph: 'g1d13b15d7',
                            tint: const Color(0xFFBCA0FF),
                            title: s.termsConditions,
                            subtitle: s.usingPaisaro,
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => LegalPage(
                                  title: s.termsConditions,
                                  body: s.termsBody,
                                ),
                              ),
                            ),
                          ),
                          Divider(
                            height: 1,
                            indent: 49,
                            color: Colors.white.withValues(alpha: 0.09),
                          ),
                          cell(
                            glyph: 'g444a2b91c',
                            tint: const Color(0xFF8DBEFF),
                            title: s.licenses,
                            subtitle: s.fontsIconsLibraries,
                            onTap: () => showLicensePage(
                              context: context,
                              applicationName: s.brand,
                              applicationVersion: appVersion,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 6, 20, 18),
                child: GlassAction(
                  text: s.done,
                  leading: const GlassGlyph('g38e28494f', size: 20),
                  onPressed: () => Navigator.maybePop(context),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

Widget _prefsTopBar(
  BuildContext context,
  String title, {
  VoidCallback? onBack,
}) => SizedBox(
  height: 55,
  child: Row(
    children: [
      SizedBox.square(
        dimension: 48,
        child: Center(
          child: GlassTap(
            label: MaterialLocalizations.of(context).backButtonTooltip,
            onTap: onBack ?? () => Navigator.maybePop(context),
            child: GlassPanel(
              light: true,
              radius: 30,
              padding: EdgeInsets.zero,
              child: const SizedBox.square(
                dimension: 41,
                child: Center(child: GlassGlyph('g7bd42deba', size: 20)),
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
          style: glassText(18, weight: FontWeight.w600, spacing: -0.55),
        ),
      ),
      const SizedBox(width: 48),
    ],
  ),
);

Widget _prefsSpot(BuildContext context, IconData icon) {
  final skin = GlassScope.of(context).skin;
  return SizedBox(
    height: 140,
    child: Center(
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: 138,
            height: 138,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white.withValues(alpha: 0.05)),
            ),
          ),
          Container(
            width: 108,
            height: 108,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white.withValues(alpha: 0.07)),
            ),
          ),
          Container(
            width: 78,
            height: 78,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color.alphaBlend(
                    Colors.white.withValues(alpha: 0.35),
                    skin.accent,
                  ),
                  skin.accent.withValues(alpha: 0.55),
                ],
              ),
              border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
            ),
            child: Center(child: Icon(icon, size: 34, color: Colors.white)),
          ),
        ],
      ),
    ),
  );
}

Widget _prefsTitle(BuildContext context, String title, String help) => Column(
  children: [
    Text(
      title,
      textAlign: TextAlign.center,
      style: glassText(25, weight: FontWeight.w600, spacing: -0.8),
    ),
    const SizedBox(height: 4),
    Text(
      help,
      textAlign: TextAlign.center,
      style: glassText(
        13.5,
        family: 'Inter',
        color: GlassScope.of(context).secondaryInk,
        spacing: -0.18,
      ),
    ),
  ],
);

Widget _prefsCell(
  BuildContext context, {
  required IconData icon,
  required Color tint,
  required String title,
  String? subtitle,
  Widget? trailing,
  VoidCallback? onTap,
}) {
  final row = ConstrainedBox(
    constraints: const BoxConstraints(minHeight: 62),
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        children: [
          Container(
            width: 37,
            height: 37,
            decoration: BoxDecoration(
              color: tint.withValues(alpha: 0.09),
              borderRadius: BorderRadius.circular(13),
              border: Border.all(color: Colors.white.withValues(alpha: 0.047)),
            ),
            child: Center(child: Icon(icon, size: 20, color: tint)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: glassText(14, weight: FontWeight.w500, spacing: -0.2),
                ),
                if (subtitle != null)
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: glassText(
                      12,
                      family: 'Inter',
                      color: GlassScope.of(context).secondaryInk,
                      spacing: -0.1,
                    ),
                  ),
              ],
            ),
          ),
          if (trailing != null) ...[const SizedBox(width: 8), trailing],
        ],
      ),
    ),
  );
  return onTap == null ? row : GlassTap(onTap: onTap, child: row);
}

Widget _radioChoice(BuildContext context, bool selected) {
  final skin = GlassScope.of(context).skin;
  return Container(
    width: 22,
    height: 22,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      gradient: selected
          ? LinearGradient(
              colors: [
                Color.alphaBlend(
                  Colors.white.withValues(alpha: 0.3),
                  skin.accent,
                ),
                skin.accent,
              ],
            )
          : null,
      border: Border.all(
        color: selected
            ? Colors.white.withValues(alpha: 0.19)
            : Colors.white.withValues(alpha: 0.36),
      ),
    ),
    child: selected
        ? const Center(
            child: GlassGlyph('g38e28494f', size: 14, color: Colors.white),
          )
        : null,
  );
}

class LanguagePage extends ConsumerStatefulWidget {
  const LanguagePage({super.key, required this.db});
  final Ledger db;
  @override
  ConsumerState<LanguagePage> createState() => _LanguagePageState();
}

class _LanguagePageState extends ConsumerState<LanguagePage> {
  late String draft = ref.read(language);

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: GlassCanvas(
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: _prefsTopBar(context, s.language),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
                  children: [
                    _prefsSpot(context, Icons.translate_rounded),
                    _prefsTitle(
                      context,
                      s.chooseYourLanguage,
                      s.changeLanguageHelp,
                    ),
                    const SizedBox(height: 22),
                    GlassPanel(
                      light: true,
                      radius: 23,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 3,
                      ),
                      child: Column(
                        children: [
                          _prefsCell(
                            context,
                            icon: Icons.language,
                            tint: const Color(0xFF8DBEFF),
                            title: s.english,
                            subtitle: s.english,
                            trailing: _radioChoice(context, draft == 'en'),
                            onTap: () => setState(() => draft = 'en'),
                          ),
                          Divider(
                            height: 1,
                            indent: 49,
                            color: Colors.white.withValues(alpha: 0.09),
                          ),
                          _prefsCell(
                            context,
                            icon: Icons.translate,
                            tint: const Color(0xFFBCA0FF),
                            title: s.hindi,
                            subtitle: s.hindi,
                            trailing: _radioChoice(context, draft == 'hi'),
                            onTap: () => setState(() => draft = 'hi'),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 6, 20, 18),
                child: GlassAction(
                  text: s.saveLanguage,
                  leading: const GlassGlyph('g38e28494f', size: 20),
                  onPressed: () async {
                    ref.read(language.notifier).change(draft);
                    await widget.db.setting('language', draft);
                    if (context.mounted) Navigator.pop(context);
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class DefaultAccountPage extends StatefulWidget {
  const DefaultAccountPage({
    super.key,
    required this.db,
    required this.accounts,
    required this.onChanged,
  });
  final Ledger db;
  final List<Map<String, dynamic>> accounts;
  final Future<void> Function() onChanged;
  @override
  State<DefaultAccountPage> createState() => _DefaultAccountPageState();
}

class _DefaultAccountPageState extends State<DefaultAccountPage> {
  late int? selected =
      widget.accounts.where((a) => a['preferred'] == 1).firstOrNull?['id']
          as int? ??
      widget.accounts.firstOrNull?['id'] as int?;

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    final active = widget.accounts.where((a) => a['archived'] == 0).toList();
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: GlassCanvas(
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: _prefsTopBar(context, s.defaultAccount),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
                  children: [
                    Text(
                      s.payFrom,
                      style: glassText(
                        38,
                        weight: FontWeight.w600,
                        spacing: -1.2,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      s.defaultAccountHelp,
                      style: glassText(
                        13.5,
                        family: 'Inter',
                        color: GlassScope.of(context).secondaryInk,
                      ),
                    ),
                    const SizedBox(height: 20),
                    GlassPanel(
                      light: true,
                      radius: 23,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 3,
                      ),
                      child: Column(
                        children: [
                          for (var i = 0; i < active.length; i++) ...[
                            if (i > 0)
                              Divider(
                                height: 1,
                                indent: 49,
                                color: Colors.white.withValues(alpha: 0.09),
                              ),
                            _prefsCell(
                              context,
                              icon: Icons.account_balance_outlined,
                              tint: active[i]['kind'] == 'Credit'
                                  ? const Color(0xFFBCA0FF)
                                  : const Color(0xFF8DBEFF),
                              title: active[i]['name'] as String,
                              subtitle: active[i]['kind'] as String,
                              trailing: _radioChoice(
                                context,
                                selected == active[i]['id'],
                              ),
                              onTap: () => setState(
                                () => selected = active[i]['id'] as int,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(4, 14, 4, 0),
                      child: Text(
                        s.chooseDifferentAccount,
                        style: glassText(
                          12.5,
                          family: 'Inter',
                          color: GlassScope.of(context).secondaryInk,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 6, 20, 18),
                child: GlassAction(
                  text: s.setDefault,
                  leading: const GlassGlyph('g38e28494f', size: 20),
                  onPressed: selected == null
                      ? null
                      : () async {
                          final row = widget.accounts.firstWhere(
                            (a) => a['id'] == selected,
                          );
                          await widget.db.updateAccount(
                            selected!,
                            row['name'] as String,
                            archived: false,
                            included: row['included'] == 1,
                            preferred: true,
                          );
                          await widget.onChanged();
                          if (context.mounted) Navigator.pop(context);
                        },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class AmountPrivacyPage extends StatefulWidget {
  const AmountPrivacyPage({
    super.key,
    required this.db,
    required this.hidden,
    required this.accounts,
    required this.onChanged,
  });
  final Ledger db;
  final bool hidden;
  final List<Map<String, dynamic>> accounts;
  final Future<void> Function() onChanged;
  @override
  State<AmountPrivacyPage> createState() => _AmountPrivacyPageState();
}

class _AmountPrivacyPageState extends State<AmountPrivacyPage> {
  late bool hidden = widget.hidden;
  final account = Map<String, dynamic>.from(const {
    'name': 'HDFC Bank',
    'kind': 'Bank',
  });

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    final skin = GlassScope.of(context).skin;
    final real = widget.accounts.firstOrNull;
    final name = real?['name'] as String? ?? account['name'] as String;
    final kind = real?['kind'] as String? ?? account['kind'] as String;
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: GlassCanvas(
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: _prefsTopBar(context, s.balancePrivacy),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
                  children: [
                    _prefsSpot(context, Icons.visibility_off_outlined),
                    _prefsTitle(
                      context,
                      hidden ? s.amountsHidden : s.amountsVisible,
                      s.hideBalancesHelp,
                    ),
                    const SizedBox(height: 22),
                    GlassPanel(
                      light: true,
                      shine: true,
                      radius: 23,
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 37,
                                height: 37,
                                decoration: BoxDecoration(
                                  color: const Color(0xFF8DBEFF)
                                      .withValues(alpha: 0.09),
                                  borderRadius: BorderRadius.circular(13),
                                ),
                                child: const Center(
                                  child: Icon(
                                    Icons.account_balance_outlined,
                                    size: 20,
                                    color: Color(0xFF8DBEFF),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      name,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: glassText(
                                        15,
                                        weight: FontWeight.w600,
                                      ),
                                    ),
                                    Text(
                                      kind,
                                      style: glassText(
                                        12,
                                        family: 'Inter',
                                        color: GlassScope.of(context)
                                            .secondaryInk,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          Align(
                            alignment: Alignment.centerLeft,
                            child: Text(
                              hidden ? '₹ ● ● ● ● ●' : '₹ 1,24,500.00',
                              style: glassText(
                                24,
                                weight: FontWeight.w600,
                                spacing: -0.6,
                              ),
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.only(top: 14),
                            child: Divider(
                              height: 1,
                              color: Colors.white.withValues(alpha: 0.075),
                            ),
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      s.income,
                                      style: glassText(
                                        12.5,
                                        family: 'Inter',
                                        color: GlassScope.of(context)
                                            .secondaryInk,
                                      ),
                                    ),
                                    Text(
                                      hidden ? '₹ ● ● ● ●' : '₹ 45,000.00',
                                      style: glassText(15),
                                    ),
                                  ],
                                ),
                              ),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      s.expenses,
                                      style: glassText(
                                        12.5,
                                        family: 'Inter',
                                        color: GlassScope.of(context)
                                            .secondaryInk,
                                      ),
                                    ),
                                    Text(
                                      hidden ? '₹ ● ● ● ●' : '₹ 28,400.00',
                                      style: glassText(15),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    GlassPanel(
                      light: true,
                      radius: 23,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 3,
                      ),
                      child: _prefsCell(
                        context,
                        icon: Icons.visibility_outlined,
                        tint: skin.accent,
                        title: s.showAmounts,
                        subtitle: s.acrossPaisaro,
                        trailing: Switch.adaptive(
                          value: !hidden,
                          activeThumbColor: skin.accent,
                          onChanged: (value) => _apply(!value),
                        ),
                        onTap: () => _apply(!hidden),
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 6, 20, 18),
                child: GlassAction(
                  text: hidden ? s.showAmounts : s.hideAmounts,
                  leading: Icon(
                    hidden
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                    size: 20,
                    color: Colors.white,
                  ),
                  onPressed: () => _apply(!hidden),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _apply(bool value) async {
    setState(() => hidden = value);
    await widget.db.setting('hidden', value.toString());
    await widget.onChanged();
  }
}
