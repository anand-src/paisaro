import 'package:flutter/material.dart';
import 'package:paisaro_glass/paisaro_glass.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

import '../core/database.dart';
import '../l10n/app_localizations.dart';
import 'design.dart';

final _plugin = FlutterLocalNotificationsPlugin();
Future<void> _initialize() async {
  await _plugin.initialize(
    settings: const InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      iOS: DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      ),
    ),
  );
}

Future<void> _queue = Future.value();
Future<void> syncAlerts(Ledger db, AppLocalizations s) {
  final work = _queue.then((_) async {
    await db.reconcileAlerts(DateTime.now());
    final rows = await db.rows(
      'SELECT * FROM alerts WHERE (active=1 AND armed=0) OR (active=0 AND armed=1)',
    );
    if (rows.isEmpty) return;
    await _initialize();
    final details = NotificationDetails(
      android: AndroidNotificationDetails(
        'paisaro_reminders',
        s.notifications,
        visibility: NotificationVisibility.private,
      ),
      iOS: const DarwinNotificationDetails(),
    );
    for (final r in rows) {
      final id = r['id'] as int;
      if (r['active'] == 0) {
        await _plugin.cancel(id: id);
      } else {
        final when = DateTime.fromMillisecondsSinceEpoch(r['due']);
        if (when.isAfter(DateTime.now())) {
          await _plugin.zonedSchedule(
            id: id,
            scheduledDate: tz.TZDateTime.from(when, tz.UTC),
            notificationDetails: details,
            androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
            title: s.brand,
            body: s.reviewAlert,
          );
        } else {
          await _plugin.show(
            id: id,
            title: s.brand,
            body: s.reviewAlert,
            notificationDetails: details,
          );
        }
      }
      await db.customStatement('UPDATE alerts SET armed=active WHERE id=?', [
        id,
      ]);
    }
  });
  _queue = work.catchError((Object _) {});
  return work;
}

Future<void> cancelAllNotifications() async {
  try {
    await _initialize();
    await _plugin.cancelAll();
  } catch (_) {
    // Notifications may be unavailable in tests or on unsupported platforms.
  }
}

class AlertsPage extends StatefulWidget {
  final Ledger db;
  final String Function(int) money;
  final String Function(String) category;
  final Future<void> Function() onChanged;
  const AlertsPage({
    super.key,
    required this.db,
    required this.money,
    required this.category,
    required this.onChanged,
  });
  @override
  State<AlertsPage> createState() => _AlertsPageState();
}

class _AlertsPageState extends State<AlertsPage> {
  AppLocalizations get s => AppLocalizations.of(context);
  bool busy = false;
  String? error;
  late Future<List<List<Map<String, dynamic>>>> records;

  Future<List<List<Map<String, dynamic>>>> _load() => Future.wait([
    widget.db.rows('SELECT * FROM settings'),
    widget.db.rows('SELECT * FROM alerts WHERE active=1 ORDER BY due'),
  ]);

  /// Re-runs the queries only after a real change, instead of on every rebuild.
  void _reload() {
    if (!mounted) return;
    setState(() {
      records = _load();
    });
  }

  @override
  void initState() {
    super.initState();
    records = _load();
  }

  Future<void> toggle(String key, bool value) async {
    setState(() => busy = true);
    try {
      if (value) {
        await _initialize();
        final allowed = await _plugin
            .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin
            >()
            ?.requestNotificationsPermission();
        if (allowed == false) {
          if (mounted) setState(() => error = s.permissionDenied);
          return;
        }
      }
      if (key == 'backup' && value) {
        await widget.db.setting(
          'backup_anchor',
          DateTime.now().millisecondsSinceEpoch.toString(),
        );
      }
      await widget.db.setting('notify_$key', value.toString());
      if (mounted) await syncAlerts(widget.db, s);
    } catch (_) {
      if (mounted) setState(() => error = s.failed);
    } finally {
      if (mounted) setState(() => busy = false);
      _reload();
    }
  }

  bool _preferences = false;

  Widget _circle(String glyph, String label, VoidCallback? onTap) =>
      SizedBox.square(
        dimension: 48,
        child: Center(
          child: GlassTap(
            label: label,
            onTap: onTap,
            child: GlassPanel(
              light: true,
              radius: 30,
              padding: EdgeInsets.zero,
              child: SizedBox.square(
                dimension: 41,
                child: Center(child: GlassGlyph(glyph, size: 20)),
              ),
            ),
          ),
        ),
      );

  Widget _cell({
    required String glyph,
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

  Widget _section(String title, {Widget? trailing}) => Padding(
    padding: const EdgeInsets.fromLTRB(2, 22, 2, 10),
    child: Row(
      children: [
        Expanded(
          child: Text(
            title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: glassText(16, weight: FontWeight.w600, spacing: -0.45),
          ),
        ),
        if (trailing != null)
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerRight,
              child: trailing,
            ),
          ),
      ],
    ),
  );

  Widget _pane({
    required Widget child,
    bool shine = false,
    EdgeInsets? padding,
  }) => GlassPanel(
    light: true,
    shine: shine,
    radius: 23,
    padding: padding ?? const EdgeInsets.symmetric(horizontal: 16, vertical: 3),
    child: child,
  );

  Color _tint(String kind) => switch (kind) {
    'card' => const Color(0xFFBCA0FF),
    'iou' => const Color(0xFF80CEC4),
    'budget' || 'budget80' => const Color(0xFFFFC46B),
    'backup' => const Color(0xFF8DBEFF),
    _ => GlassScope.of(context).skin.accent,
  };

  String _glyph(String kind) => switch (kind) {
    'card' => 'gf9c776e1d',
    'iou' => 'g94b1db37c',
    'budget' || 'budget80' => 'g2be51ad64',
    'backup' => 'g09e56a951',
    _ => 'geec4ccff7',
  };

  @override
  Widget build(BuildContext context) {
    final names = {
      'emi': s.loans,
      'iou': s.ious,
      'card': s.creditCard,
      'budget': s.budgets,
      'backup': s.backup,
    };
    final skin = GlassScope.of(context).skin;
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
                      _circle(
                        'g7bd42deba',
                        MaterialLocalizations.of(context).backButtonTooltip,
                        () => Navigator.maybePop(context),
                      ),
                      Expanded(
                        child: Text(
                          _preferences
                              ? s.reminderPreferences
                              : s.notifications,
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
                      _circle(
                        'gca7ef9f2d',
                        s.reminderPreferences,
                        () => setState(() => _preferences = !_preferences),
                      ),
                    ],
                  ),
                ),
              ),
              Expanded(
                child: FutureBuilder(
                  future: records,
                  builder: (ctx, snap) {
                    if (snap.hasError) return Text(s.failed);
                    if (!snap.hasData) return const LinearProgressIndicator();
                    final prefs = {
                      for (final r in snap.data![0]) r['key']: r['value'],
                    };
                    final alerts = snap.data![1];
                    if (_preferences) {
                      return ListView(
                        padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
                        children: [
                          _pane(
                            shine: true,
                            child: _cell(
                              glyph: 'g651a814b6',
                              tint: const Color(0xFF80CEC4),
                              title: s.reminderPreferences,
                              subtitle: s.notifications,
                              trailing: Container(
                                height: 25,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0x1757EB9C),
                                  borderRadius: BorderRadius.circular(50),
                                ),
                                child: Center(
                                  widthFactor: 1,
                                  child: Text(
                                    s.onLabel,
                                    style: glassText(
                                      11.4,
                                      weight: FontWeight.w600,
                                      color: const Color(0xFF77E6B6),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          _section(s.reminderPreferences),
                          _pane(
                            child: Column(
                              children: [
                                for (var i = 0; i < names.length; i++) ...[
                                  if (i > 0)
                                    Divider(
                                      height: 1,
                                      indent: 49,
                                      color: Colors.white.withValues(
                                        alpha: 0.09,
                                      ),
                                    ),
                                  _cell(
                                    glyph: _glyph(names.keys.elementAt(i)),
                                    tint: _tint(names.keys.elementAt(i)),
                                    title: names.values.elementAt(i),
                                    trailing: _AlertToggle(
                                      value:
                                          prefs['notify_${names.keys.elementAt(i)}'] ==
                                          'true',
                                      onChanged: busy
                                          ? null
                                          : (v) => toggle(
                                              names.keys.elementAt(i),
                                              v,
                                            ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          _section(s.weekly),
                          GlassPanel(
                            light: true,
                            radius: 27,
                            padding: const EdgeInsets.all(4),
                            child: Row(
                              children: [
                                for (final value in ['weekly', 'monthly'])
                                  Expanded(
                                    child: GlassTap(
                                      label: value == 'weekly'
                                          ? s.weekly
                                          : s.monthly,
                                      selected:
                                          (prefs['backup_frequency'] ??
                                              'weekly') ==
                                          value,
                                      onTap: () async {
                                        await widget.db.setting(
                                          'backup_frequency',
                                          value,
                                        );
                                        if (prefs['notify_backup'] == 'true') {
                                          await toggle('backup', true);
                                        } else {
                                          _reload();
                                        }
                                      },
                                      child: Container(
                                        height: 38,
                                        alignment: Alignment.center,
                                        decoration:
                                            (prefs['backup_frequency'] ??
                                                    'weekly') ==
                                                value
                                            ? BoxDecoration(
                                                borderRadius:
                                                    BorderRadius.circular(24),
                                                gradient: LinearGradient(
                                                  begin: Alignment.topLeft,
                                                  end: Alignment.bottomRight,
                                                  colors: [
                                                    Color.alphaBlend(
                                                      Colors.white.withValues(
                                                        alpha: 0.3,
                                                      ),
                                                      skin.accent,
                                                    ),
                                                    skin.accent,
                                                  ],
                                                ),
                                              )
                                            : null,
                                        child: Text(
                                          value == 'weekly'
                                              ? s.weekly
                                              : s.monthly,
                                          style: glassText(
                                            13,
                                            weight: FontWeight.w500,
                                            color:
                                                (prefs['backup_frequency'] ??
                                                        'weekly') ==
                                                    value
                                                ? Colors.white
                                                : GlassScope.of(context).light
                                                ? GlassScope.of(context)
                                                      .mutedInk
                                                : const Color(0xFFD0CBD2),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          if (error != null)
                            Padding(
                              padding: const EdgeInsets.only(top: 10),
                              child: Text(
                                error!,
                                style: glassText(
                                  12.5,
                                  family: 'Inter',
                                  color: const Color(0xFFFF8797),
                                ),
                              ),
                            ),
                          Padding(
                            padding: const EdgeInsets.fromLTRB(4, 14, 4, 0),
                            child: Text(
                              s.notificationHelp,
                              style: glassText(
                                12.5,
                                family: 'Inter',
                                color: GlassScope.of(context).secondaryInk,
                                spacing: 0.01,
                              ),
                            ),
                          ),
                        ],
                      );
                    }
                    return ListView(
                      padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
                      children: [
                        if (error != null)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: Text(
                              error!,
                              style: glassText(
                                12.5,
                                family: 'Inter',
                                color: const Color(0xFFFF8797),
                              ),
                            ),
                          ),
                        _section(
                          s.recentAlerts,
                          trailing: GlassTap(
                            label: s.markAllRead,
                            onTap: () async {
                              await widget.db.customStatement(
                                'UPDATE alerts SET seen=1 WHERE seen=0',
                              );
                              _reload();
                            },
                            child: Text(
                              s.markAllRead,
                              style: glassText(
                                12.5,
                                weight: FontWeight.w500,
                                color: GlassScope.of(context).link,
                              ),
                            ),
                          ),
                        ),
                        if (alerts.isEmpty)
                          _pane(
                            child: EmptyState(
                              icon: Icons.notifications_none_outlined,
                              title: s.noReminders,
                              message: s.notificationHelp,
                            ),
                          )
                        else
                          _pane(
                            child: Column(
                              children: [
                                for (var i = 0; i < alerts.length; i++) ...[
                                  if (i > 0)
                                    Divider(
                                      height: 1,
                                      indent: 49,
                                      color: Colors.white.withValues(
                                        alpha: 0.09,
                                      ),
                                    ),
                                  _cell(
                                    glyph: _glyph(alerts[i]['kind'] as String),
                                    tint: _tint(alerts[i]['kind'] as String),
                                    title:
                                        names[alerts[i]['kind']] ??
                                        (alerts[i]['kind'] == 'budget80'
                                            ? s.nearLimit
                                            : s.overBudget),
                                    subtitle: MaterialLocalizations.of(ctx)
                                        .formatMediumDate(
                                          DateTime.fromMillisecondsSinceEpoch(
                                            alerts[i]['due'] as int,
                                          ),
                                        ),
                                    trailing: alerts[i]['seen'] == 0
                                        ? Container(
                                            height: 25,
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 10,
                                            ),
                                            decoration: BoxDecoration(
                                              color: skin.accent.withValues(
                                                alpha: 0.18,
                                              ),
                                              borderRadius:
                                                  BorderRadius.circular(50),
                                            ),
                                            child: Center(
                                              widthFactor: 1,
                                              child: Text(
                                                s.newLabel,
                                                style: glassText(
                                                  11.4,
                                                  weight: FontWeight.w600,
                                                  color: GlassScope.of(context)
                                                      .link,
                                                ),
                                              ),
                                            ),
                                          )
                                        : const GlassGlyph(
                                            'g869254026',
                                            size: 16,
                                          ),
                                    onTap: () async {
                                      await widget.db.customStatement(
                                        'UPDATE alerts SET seen=1 WHERE id=?',
                                        [alerts[i]['id']],
                                      );
                                      _reload();
                                    },
                                  ),
                                ],
                              ],
                            ),
                          ),
                        _section(s.earlier),
                        _pane(
                          child: _cell(
                            glyph: 'g09e56a951',
                            tint: const Color(0xFFBCA0FF),
                            title: s.backup,
                            subtitle: s.backupReminderHelp,
                            trailing: const GlassGlyph('g869254026', size: 16),
                            onTap: () => setState(() => _preferences = true),
                          ),
                        ),
                        const SizedBox(height: 10),
                      ],
                    );
                  },
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 6, 20, 18),
                child: GlassAction(
                  text: _preferences ? s.done : s.reminderPreferences,
                  leading: GlassGlyph(
                    _preferences ? 'g38e28494f' : 'g651a814b6',
                    size: 20,
                  ),
                  onPressed: () => setState(() => _preferences = !_preferences),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AlertToggle extends StatelessWidget {
  const _AlertToggle({required this.value, required this.onChanged});
  final bool value;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    final skin = GlassScope.of(context).skin;
    return GestureDetector(
      onTap: onChanged == null ? null : () => onChanged!(!value),
      child: Semantics(
        toggled: value,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          width: 42,
          height: 25,
          padding: const EdgeInsets.all(3),
          alignment: value ? Alignment.centerRight : Alignment.centerLeft,
          decoration: BoxDecoration(
            gradient: value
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
            color: value ? null : Colors.white.withValues(alpha: 0.137),
            borderRadius: BorderRadius.circular(30),
          ),
          child: Container(
            width: 19,
            height: 19,
            decoration: const BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
            ),
          ),
        ),
      ),
    );
  }
}
