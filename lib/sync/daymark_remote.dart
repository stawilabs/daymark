import 'dart:async';

import 'package:antinvestor_auth_runtime/antinvestor_auth_runtime.dart';
import 'package:connectrpc/connect.dart' as connect;
import 'package:protobuf/well_known_types/google/protobuf/timestamp.pb.dart';

import '../core/env.dart';
import '../core/runtime_transport.dart';
import '../domain/track_types.dart';
import '../gen/daymark/v1/daymark.connect.client.dart';
import '../gen/daymark/v1/daymark.pb.dart' as pb;
import 'remote_api.dart';

/// [RemoteApi] over the Daymark service (proto/daymark/v1).
class DaymarkRemote implements RemoteApi {
  DaymarkRemote(AuthRuntime runtime)
    : this.withTransport(
        RuntimeTransport(
          runtime: runtime,
          baseUrl: Uri.parse(Env.daymarkApiUrl),
        ),
      );

  DaymarkRemote.withTransport(connect.Transport transport)
    : _client = DaymarkServiceClient(transport);

  final DaymarkServiceClient _client;

  static const _timeout = Duration(seconds: 30);

  Future<T> _guard<T>(Future<T> Function() call) async {
    try {
      return await call().timeout(_timeout);
    } on connect.ConnectException catch (e) {
      final cause = e.cause;
      throw cause is AuthError ? _fromAuth(cause) : _fromServer(e);
    } on AuthError catch (e) {
      throw _fromAuth(e);
    } on TimeoutException {
      throw const RemoteException(
        'The server took too long to answer',
        offline: true,
      );
    }
  }

  static RemoteException _fromAuth(AuthError e) => RemoteException(
    e.message,
    offline: const {
      AuthErrorCode.offline,
      AuthErrorCode.networkError,
      AuthErrorCode.networkTimeout,
    }.contains(e.code),
  );

  static RemoteException _fromServer(connect.ConnectException e) {
    final reason = _reason(e);
    return RemoteException(
      e.message,
      permanent: _permanent(reason),
      signInRequired: e.code == connect.Code.unauthenticated,
      code: reason,
    );
  }

  /// The SQLSTATE of a refusal. Absent when the answer came from a proxy or
  /// from a fault in the service; those are always retried.
  static String? _reason(connect.ConnectException e) {
    for (final d in e.details) {
      if (d.type == 'daymark.v1.ErrorInfo') {
        return pb.ErrorInfo.fromBuffer(d.value).reason;
      }
    }
    return null;
  }

  /// Refusals that will be the same on every retry: not allowed (42501),
  /// invalid data (class 22) or a broken constraint (class 23). 23503
  /// (missing parent) and P0002 (entry not on the server yet) are retried:
  /// what they wait for may still be on its way.
  static bool _permanent(String? reason) =>
      reason != null &&
      reason != '23503' &&
      (reason == '42501' || reason.startsWith('22') || reason.startsWith('23'));

  // Payloads are keyed by column name, which is also the proto field name.

  @override
  Future<void> upsertProfile(Map<String, Object?> profile) => _guard(
    () => _client.upsertProfile(
      pb.UpsertProfileRequest(
        profile: pb.Profile()..mergeFromProto3Json(profile),
      ),
    ),
  );

  @override
  Future<Map<String, dynamic>> pushTrack(Map<String, Object?> track) =>
      _guard(() async {
        final res = await _client.pushTrack(
          pb.PushTrackRequest(track: pb.Track()..mergeFromProto3Json(track)),
        );
        return _track(res.track);
      });

  @override
  Future<Map<String, dynamic>> pushEntry(Map<String, Object?> entry) =>
      _guard(() async {
        final res = await _client.pushEntry(
          pb.PushEntryRequest(entry: pb.Entry()..mergeFromProto3Json(entry)),
        );
        return _entry(res.entry);
      });

  @override
  Future<Map<String, dynamic>> createActivity(Map<String, Object?> a) =>
      _guard(() async {
        final res = await _client.createActivity(
          pb.CreateActivityRequest()
            ..mergeFromProto3Json(a, ignoreUnknownFields: true),
        );
        return _activity(res.activity);
      });

  @override
  Future<void> pushEntryPlace(Map<String, Object?> p) => _guard(
    () => _client.pushEntryPlace(
      pb.PushEntryPlaceRequest(place: pb.EntryPlace()..mergeFromProto3Json(p)),
    ),
  );

  @override
  Future<Map<String, dynamic>> activityRanking({
    required String activityId,
    required String period,
    required DateTime anchor,
    required Aggregation aggregation,
  }) => _guard(() async {
    final res = await _client.getActivityRanking(
      pb.GetActivityRankingRequest(
        activityId: activityId,
        period: period,
        anchor: anchor.toIso8601String().substring(0, 10),
        aggregation: aggregation.code,
      ),
    );
    return {
      'better': res.better,
      'world': res.hasWorld() ? _scope(res.world) : null,
      'country': res.hasCountry() ? _scope(res.country) : null,
      'town': res.hasTown() ? _scope(res.town) : null,
    };
  });

  @override
  Future<void> follow(String trackId) => _guard(
    () => _client.followTrack(pb.FollowTrackRequest(trackId: trackId)),
  );

  @override
  Future<void> leave(String trackId) =>
      _guard(() => _client.leaveTrack(pb.LeaveTrackRequest(trackId: trackId)));

  @override
  Future<void> setNotifications(String trackId, bool enabled) => _guard(
    () => _client.setNotifications(
      pb.SetNotificationsRequest(trackId: trackId, enabled: enabled),
    ),
  );

  /// Queued payloads also carry `invited_by`, which the server takes from
  /// the token.
  @override
  Future<void> createInvitation(Map<String, Object?> invitation) => _guard(
    () => _client.createInvitation(
      pb.CreateInvitationRequest()
        ..mergeFromProto3Json(invitation, ignoreUnknownFields: true),
    ),
  );

  @override
  Future<void> addMember(Map<String, Object?> member) => _guard(
    () => _client.addMember(pb.AddMemberRequest()..mergeFromProto3Json(member)),
  );

  @override
  Future<void> setBlocked(String userId, bool blocked) => _guard(
    () => _client.setBlocked(
      pb.SetBlockedRequest(userId: userId, blocked: blocked),
    ),
  );

  @override
  Future<void> report(Map<String, Object?> report) => _guard(
    () => _client.report(pb.ReportRequest()..mergeFromProto3Json(report)),
  );

  @override
  Future<int> deleteData(
    DeletableData what, {
    String? trackId,
    DateTime? from,
    DateTime? to,
  }) => _guard(() async {
    final res = await _client.deleteData(
      pb.DeleteDataRequest(
        what: what.name,
        trackId: trackId,
        recordedFrom: from == null
            ? null
            : Timestamp.fromDateTime(from.toUtc()),
        recordedTo: to == null ? null : Timestamp.fromDateTime(to.toUtc()),
      ),
    );
    return res.entries;
  });

  @override
  Future<void> deleteAccount() =>
      _guard(() => _client.deleteAccount(pb.DeleteAccountRequest()));

  @override
  Future<PullResult> pull(DateTime? since) => _guard(() async {
    final res = await _client.pullChanges(
      pb.PullChangesRequest(
        since: since == null ? null : Timestamp.fromDateTime(since.toUtc()),
      ),
    );
    return PullResult(
      serverTime: res.serverTime.toDateTime(),
      tracks: res.tracks.map(_track).toList(),
      members: res.members.map(_member).toList(),
      entries: res.entries.map(_entry).toList(),
      profiles: res.profiles.map(_profile).toList(),
      activities: res.activities.map(_activity).toList(),
      entryPlaces: res.entryPlaces.map(_entryPlace).toList(),
      revoked: res.revoked.toList(),
      blocked: res.blocked.map(_profile).toList(),
    );
  });

  @override
  Future<InvitationPreview> previewInvitation(String code) => _invitation(
    () async {
      final res = await _client.previewInvitation(
        pb.PreviewInvitationRequest(inviteCode: code),
      );
      return InvitationPreview(
        trackId: res.trackId,
        trackName: res.trackName,
        ownerId: res.ownerId,
        ownerName: res.ownerName.isEmpty ? null : res.ownerName,
        ownerAvatarUrl: res.ownerAvatarUrl.isEmpty ? null : res.ownerAvatarUrl,
        role: MemberRole.fromCode(res.role),
        joined: res.joined,
      );
    },
  );

  @override
  Future<String> redeemInvitation(String code) => _invitation(() async {
    final res = await _client.redeemInvitation(
      pb.RedeemInvitationRequest(inviteCode: code),
    );
    return res.trackId;
  });

  /// P0002 is transient for the outbox, but a bad code never becomes valid.
  Future<T> _invitation<T>(Future<T> Function() call) async {
    try {
      return await _guard(call);
    } on RemoteException catch (e) {
      if (e.code == 'P0002') {
        throw RemoteException(e.message, permanent: true);
      }
      rethrow;
    }
  }

  @override
  Future<List<DiscoveredTrack>> discover(String? query) => _guard(() async {
    final res = await _client.discoverTracks(
      pb.DiscoverTracksRequest(query: query, limit: 40),
    );
    return [
      for (final t in res.tracks)
        DiscoveredTrack(
          id: t.id,
          ownerId: t.ownerId,
          ownerName: t.hasOwnerName()
              ? t.ownerName
              : t.hasOwnerUsername()
              ? t.ownerUsername
              : 'Someone',
          name: t.name,
          description: t.description,
          valueType: ValueType.fromCode(t.valueType),
          unit: t.unit,
          frequency: Frequency.fromCode(t.frequency),
          aggregation: Aggregation.fromCode(t.aggregation),
          followerCount: t.followerCount,
          lastEntryAt: t.hasLastEntryAt() ? t.lastEntryAt.toDateTime() : null,
        ),
    ];
  });

  @override
  Future<List<PersonResult>> searchPeople(String query) => _guard(() async {
    if (query.trim().isEmpty) return const <PersonResult>[];
    final res = await _client.searchPeople(
      pb.SearchPeopleRequest(query: query),
    );
    return [
      for (final p in res.people)
        PersonResult(
          p.id,
          p.hasUsername() ? p.username : null,
          p.hasDisplayName() ? p.displayName : null,
        ),
    ];
  });

  // Rows as the sync engine reads them. Dart's own proto JSON is not used
  // for this: it leaves out default values, and 0 is a valid measurement.

  static String _ts(Timestamp t) => t.toDateTime().toIso8601String();

  static Map<String, dynamic> _track(pb.Track t) => {
    'id': t.id,
    'owner_id': t.ownerId,
    'name': t.name,
    'description': t.description,
    'value_type': t.valueType,
    'unit': t.unit,
    'frequency': t.frequency,
    'visibility': t.visibility,
    'aggregation': t.aggregation,
    'activity_id': t.hasActivityId() ? t.activityId : null,
    'in_rankings': t.hasInRankings() ? t.inRankings : null,
    'version': t.version,
    'created_at': _ts(t.createdAt),
    'updated_at': _ts(t.updatedAt),
    'deleted_at': t.hasDeletedAt() ? _ts(t.deletedAt) : null,
  };

  static Map<String, dynamic> _entry(pb.Entry e) => {
    'id': e.id,
    'track_id': e.trackId,
    'recorded_by': e.recordedBy,
    'value': e.value,
    'note': e.hasNote() ? e.note : null,
    'recorded_at': _ts(e.recordedAt),
    'revision': e.revision,
    'created_at': _ts(e.createdAt),
    'updated_at': _ts(e.updatedAt),
    'deleted_at': e.hasDeletedAt() ? _ts(e.deletedAt) : null,
  };

  static Map<String, dynamic> _member(pb.Member m) => {
    'track_id': m.trackId,
    'user_id': m.userId,
    'role': m.role,
    'notification_enabled': m.notificationEnabled,
    'created_at': _ts(m.createdAt),
    'deleted_at': m.hasDeletedAt() ? _ts(m.deletedAt) : null,
  };

  static Map<String, dynamic> _profile(pb.Profile p) => {
    'id': p.id,
    'username': p.hasUsername() ? p.username : null,
    'display_name': p.hasDisplayName() ? p.displayName : null,
    'avatar_url': p.hasAvatarUrl() ? p.avatarUrl : null,
    'in_rankings': p.hasInRankings() ? p.inRankings : null,
  };

  static Map<String, dynamic> _activity(pb.Activity a) => {
    'id': a.id,
    'name': a.name,
    'name_key': a.nameKey,
    'value_type': a.valueType,
    'unit': a.unit,
    'aggregations': a.aggregations.toList(),
    'better': a.better,
    'status': a.status,
    'merged_into': a.hasMergedInto() ? a.mergedInto : null,
    'created_at': _ts(a.createdAt),
  };

  static Map<String, dynamic> _entryPlace(pb.EntryPlace p) => {
    'entry_id': p.entryId,
    'profile_id': p.profileId,
    'country_code': p.hasCountryCode() ? p.countryCode : null,
    'town': p.hasTown() ? p.town : null,
    'captured_at': _ts(p.capturedAt),
  };

  static Map<String, dynamic> _scope(pb.RankingScope s) => {
    'name': s.hasName() ? s.name : null,
    'participants': s.participants,
    'my_value': s.hasMyValue() ? s.myValue : null,
    'my_rank': s.hasMyRank() ? s.myRank : null,
    'top_value': s.hasTopValue() ? s.topValue : null,
    'median': s.hasMedian() ? s.median : null,
    'below_share': s.hasBelowShare() ? s.belowShare : null,
  };
}
