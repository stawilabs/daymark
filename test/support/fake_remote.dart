import 'package:daymark/domain/track_types.dart';
import 'package:daymark/sync/remote_api.dart';

/// In-memory server with the same version/revision rules as the SQL RPCs.
class FakeRemote implements RemoteApi {
  FakeRemote({required this.me});

  String me;
  bool offline = false;

  /// The server refuses the session.
  bool refuseSession = false;

  /// Thrown by createActivity when set.
  RemoteException? createError;

  /// Entity ids whose push is rejected for good (e.g. permission denied).
  final Set<String> rejectIds = {};

  /// Entity ids whose push fails transiently.
  final Set<String> flakyIds = {};

  final profiles = <String, Map<String, Object?>>{};
  final tracks = <String, Map<String, dynamic>>{};
  final entries = <String, Map<String, dynamic>>{};
  final members = <String, Map<String, dynamic>>{};
  final invitations = <String, Map<String, Object?>>{};
  final revoked = <String>[];
  final activities = <String, Map<String, dynamic>>{};

  /// Own entry places by entry id, in `entry_places` row shape.
  final places = <String, Map<String, dynamic>>{};
  int pushCalls = 0;

  /// Runs while an entry push is "on the wire", before it returns.
  Future<void> Function()? duringPush;
  int _tick = 0;

  DateTime _now() => DateTime.utc(2026, 12, 10).add(Duration(seconds: ++_tick));

  void _check(String id) {
    if (offline) throw const RemoteException('offline', offline: true);
    if (refuseSession) {
      throw const RemoteException('invalid token', signInRequired: true);
    }
    if (rejectIds.contains(id)) {
      throw const RemoteException('permission denied', permanent: true);
    }
    if (flakyIds.contains(id)) throw const RemoteException('503');
  }

  @override
  Future<void> upsertProfile(Map<String, Object?> profile) async {
    _check(profile['id'] as String);
    // Like a PostgREST upsert, columns that are not sent keep their value.
    final id = profile['id'] as String;
    profiles[id] = {...?profiles[id], ...profile, '_t': _now()};
  }

  @override
  Future<Map<String, dynamic>> pushTrack(Map<String, Object?> track) async {
    pushCalls++;
    final id = track['id'] as String;
    _check(id);
    final existing = tracks[id];
    if (existing == null ||
        (existing['version'] as int) < (track['version'] as int)) {
      tracks[id] = {
        ...track,
        'owner_id': existing?['owner_id'] ?? me,
        '_t': _now(),
      };
      members.putIfAbsent('$id|$me', () => _member(id, me, 'owner'));
    }
    return _public(tracks[id]!);
  }

  @override
  Future<Map<String, dynamic>> pushEntry(Map<String, Object?> entry) async {
    pushCalls++;
    final id = entry['id'] as String;
    _check(id);
    await duringPush?.call();
    final existing = entries[id];
    if (existing == null ||
        (existing['revision'] as int) < (entry['revision'] as int)) {
      entries[id] = {
        ...entry,
        'recorded_by': existing?['recorded_by'] ?? me,
        '_t': _now(),
      };
    }
    return _public(entries[id]!);
  }

  Map<String, dynamic> _member(String trackId, String userId, String role) => {
    'track_id': trackId,
    'user_id': userId,
    'role': role,
    'notification_enabled': true,
    'created_at': _now().toIso8601String(),
    'deleted_at': null,
    '_t': _now(),
  };

  @override
  Future<Map<String, dynamic>> createActivity(Map<String, Object?> a) async {
    if (offline) throw const RemoteException('offline', offline: true);
    if (createError != null) throw createError!;
    final key = (a['name'] as String).trim().toLowerCase();
    for (final existing in activities.values) {
      if (existing['name_key'] == key) return _public(existing);
    }
    final id = 'act-${activities.length + 1}';
    final row = {
      'id': id,
      'name': a['name'],
      'name_key': key,
      'value_type': a['value_type'],
      'unit': a['unit'] ?? '',
      'aggregations': a['aggregations'],
      'better': a['better'] ?? 'higher',
      'status': 'community',
      'merged_into': null,
      'created_at': _now().toIso8601String(),
      '_t': _now(),
    };
    activities[id] = row;
    return _public(row);
  }

  @override
  Future<void> pushEntryPlace(Map<String, Object?> p) async {
    final id = p['entry_id'] as String;
    _check(id);
    if (!entries.containsKey(id)) {
      throw const RemoteException('entry not found', code: 'P0002');
    }
    places[id] = {...p, 'profile_id': me, '_t': _now()};
  }

  /// Rankings are computed in SQL; tests set the answer they need.
  Map<String, dynamic> rankingResult = const {};

  /// Every ranking request, as `period:aggregation`.
  final rankingCalls = <String>[];

  @override
  Future<Map<String, dynamic>> activityRanking({
    required String activityId,
    required String period,
    required DateTime anchor,
    required Aggregation aggregation,
  }) async {
    rankingCalls.add('$period:${aggregation.code}');
    if (offline) throw const RemoteException('offline', offline: true);
    return rankingResult;
  }

  @override
  Future<void> follow(String trackId) async {
    _check(trackId);
    members['$trackId|$me'] = _member(trackId, me, 'follower');
  }

  @override
  Future<void> leave(String trackId) async {
    _check(trackId);
    final m = members['$trackId|$me'];
    if (m != null) {
      members['$trackId|$me'] = {
        ...m,
        'deleted_at': _now().toIso8601String(),
        '_t': _now(),
      };
    }
  }

  @override
  Future<void> setNotifications(String trackId, bool enabled) async {
    _check(trackId);
    final m = members['$trackId|$me'];
    if (m != null) {
      members['$trackId|$me'] = {
        ...m,
        'notification_enabled': enabled,
        '_t': _now(),
      };
    }
  }

  @override
  Future<void> createInvitation(Map<String, Object?> invitation) async {
    _check(invitation['id'] as String);
    invitations[invitation['invite_code'] as String] = invitation;
  }

  @override
  Future<void> addMember(Map<String, Object?> member) async {
    _check(member['track_id'] as String);
    final key = '${member['track_id']}|${member['user_id']}';
    members[key] = _member(
      member['track_id'] as String,
      member['user_id'] as String,
      member['role'] as String,
    );
  }

  /// Profile ids this user blocked, and the reports they sent.
  final blocked = <String>{};
  final reports = <Map<String, Object?>>[];

  @override
  Future<int> deleteData(
    DeletableData what, {
    String? trackId,
    DateTime? from,
    DateTime? to,
  }) async {
    _check(me);
    var count = 0;
    for (final e in entries.values) {
      final at = DateTime.parse(e['recorded_at'] as String);
      if (e['recorded_by'] != me ||
          e['deleted_at'] != null ||
          (trackId != null && e['track_id'] != trackId) ||
          (from != null && at.isBefore(from)) ||
          (to != null && !at.isBefore(to))) {
        continue;
      }
      final place = places[e['id']];
      if (what == DeletableData.places && place == null) continue;
      count++;
      place?.addAll({'town': null, 'country_code': null, '_t': _now()});
      if (what == DeletableData.places) continue;
      e.addAll({
        'value': 0.0,
        'note': null,
        'revision': (e['revision'] as int) + 1000000,
        'deleted_at': _now().toIso8601String(),
        '_t': _now(),
      });
    }
    return count;
  }

  /// Whether the account was deleted.
  bool deleted = false;

  @override
  Future<void> deleteAccount() async {
    _check(me);
    deleted = true;
    profiles.remove(me);
    tracks.removeWhere((_, t) => t['owner_id'] == me);
    entries.removeWhere((_, e) => e['recorded_by'] == me);
  }

  @override
  Future<void> setBlocked(String userId, bool blocked) async {
    _check(userId);
    blocked ? this.blocked.add(userId) : this.blocked.remove(userId);
    if (!blocked) return;
    for (final MapEntry(:key, value: m) in members.entries.toList()) {
      final owner = tracks[m['track_id']]?['owner_id'];
      if ((owner == me && m['user_id'] == userId) ||
          (owner == userId && m['user_id'] == me)) {
        members[key] = {
          ...m,
          'deleted_at': _now().toIso8601String(),
          '_t': _now(),
        };
      }
    }
  }

  @override
  Future<void> report(Map<String, Object?> report) async {
    _check(report['id'] as String);
    reports.add(report);
  }

  @override
  Future<PullResult> pull(DateTime? since) async {
    if (offline) throw const RemoteException('offline', offline: true);
    final now = _now();
    bool changed(Map<String, dynamic> row) =>
        since == null || (row['_t'] as DateTime).isAfter(since);
    final mine = members.values
        .where((m) => m['user_id'] == me && m['deleted_at'] == null)
        .map((m) => m['track_id'] as String)
        .toSet();
    final fresh = members.values
        .where(
          (m) => m['user_id'] == me && m['deleted_at'] == null && changed(m),
        )
        .map((m) => m['track_id'] as String)
        .toSet();
    bool include(Map<String, dynamic> row, String trackId) =>
        mine.contains(trackId) && (changed(row) || fresh.contains(trackId));

    final result = PullResult(
      serverTime: now,
      tracks: [
        for (final t in tracks.values)
          if (include(t, t['id'] as String)) _public(t),
      ],
      members: [
        for (final m in members.values)
          if (include(m, m['track_id'] as String)) _public(m),
      ],
      entries: [
        for (final e in entries.values)
          if (include(e, e['track_id'] as String)) _public(e),
      ],
      profiles: [
        for (final p in profiles.values) {...p}..remove('_t'),
      ].cast<Map<String, dynamic>>(),
      activities: [
        for (final a in activities.values)
          if (changed(a)) _public(a),
      ],
      entryPlaces: [
        for (final p in places.values)
          if (p['profile_id'] == me && changed(p)) _public(p),
      ],
      revoked: List.of(revoked),
      blocked: [
        for (final id in blocked)
          {'id': id, 'display_name': profiles[id]?['display_name']},
      ],
    );
    revoked.clear();
    return result;
  }

  Map<String, dynamic> _public(Map<String, dynamic> row) =>
      Map.of(row)..remove('_t');

  @override
  Future<InvitationPreview> previewInvitation(String code) async {
    _check(code);
    final inv = invitations[code];
    if (inv == null) {
      throw const RemoteException('invalid code', permanent: true);
    }
    final track = tracks[inv['track_id']]!;
    final owner = track['owner_id'] as String;
    return InvitationPreview(
      trackId: track['id'] as String,
      trackName: track['name'] as String,
      ownerId: owner,
      ownerName: profiles[owner]?['display_name'] as String?,
      role: MemberRole.fromCode(inv['role'] as String),
      joined: members.containsKey('${track['id']}|$me'),
    );
  }

  @override
  Future<String> redeemInvitation(String code) async {
    final inv = invitations[code];
    if (inv == null)
      throw const RemoteException('invalid code', permanent: true);
    final trackId = inv['track_id'] as String;
    members['$trackId|$me'] = _member(trackId, me, inv['role'] as String);
    return trackId;
  }

  List<DiscoveredTrack> discoverResults = const [];

  @override
  Future<List<DiscoveredTrack>> discover(String? query) async =>
      discoverResults;

  @override
  Future<List<PersonResult>> searchPeople(String query) async => const [];

  /// Simulates another user recording an entry on the server.
  /// [recordedAt] defaults to the real current time: the UI summarises the
  /// current period against the wall clock, not the fake server clock.
  void serverEntry(
    String id,
    String trackId,
    String by,
    double value, {
    DateTime? recordedAt,
  }) {
    entries[id] = {
      'id': id,
      'track_id': trackId,
      'recorded_by': by,
      'value': value,
      'note': null,
      'recorded_at': (recordedAt ?? DateTime.now()).toUtc().toIso8601String(),
      'revision': 1,
      'created_at': _now().toIso8601String(),
      'updated_at': _now().toIso8601String(),
      'deleted_at': null,
      '_t': _now(),
    };
  }

  /// Simulates a track owned by someone else.
  void serverTrack(String id, String owner, {String visibility = 'public'}) {
    tracks[id] = {
      'id': id,
      'owner_id': owner,
      'name': 'Running',
      'description': '',
      'value_type': 'number',
      'unit': 'km',
      'frequency': 'daily',
      'visibility': visibility,
      'aggregation': 'sum',
      'version': 1,
      'created_at': _now().toIso8601String(),
      'updated_at': _now().toIso8601String(),
      'deleted_at': null,
      '_t': _now(),
    };
    members['$id|$owner'] = _member(id, owner, 'owner');
  }
}
