import '../../data/database.dart';
import '../../domain/stats.dart';
import '../../domain/track_types.dart';
import '../../domain/values.dart';

/// Derived figures for one track, computed from its local entries.
class TrackSummary {
  TrackSummary(
    this.track,
    List<Entry> entries, {
    DateTime? now,
    Aggregation? viewAs,
  }) : now = now ?? DateTime.now(),
       aggregation = viewAs ?? track.aggregation,
       observations = [
         for (final e in entries)
           Observation(
             value: e.value,
             recordedAt: e.recordedAt,
             recordedBy: e.recordedBy,
           ),
       ],
       latest = entries.isEmpty
           ? null
           : entries.reduce(
               (a, b) => b.recordedAt.isAfter(a.recordedAt) ? b : a,
             );

  final Track track;
  final DateTime now;

  /// What the figures are aggregated by: the "view as" choice, else the
  /// track's own.
  final Aggregation aggregation;
  final List<Observation> observations;
  final Entry? latest;

  double? get current =>
      Stats.current(observations, track.frequency, aggregation, now: now);

  String get currentText => current == null
      ? '—'
      : Values.formatAggregate(current!, track.valueType, aggregation);

  String get unitText =>
      Values.unitFor(track.unit, track.valueType, aggregation);

  /// "Total this week", "Latest today", …
  String get periodCaption {
    final period = switch (track.frequency) {
      Frequency.daily => 'today',
      Frequency.weekly => 'this week',
      Frequency.monthly => 'this month',
    };
    return '${aggregation.label} $period';
  }

  /// "Repetitions · Daily"
  String get subtitle {
    final unit = switch (track.valueType) {
      ValueType.number =>
        track.unit.isEmpty ? 'Number' : _capitalise(track.unit),
      ValueType.boolean => 'Yes / no',
      ValueType.duration => 'Duration',
    };
    return '$unit · ${track.frequency.label}';
  }

  int get chartPeriods => switch (track.frequency) {
    Frequency.daily => 14,
    Frequency.weekly => 12,
    Frequency.monthly => 12,
  };

  List<PeriodValue> series([int? periods]) => Stats.series(
    observations,
    track.frequency,
    aggregation,
    now: now,
    periods: periods ?? chartPeriods,
  );

  int get streak => Stats.streak(
    observations,
    track.frequency,
    now: now,
    requireTruthy: track.valueType == ValueType.boolean,
  );

  int get longestStreak => Stats.longestStreak(
    observations,
    track.frequency,
    requireTruthy: track.valueType == ValueType.boolean,
  );

  /// "5 days in a row", or null below two periods.
  String? get streakText {
    final n = streak;
    return n > 1 ? '$n ${track.frequency.periodNoun}s in a row' : null;
  }

  /// The streak with the best run when that is longer: "2 days in a row ·
  /// best 9", or "Best streak: 9 days" when there is no current run.
  String? get streakWithBestText {
    final best = longestStreak;
    final current = streakText;
    if (current != null) {
      return best > streak ? '$current · best $best' : current;
    }
    return best > 1
        ? 'Best streak: $best ${track.frequency.periodNoun}s'
        : null;
  }

  List<MapEntry<String, double>> get contributions =>
      Stats.contributions(observations, track.frequency, aggregation, now: now);

  static String _capitalise(String s) =>
      s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);
}
