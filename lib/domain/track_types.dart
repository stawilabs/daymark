/// The small vocabulary every track is described with. The platform does
/// not care what a track measures: blood pressure, revenue and push-ups are
/// all a value type, a unit, a frequency and an aggregation.
library;

enum ValueType {
  number('number', 'Number'),
  boolean('boolean', 'Yes / no'),
  duration('duration', 'Duration');

  const ValueType(this.code, this.label);
  final String code;
  final String label;

  static ValueType fromCode(String code) =>
      values.firstWhere((v) => v.code == code, orElse: () => number);
}

enum Frequency {
  daily('daily', 'Daily', 'day'),
  weekly('weekly', 'Weekly', 'week'),
  monthly('monthly', 'Monthly', 'month');

  const Frequency(this.code, this.label, this.periodNoun);
  final String code;
  final String label;
  final String periodNoun;

  static Frequency fromCode(String code) =>
      values.firstWhere((v) => v.code == code, orElse: () => daily);
}

enum TrackVisibility {
  personal('personal', 'Personal', 'Only you can see it.'),
  shared('shared', 'Shared', 'People you invite can follow it.'),
  public('public', 'Public', 'Anyone can discover and follow it.');

  const TrackVisibility(this.code, this.label, this.description);
  final String code;
  final String label;
  final String description;

  static TrackVisibility fromCode(String code) =>
      values.firstWhere((v) => v.code == code, orElse: () => personal);
}

enum Aggregation {
  sum('sum', 'Total'),
  average('average', 'Average'),
  last('last', 'Latest'),
  min('min', 'Lowest'),
  max('max', 'Highest'),
  count('count', 'Count');

  const Aggregation(this.code, this.label);
  final String code;
  final String label;

  static Aggregation fromCode(String code) =>
      values.firstWhere((v) => v.code == code, orElse: () => sum);

  /// Aggregations that make sense for a value type. A yes/no value is
  /// counted (days completed) or averaged (completion rate).
  static List<Aggregation> allowedFor(ValueType type) => switch (type) {
    ValueType.boolean => const [count, average],
    _ => values,
  };

  static Aggregation defaultFor(ValueType type) => switch (type) {
    ValueType.boolean => count,
    _ => sum,
  };
}

enum MemberRole {
  owner('owner'),
  contributor('contributor'),
  follower('follower');

  const MemberRole(this.code);
  final String code;

  static MemberRole fromCode(String code) =>
      values.firstWhere((v) => v.code == code, orElse: () => follower);
}

/// Which direction is an improvement for an activity.
enum Better {
  higher('higher'),
  lower('lower'),
  none('none');

  const Better(this.code);
  final String code;

  static Better fromCode(String code) =>
      values.firstWhere((v) => v.code == code, orElse: () => higher);
}
