import '../data/database.dart';
import 'track_types.dart';

extension ActivityX on Activity {
  /// Aggregations this activity may be ranked by.
  List<Aggregation> get allowed => [
    for (final c in aggregations.split(','))
      if (c.isNotEmpty) Aggregation.fromCode(c),
  ];
}
