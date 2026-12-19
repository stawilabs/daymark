import '../domain/track_types.dart';

/// Thrown by [RemoteApi]. [permanent] errors will fail the same way on
/// every retry (permission denied, invalid data); everything else, such as
/// no network, a timeout or a server hiccup, is retried with backoff.
class RemoteException implements Exception {
  const RemoteException(
    this.message, {
    this.permanent = false,
    this.offline = false,
    this.signInRequired = false,
    this.code,
  });

  final String message;
  final bool permanent;

  /// The device could not reach the server at all.
  final bool offline;

  /// The server does not accept the session, even after a token refresh.
  final bool signInRequired;

  /// The Postgres error code, when the server gave one.
  final String? code;

  @override
  String toString() => 'RemoteException($message)';
}

/// Everything one pull returns, as server rows keyed by column name.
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
    this.blocked = const [],
  });

  final DateTime serverTime;
  final List<Map<String, dynamic>> tracks;
  final List<Map<String, dynamic>> members;
  final List<Map<String, dynamic>> entries;
  final List<Map<String, dynamic>> profiles;
  final List<String> revoked;
  final List<Map<String, dynamic>> activities;
  final List<Map<String, dynamic>> entryPlaces;

  /// Everyone the user has blocked, as profile rows; always complete.
  final List<Map<String, dynamic>> blocked;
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

/// What a share link offers, shown before the user accepts it.
class InvitationPreview {
  const InvitationPreview({
    required this.trackId,
    required this.trackName,
    required this.ownerId,
    required this.role,
    this.ownerName,
    this.ownerAvatarUrl,
    this.joined = false,
  });

  final String trackId;
  final String trackName;
  final String ownerId;
  final MemberRole role;
  final String? ownerName;
  final String? ownerAvatarUrl;

  /// The user already has everything the link offers.
  final bool joined;
}

class PersonResult {
  const PersonResult(this.id, this.username, this.displayName);

  final String id;
  final String? username;
  final String? displayName;
}

/// What can be deleted without deleting the account. The names are the API's.
enum DeletableData { entries, places }

/// The server, as seen by the sync engine. Implemented over the
/// Daymark service in production and in memory in tests.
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
  Future<void> leave(String trackId);
  Future<void> setNotifications(String trackId, bool enabled);
  Future<void> createInvitation(Map<String, Object?> invitation);
  Future<void> addMember(Map<String, Object?> member);

  Future<void> setBlocked(String userId, bool blocked);

  /// Files a report for the operators.
  Future<void> report(Map<String, Object?> report);

  /// Erases the user's own entries, or only where they were recorded, and
  /// returns how many. [to] is not included.
  Future<int> deleteData(
    DeletableData what, {
    String? trackId,
    DateTime? from,
    DateTime? to,
  });

  /// Erases everything the user has in Daymark.
  Future<void> deleteAccount();

  Future<PullResult> pull(DateTime? since);

  /// What a share link invites the user to.
  Future<InvitationPreview> previewInvitation(String code);

  /// Joins a track through a share-link code; returns the track id.
  Future<String> redeemInvitation(String code);
  Future<List<DiscoveredTrack>> discover(String? query);
  Future<List<PersonResult>> searchPeople(String query);
}
