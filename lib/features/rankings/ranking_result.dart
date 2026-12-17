/// One scope (world, country, town) of an activity ranking. Only the name
/// and participant count are present below the server's privacy threshold.
class RankingScope {
  const RankingScope({
    required this.name,
    required this.participants,
    this.myValue,
    this.myRank,
    this.topValue,
    this.median,
    this.belowShare,
  });

  factory RankingScope.fromJson(Map<String, dynamic> j) => RankingScope(
    name: j['name'] as String?,
    participants: (j['participants'] as num?)?.toInt() ?? 0,
    myValue: (j['my_value'] as num?)?.toDouble(),
    myRank: (j['my_rank'] as num?)?.toInt(),
    topValue: (j['top_value'] as num?)?.toDouble(),
    median: (j['median'] as num?)?.toDouble(),
    belowShare: (j['below_share'] as num?)?.toDouble(),
  );

  final String? name;
  final int participants;
  final double? myValue;
  final int? myRank;
  final double? topValue;
  final double? median;
  final double? belowShare;

  /// Too few other people for the server to share any figure.
  bool get hidden => median == null && myValue == null;
}

class RankingResult {
  const RankingResult({
    required this.better,
    required this.world,
    required this.country,
    required this.town,
  });

  factory RankingResult.fromJson(Map<String, dynamic> j) {
    RankingScope? scope(String key) => j[key] is Map<String, dynamic>
        ? RankingScope.fromJson(j[key] as Map<String, dynamic>)
        : null;
    return RankingResult(
      better: j['better'] as String? ?? 'high',
      world: scope('world'),
      country: scope('country'),
      town: scope('town'),
    );
  }

  final String better;
  final RankingScope? world;
  final RankingScope? country;
  final RankingScope? town;

  List<RankingScope> get scopes => [
    if (world != null) world!,
    if (country != null) country!,
    if (town != null) town!,
  ];
}
