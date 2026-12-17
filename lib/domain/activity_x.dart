import '../data/database.dart';
import 'track_types.dart';

extension ActivityX on Activity {
  /// Aggregations this activity may be ranked by.
  List<Aggregation> get allowed => [
    for (final c in aggregations.split(','))
      if (c.isNotEmpty) Aggregation.fromCode(c),
  ];
}

final _nameKeyNoise = RegExp(r'[\s\p{P}\p{S}]+', unicode: true);

/// Mirrors the SQL `activity_name_key`: lower(trim(s)) with whitespace,
/// punctuation and symbols removed, so "Push ups" and "Push-ups" collide.
String activityNameKey(String s) {
  final base = s.trim().toLowerCase();
  final key = base.replaceAll(_nameKeyNoise, '');
  return key.isEmpty ? base : key;
}

/// The aggregations a track may use: the activity's own when linked.
List<Aggregation> allowedAggregations(ValueType t, Activity? a) =>
    a?.allowed ?? Aggregation.allowedFor(t);
