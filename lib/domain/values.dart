import 'package:intl/intl.dart';

import 'track_types.dart';

/// Every measurement is stored as one double:
///   number   → the number itself
///   boolean  → 1 (yes) or 0 (no)
///   duration → seconds
abstract final class Values {
  static double fromBool(bool done) => done ? 1 : 0;
  static double fromDuration(Duration d) => d.inSeconds.toDouble();

  static final _number = NumberFormat.decimalPattern()
    ..maximumFractionDigits = 2;
  static final _compact = NumberFormat.compact();

  /// Formats a raw stored value for display.
  static String format(double value, ValueType type, {bool compact = false}) =>
      switch (type) {
        ValueType.number =>
          compact && value.abs() >= 10000
              ? _compact.format(value)
              : _number.format(value),
        ValueType.boolean => value >= 0.5 ? 'Yes' : 'No',
        ValueType.duration => formatDuration(Duration(seconds: value.round())),
      };

  /// Formats an aggregated value, which for yes/no tracks is a count of
  /// "yes" entries or a completion rate rather than a single yes/no.
  static String formatAggregate(
    double value,
    ValueType type,
    Aggregation aggregation,
  ) {
    if (aggregation == Aggregation.count) return _number.format(value);
    if (type == ValueType.boolean) {
      return aggregation == Aggregation.average
          ? '${(value * 100).round()}%'
          : _number.format(value);
    }
    return format(value, type, compact: true);
  }

  static String formatDuration(Duration d) {
    final h = d.inHours;
    final m = d.inMinutes.remainder(60);
    final s = d.inSeconds.remainder(60);
    if (h > 0) return m > 0 ? '${h}h ${m}m' : '${h}h';
    if (m > 0) return s > 0 && m < 10 ? '${m}m ${s}s' : '${m}m';
    return '${s}s';
  }

  /// Unit shown next to an aggregate. Counts and rates have their own.
  static String unitFor(String unit, ValueType type, Aggregation aggregation) {
    if (aggregation == Aggregation.count) return 'entries';
    if (type == ValueType.boolean) {
      return aggregation == Aggregation.average ? 'completed' : 'done';
    }
    if (type == ValueType.duration) return '';
    return unit;
  }
}
