import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

import '../core/database.dart';
import '../l10n/app_localizations.dart';
import 'budgets.dart';
import 'design.dart';
import 'lending.dart';
import 'loans.dart';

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
    }
  }

  @override
  Widget build(BuildContext context) {
    final names = {
      'emi': s.loans,
      'iou': s.ious,
      'card': s.creditCard,
      'budget': s.budgets,
      'backup': s.backup,
    };
    return Scaffold(
      appBar: AppBar(title: Text(s.notifications)),
      body: FutureBuilder(
        future: Future.wait([
          widget.db.rows('SELECT * FROM settings'),
          widget.db.rows('SELECT * FROM alerts WHERE active=1 ORDER BY due'),
        ]),
        builder: (ctx, snap) {
          if (snap.hasError) return Text(s.failed);
          if (!snap.hasData) return const LinearProgressIndicator();
          final prefs = {for (final r in snap.data![0]) r['key']: r['value']};
          return ListView(
            padding: Brand.inset,
            children: [
              if (error != null) Text(error!),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  ActionChip(
                    avatar: const Icon(Icons.savings_outlined, size: 18),
                    label: Text(s.budgets),
                    onPressed: () async {
                      await Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => Budgets(
                            db: widget.db,
                            category: widget.category,
                            money: widget.money,
                          ),
                        ),
                      );
                      await widget.onChanged();
                    },
                  ),
                  ActionChip(
                    avatar: const Icon(Icons.calendar_month, size: 18),
                    label: Text(s.loans),
                    onPressed: () async {
                      await Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) =>
                              LoansPage(db: widget.db, money: widget.money),
                        ),
                      );
                      await widget.onChanged();
                    },
                  ),
                  ActionChip(
                    avatar: const Icon(Icons.handshake_outlined, size: 18),
                    label: Text(s.ious),
                    onPressed: () async {
                      await Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) =>
                              LendingPage(db: widget.db, money: widget.money),
                        ),
                      );
                      await widget.onChanged();
                    },
                  ),
                ],
              ),
              if (snap.data![1].any((r) => r['seen'] == 0))
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton.icon(
                    onPressed: () async {
                      await widget.db.customStatement(
                        'UPDATE alerts SET seen=1 WHERE seen=0',
                      );
                      if (mounted) setState(() {});
                    },
                    icon: const Icon(Icons.done_all),
                    label: Text(s.markAllRead),
                  ),
                ),
              const SizedBox(height: 24),
              SectionHeader(s.reminderPreferences),
              Panel(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    for (final e in names.entries)
                      SwitchListTile(
                        title: Text(e.value),
                        value: prefs['notify_${e.key}'] == 'true',
                        onChanged: busy ? null : (v) => toggle(e.key, v),
                      ),
                  ],
                ),
              ),
              if (prefs['notify_backup'] == 'true')
                DropdownButtonFormField<String>(
                  initialValue: prefs['backup_frequency'] ?? 'weekly',
                  items: [
                    DropdownMenuItem(value: 'weekly', child: Text(s.weekly)),
                    DropdownMenuItem(value: 'monthly', child: Text(s.monthly)),
                  ],
                  onChanged: (v) async {
                    await widget.db.setting('backup_frequency', v!);
                    await toggle('backup', true);
                  },
                ),
              const SizedBox(height: 24),
              SectionHeader(s.reminderHistory),
              if (snap.data![1].isEmpty)
                EmptyState(
                  icon: Icons.notifications_none_outlined,
                  title: s.noReminders,
                ),
              for (final r in snap.data![1])
                ListTile(
                  title: Text(
                    names[r['kind']] ??
                        (r['kind'] == 'budget80' ? s.nearLimit : s.overBudget),
                  ),
                  subtitle: Text(
                    MaterialLocalizations.of(ctx).formatMediumDate(
                      DateTime.fromMillisecondsSinceEpoch(r['due']),
                    ),
                  ),
                  leading: Icon(
                    r['seen'] == 1
                        ? Icons.mark_email_read
                        : Icons.mark_email_unread,
                  ),
                  trailing: Text(r['seen'] == 1 ? s.read : s.unread),
                  onTap: () async {
                    await widget.db.customStatement(
                      'UPDATE alerts SET seen=1 WHERE id=?',
                      [r['id']],
                    );
                    if (mounted) setState(() {});
                  },
                ),
            ],
          );
        },
      ),
    );
  }
}
