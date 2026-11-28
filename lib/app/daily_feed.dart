import 'package:flutter/material.dart';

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
  });
  final Ledger db;
  final int revision;
  final List<Map<String, dynamic>> initial;
  final Widget header;
  final Widget Function(Map<String, dynamic>) row;
  final VoidCallback onViewAll;

  @override
  State<DailyHomeFeed> createState() => _DailyHomeFeedState();
}

class _DailyHomeFeedState extends State<DailyHomeFeed> {
  late List<Map<String, dynamic>> rows;
  bool more = false, loading = false, failed = false;
  int generation = 0;

  @override
  void initState() {
    super.initState();
    _reset();
  }

  void _reset() {
    generation++;
    rows = widget.initial.take(30).toList();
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

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = DateTime(now.year, now.month, now.day - 1);
    final groups = <DateTime, List<Map<String, dynamic>>>{today: []};
    for (final row in rows) {
      groups.putIfAbsent(_day(row['stamp'] as int), () => []).add(row);
    }
    final items = <Object>[];
    for (final group in groups.entries) {
      items.add(group.key);
      if (group.key == today && group.value.isEmpty) {
        items.add(s.noTransactionsToday);
      }
      items.addAll(group.value);
    }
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
                      s.transactions,
                      style: Theme.of(context).textTheme.titleLarge,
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
                        textStyle: Theme.of(context).textTheme.labelLarge,
                      ),
                      child: Text(
                        s.viewAll,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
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
              itemCount: items.length,
              itemBuilder: (context, index) {
                final item = items[index];
                if (item is DateTime) {
                  return Padding(
                    padding: const EdgeInsets.only(top: 12, bottom: 4),
                    child: Text(
                      item == today
                          ? s.today
                          : item == yesterday
                          ? s.yesterday
                          : MaterialLocalizations.of(context)
                                .formatMediumDate(item),
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                  );
                }
                if (item is String) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    child: Text(item),
                  );
                }
                return widget.row(item as Map<String, dynamic>);
              },
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                Brand.screenX,
                12,
                Brand.screenX,
                Brand.bottomClearance(context) + 24,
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
