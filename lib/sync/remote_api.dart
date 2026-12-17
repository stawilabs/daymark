import '../domain/track_types.dart';

/// Thrown by [RemoteApi]. [permanent] errors will fail the same way on
/// every retry (permission denied, invalid data); everything else, such as
/// no network, a timeout or a server hiccup, is retried with backoff.
class RemoteException implements Exception {
  const RemoteException(
    this.message, {
    this.permanent = false,
    this.offline = false,
    this.code,
  });

  final String message;
  final bool permanent;

  /// The device could not reach the server at all.
  final bool offline;

  /// The Postgres error code, when the server gave one.
  final String? code;

  @override
  String toString() => 'RemoteException($message)';
}

/// Everything one pull returns, as raw server rows.
class PullResult {
  const PullResult({
    required this.serverTime,
    required this.tracks,
    required this.members,
    required this.entries,
    required this.profiles,
    required this.revoked,
    this.activities = const [],
    this.entryPlaces = const [],
  });

  factory PullResult.fromJson(Map<String, dynamic> j) {
    List<Map<String, dynamic>> rows(String key) =>
        ((j[key] as List?) ?? const []).cast<Map<String, dynamic>>();
    return PullResult(
      serverTime: DateTime.parse(j['server_time'] as String),
      tracks: rows('tracks'),
      members: rows('members'),
      entries: rows('entries'),
      profiles: rows('profiles'),
      activities: rows('activities'),
      entryPlaces: rows('entry_places'),
      revoked: ((j['revoked'] as List?) ?? const []).cast<String>(),
    );
  }

  final DateTime serverTime;
  final List<Map<String, dynamic>> tracks;
  final List<Map<String, dynamic>> members;
  final List<Map<String, dynamic>> entries;
  final List<Map<String, dynamic>> profiles;
  final List<String> revoked;
  final List<Map<String, dynamic>> activities;
  final List<Map<String, dynamic>> entryPlaces;
}

/// A public track found through discovery.
class DiscoveredTrack {
  const DiscoveredTrack({
    required this.id,
    required this.ownerId,
    required this.ownerName,
    required this.name,
    required this.description,
    required this.valueType,
    required this.unit,
    required this.frequency,
    required this.aggregation,
    required this.followerCount,
    this.lastEntryAt,
  });

  factory DiscoveredTrack.fromJson(Map<String, dynamic> j) => DiscoveredTrack(
    id: j['id'] as String,
    ownerId: j['owner_id'] as String,
    ownerName:
        (j['owner_name'] as String?) ??
        (j['owner_username'] as String?) ??
        'Someone',
    name: j['name'] as String,
    description: (j['description'] as String?) ?? '',
    valueType: ValueType.fromCode(j['value_type'] as String),
    unit: (j['unit'] as String?) ?? '',
    frequency: Frequency.fromCode(j['frequency'] as String),
    aggregation: Aggregation.fromCode(j['aggregation'] as String),
    followerCount: (j['follower_count'] as num?)?.toInt() ?? 0,
    lastEntryAt: j['last_entry_at'] == null
        ? null
        : DateTime.parse(j['last_entry_at'] as String),
  );

  final String id;
  final String ownerId;
  final String ownerName;
  final String name;
  final String description;
  final ValueType valueType;
  final String unit;
  final Frequency frequency;
  final Aggregation aggregation;
  final int followerCount;
  final DateTime? lastEntryAt;
}

class PersonResult {
  const PersonResult(this.id, this.username, this.displayName);

  final String id;
  final String? username;
  final String? displayName;
}

/// The server, as seen by the sync engine. Implemented over Supabase in
/// production and in memory in tests.
abstract class RemoteApi {
  Future<void> upsertProfile(Map<String, Object?> profile);

  /// Applies the snapshot if newer and returns the server's current row.
  Future<Map<String, dynamic>> pushTrack(Map<String, Object?> track);

  /// Applies the snapshot if newer and returns the server's current row.
  Future<Map<String, dynamic>> pushEntry(Map<String, Object?> entry);

  /// Creates a community activity (or returns the existing one by name).
  Future<Map<String, dynamic>> createActivity(Map<String, Object?> a);

  /// Stores where an entry was recorded. Transient while the entry has not
  /// reached the server yet.
  Future<void> pushEntryPlace(Map<String, Object?> p);

  Future<Map<String, dynamic>> activityRanking({
    required String activityId,
    required String period,
    required DateTime anchor,
    required Aggregation aggregation,
  });

  Future<void> follow(String trackId);
  Future<void> leave(String trackId, String userId);
  Future<void> setNotifications(String trackId, String userId, bool enabled);
  Future<void> createInvitation(Map<String, Object?> invitation);
  Future<void> addMember(Map<String, Object?> member);

  Future<PullResult> pull(DateTime? since);

  /// Joins a track through a share-link code; returns the track id.
  Future<String> redeemInvitation(String code);
  Future<List<DiscoveredTrack>> discover(String? query);
  Future<List<PersonResult>> searchPeople(String query);

  /// Fires when something the user can see changed on the server.
  Stream<void> changes();
}
