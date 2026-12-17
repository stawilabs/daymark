import 'package:collection/collection.dart';

import 'track_types.dart';

/// A single observation, independent of storage.
class Observation {
  const Observation({
    required this.value,
    required this.recordedAt,
    required this.recordedBy,
  });

  final double value;
  final DateTime recordedAt;
  final String recordedBy;
}

/// One period (day, week or month) of a series.
class PeriodValue {
  const PeriodValue(this.start, this.value, this.count);

  final DateTime start;

  /// Aggregated value, or null when nothing was recorded in the period.
  final double? value;
  final int count;
}

abstract final class Stats {
  /// Start of the period containing [t], in local time. Weeks start Monday.
  static DateTime periodStart(DateTime t, Frequency f) {
    final local = t.toLocal();
    return switch (f) {
      Frequency.daily => DateTime(local.year, local.month, local.day),
      Frequency.weekly => DateTime(
        local.year,
        local.month,
        local.day - (local.weekday - DateTime.monday),
      ),
      Frequency.monthly => DateTime(local.year, local.month),
    };
  }

  static DateTime shift(DateTime periodStart, Frequency f, int periods) =>
      switch (f) {
        Frequency.daily => DateTime(
          periodStart.year,
          periodStart.month,
          periodStart.day + periods,
        ),
        Frequency.weekly => DateTime(
          periodStart.year,
          periodStart.month,
          periodStart.day + 7 * periods,
        ),
        Frequency.monthly => DateTime(
          periodStart.year,
          periodStart.month + periods,
        ),
      };

  /// Aggregates observations. Null when there are none.
  static double? aggregate(Iterable<Observation> obs, Aggregation a) {
    final list = obs.toList();
    if (list.isEmpty) return null;
    return switch (a) {
      Aggregation.sum => list.map((o) => o.value).sum,
      Aggregation.average => list.map((o) => o.value).average,
      Aggregation.min => list.map((o) => o.value).min,
      Aggregation.max => list.map((o) => o.value).max,
      Aggregation.last =>
        list.reduce((a, b) => b.recordedAt.isAfter(a.recordedAt) ? b : a).value,
      // Yes/no tracks count the "yes" answers; other types count entries.
      Aggregation.count => list.where((o) => o.value != 0).length.toDouble(),
    };
  }

  /// The last [periods] periods ending with the one containing [now],
  /// oldest first, with empty periods kept so gaps show on a chart.
  static List<PeriodValue> series(
    Iterable<Observation> obs,
    Frequency f,
    Aggregation a, {
    required DateTime now,
    required int periods,
  }) {
    final current = periodStart(now, f);
    final first = shift(current, f, -(periods - 1));
    final byPeriod = groupBy(
      obs.where((o) => !o.recordedAt.toLocal().isBefore(first)),
      (Observation o) => periodStart(o.recordedAt, f),
    );
    return [
      for (var i = 0; i < periods; i++)
        () {
          final start = shift(first, f, i);
          final bucket = byPeriod[start] ?? const <Observation>[];
          return PeriodValue(start, aggregate(bucket, a), bucket.length);
        }(),
    ];
  }

  /// Value for the period containing [now].
  static double? current(
    Iterable<Observation> obs,
    Frequency f,
    Aggregation a, {
    required DateTime now,
  }) {
    final start = periodStart(now, f);
    return aggregate(
      obs.where((o) => periodStart(o.recordedAt, f) == start),
      a,
    );
  }

  /// Each contributor's aggregate for the period containing [now],
  /// largest first: the group view of a collaborative track.
  static List<MapEntry<String, double>> contributions(
    Iterable<Observation> obs,
    Frequency f,
    Aggregation a, {
    required DateTime now,
  }) {
    final start = periodStart(now, f);
    final inPeriod = obs.where((o) => periodStart(o.recordedAt, f) == start);
    final result = <MapEntry<String, double>>[];
    groupBy(inPeriod, (Observation o) => o.recordedBy).forEach((who, list) {
      final v = aggregate(list, a);
      if (v != null) result.add(MapEntry(who, v));
    });
    result.sort((x, y) => y.value.compareTo(x.value));
    return result;
  }

  /// Consecutive periods, ending now or in the previous period, with at
  /// least one entry (and, for yes/no tracks, at least one "yes").
  static int streak(
    Iterable<Observation> obs,
    Frequency f, {
    required DateTime now,
    bool requireTruthy = false,
  }) {
    final periodsWithEntries = obs
        .where((o) => !requireTruthy || o.value != 0)
        .map((o) => periodStart(o.recordedAt, f))
        .toSet();
    var cursor = periodStart(now, f);
    if (!periodsWithEntries.contains(cursor)) cursor = shift(cursor, f, -1);
    var n = 0;
    while (periodsWithEntries.contains(cursor)) {
      n++;
      cursor = shift(cursor, f, -1);
    }
    return n;
  }

  /// The longest run of consecutive periods ever recorded, under the same
  /// rules as [streak].
  static int longestStreak(
    Iterable<Observation> obs,
    Frequency f, {
    bool requireTruthy = false,
  }) {
    final periods =
        obs
            .where((o) => !requireTruthy || o.value != 0)
            .map((o) => periodStart(o.recordedAt, f))
            .toSet()
            .toList()
          ..sort();
    var best = 0;
    var run = 0;
    DateTime? previous;
    for (final p in periods) {
      run = previous != null && shift(previous, f, 1) == p ? run + 1 : 1;
      if (run > best) best = run;
      previous = p;
    }
    return best;
  }
}
