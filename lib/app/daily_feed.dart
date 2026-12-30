import 'package:flutter/material.dart';
import 'package:paisaro_glass/paisaro_glass.dart';

import '../core/database.dart';
import '../l10n/app_localizations.dart';
import 'design.dart';

/// One Home scroll, with lazy rows and bounded history pages.
class DailyHomeFeed extends StatefulWidget {
  const DailyHomeFeed({
    super.key,
    required this.db,
    required this.revision,
    required this.initial,
    required this.header,
    required this.row,
    required this.onViewAll,
    this.title,
  });
  final Ledger db;
  final int revision;
  final List<Map<String, dynamic>> initial;
  final Widget header;
  final Widget Function(Map<String, dynamic>) row;
  final VoidCallback onViewAll;
  final String? title;

  @override
  State<DailyHomeFeed> createState() => _DailyHomeFeedState();
}

class _DailyHomeFeedState extends State<DailyHomeFeed>
    with WidgetsBindingObserver {
  late List<Map<String, dynamic>> rows;
  bool more = false, loading = false, failed = false;
  int generation = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _reset();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Recompute Today/Yesterday after the app was away, possibly past midnight.
    if (state == AppLifecycleState.resumed && mounted) setState(() {});
  }

  void _reset() {
    generation++;
    // Never cut the newest day to a fixed row count: the whole first page is
    // kept and later pages continue from its oldest stamp.
    rows = List.of(widget.initial);
    more = widget.initial.length > 30;
    loading = failed = false;
  }

  @override
  void didUpdateWidget(covariant DailyHomeFeed oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.revision != widget.revision) _reset();
  }

  Future<void> _next() async {
    if (loading || !more) return;
    final ticket = generation;
    setState(() {
      loading = true;
      failed = false;
    });
    try {
      // Pages continue after everything loaded; a day split by the page size
      // is merged back into one group because grouping is by calendar date.
      final next = await widget.db.history(limit: 31, offset: rows.length);
      if (!mounted || ticket != generation) return;
      setState(() {
        rows.addAll(next.take(30));
        more = next.length > 30;
        loading = false;
      });
    } catch (_) {
      if (mounted && ticket == generation) {
        setState(() {
          loading = false;
          failed = true;
        });
      }
    }
  }

  DateTime _day(int stamp) {
    final date = DateTime.fromMillisecondsSinceEpoch(stamp);
    return DateTime(date.year, date.month, date.day);
  }

  String _dayLabel(
    BuildContext context,
    DateTime date,
    DateTime today,
    DateTime yesterday,
    AppLocalizations s,
  ) {
    if (date == today) return s.today;
    if (date == yesterday) return s.yesterday;
    final short = MaterialLocalizations.of(context).formatMediumDate(date);
    return date.year == today.year ? short : '$short ${date.year}';
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    final skin = GlassScope.of(context).skin;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = DateTime(now.year, now.month, now.day - 1);
    // Rows arrive newest first, so a day's first appearance also fixes the
    // group order; entries inside a day keep the ledger's stamp/id order.
    final groups = <DateTime, List<Map<String, dynamic>>>{};
    for (final row in rows) {
      groups.putIfAbsent(_day(row['stamp'] as int), () => []).add(row);
    }
    final grouped = groups.entries.toList(growable: false);
    return NotificationListener<ScrollNotification>(
      onNotification: (notice) {
        if (notice.depth == 0 && notice.metrics.extentAfter < 400 && !failed) {
          _next();
        }
        return false;
      },
      child: CustomScrollView(
        key: const PageStorageKey('home'),
        slivers: [
          SliverToBoxAdapter(child: widget.header),
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: Brand.screenX),
            sliver: SliverToBoxAdapter(
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      widget.title ?? s.transactions,
                      style: glassText(
                        16,
                        weight: FontWeight.w600,
                        spacing: -.45,
                      ),
                    ),
                  ),
                  ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: MediaQuery.sizeOf(context).width * .45,
                    ),
                    child: TextButton(
                      onPressed: widget.onViewAll,
                      style: TextButton.styleFrom(
                        minimumSize: const Size(48, 48),
                      ),
                      child: Text(
                        s.viewAll,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: glassText(
                          12.5,
                          weight: FontWeight.w500,
                          color: GlassScope.of(context).link,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: Brand.screenX),
            sliver: SliverList.builder(
              itemCount: grouped.isEmpty ? 1 : grouped.length,
              itemBuilder: (context, index) {
                if (grouped.isEmpty) {
                  return GlassPanel(
                    light: true,
                    child: Text(
                      s.noTransactionsYetTapToRecordYourFirstOne,
                      style: glassText(
                        13,
                        family: 'Inter',
                        color: GlassScope.of(context).light
                            ? GlassScope.of(context).mutedInk
                            : skin.muted,
                      ),
                    ),
                  );
                }
                final group = grouped[index];
                return Padding(
                  padding: EdgeInsets.only(top: index == 0 ? 0 : 12),
                  child: GlassPanel(
                    light: true,
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                _dayLabel(
                                  context,
                                  group.key,
                                  today,
                                  yesterday,
                                  s,
                                ),
                                style: glassText(
                                  12,
                                  family: 'Inter',
                                  color: GlassScope.of(context).light
                                      ? GlassScope.of(context).mutedInk
                                      : skin.muted,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        for (var i = 0; i < group.value.length; i++) ...[
                          if (i > 0)
                            Divider(
                              height: 1,
                              color: GlassScope.of(context).hairline,
                            ),
                          widget.row(group.value[i]),
                        ],
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                Brand.screenX,
                12,
                Brand.screenX,
                Brand.bottomClearance(context),
              ),
              child: loading
                  ? const Center(child: CircularProgressIndicator())
                  : more
                  ? OutlinedButton(
                      onPressed: _next,
                      child: Text(failed ? s.retry : s.loadMore),
                    )
                  : const SizedBox.shrink(),
            ),
          ),
        ],
      ),
    );
  }
}
