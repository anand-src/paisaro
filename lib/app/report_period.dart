import 'package:flutter/material.dart' show DateTimeRange;

/// Immutable calendar period for Reports: a local day, a Monday-start week,
/// or a calendar month. Boundaries are always local calendar dates; the end
/// is exclusive (the first instant of the next period), so a timestamp equal
/// to [endExclusive] belongs to the next period, never this one.
class ReportPeriod {
  const ReportPeriod(this.group, this.start);

  /// 'day', 'week' or 'month'.
  final String group;

  /// Local midnight of the period's first day (Monday for weeks, the 1st
  /// for months).
  final DateTime start;

  static DateTime _day(DateTime value) {
    final local = value.toLocal();
    return DateTime(local.year, local.month, local.day);
  }

  /// The period of [group] containing [now] in local time.
  static ReportPeriod containing(String group, DateTime now) {
    final day = _day(now);
    return switch (group) {
      'day' => ReportPeriod(group, day),
      'week' => ReportPeriod(
        group,
        DateTime(day.year, day.month, day.day - (day.weekday - 1)),
      ),
      _ => ReportPeriod('month', DateTime(day.year, day.month)),
    };
  }

  /// This period moved by [delta] whole calendar units (days, weeks or
  /// months), constructed from calendar fields so month lengths, leap years
  /// and timezone changes cannot skew the boundary.
  ReportPeriod offset(int delta) => switch (group) {
    'day' => ReportPeriod(
      group,
      DateTime(start.year, start.month, start.day + delta),
    ),
    'week' => ReportPeriod(
      group,
      DateTime(start.year, start.month, start.day + 7 * delta),
    ),
    _ => ReportPeriod(group, DateTime(start.year, start.month + delta)),
  };

  /// First instant of the next period: queries use `stamp >= startMs AND
  /// stamp < endExclusiveMs` in the database's millisecond units.
  DateTime get endExclusive => switch (group) {
    'day' => DateTime(start.year, start.month, start.day + 1),
    'week' => DateTime(start.year, start.month, start.day + 7),
    _ => DateTime(start.year, start.month + 1),
  };

  /// Inclusive range for labels and existing range-based pages: the last
  /// calendar day of this period is the end date.
  DateTimeRange get range => DateTimeRange(
    start: start,
    end: DateTime(endExclusive.year, endExclusive.month, endExclusive.day - 1),
  );

  /// Database bucket key for this period (`YYYY-MM-DD` of the day/Monday,
  /// or `YYYY-MM` for a month), matching `Ledger.report`.
  String get bucketKey => group == 'month'
      ? '${start.year}-${start.month.toString().padLeft(2, '0')}'
      : '${start.year}-${start.month.toString().padLeft(2, '0')}-'
            '${start.day.toString().padLeft(2, '0')}';

  bool sameStart(ReportPeriod other) =>
      group == other.group && start == other.start;

  @override
  bool operator ==(Object other) =>
      other is ReportPeriod && other.group == group && other.start == start;

  @override
  int get hashCode => Object.hash(group, start);
}
