import 'dart:convert';
import 'dart:io' show gzip;
import 'dart:typed_data';

import 'package:antinvestor_auth_runtime/antinvestor_auth_runtime.dart';
import 'package:daymark/data/payloads.dart';
import 'package:daymark/domain/track_types.dart';
import 'package:daymark/gen/daymark/v1/daymark.pb.dart' as pb;
import 'package:daymark/sync/daymark_remote.dart';
import 'package:daymark/sync/remote_api.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:protobuf/protobuf.dart';
import 'package:protobuf/well_known_types/google/protobuf/timestamp.pb.dart';

import '../support/wire_runtime.dart';

/// Runs the real Connect client; only the HTTP exchange is faked.
void main() {
  late WireRuntime runtime;
  late DaymarkRemote remote;
  late String url;
  late Uint8List sent;

  void answer(GeneratedMessage message) => runtime.onSend = (u, body) async {
    url = u;
    sent = body;
    return ApiResponse(
      status: 200,
      headers: const {'content-type': 'application/proto'},
      body: message.writeToBuffer(),
    );
  };

  void refuse(int status, Object body, {String type = 'application/json'}) =>
      runtime.onSend = (_, _) async => ApiResponse(
        status: status,
        headers: {'content-type': type},
        body: utf8.encode(body is String ? body : jsonEncode(body)),
      );

  Map<String, Object?> refusal(String code, String sqlState) => {
    'code': code,
    'message': 'no',
    'details': [
      {
        'type': 'daymark.v1.ErrorInfo',
        'value': base64
            .encode(pb.ErrorInfo(reason: sqlState).writeToBuffer())
            .replaceAll('=', ''),
      },
    ],
  };

  Future<RemoteException> failure(Future<void> Function() call) async {
    try {
      await call();
    } on RemoteException catch (e) {
      return e;
    }
    fail('expected a RemoteException');
  }

  setUp(() {
    runtime = WireRuntime((_, _) => throw UnimplementedError());
    remote = DaymarkRemote(runtime);
  });

  final at = DateTime.utc(2026, 12, 18, 9, 30, 0, 123, 456);

  test('accepts replies the HTTP client has already decompressed', () async {
    final body = pb.PullChangesResponse(serverTime: Timestamp.fromDateTime(at))
        .writeToBuffer();
    final compressedLength = gzip.encode(body).length;
    // As dart:io delivers them: plain bytes, with the headers left in place.
    // The stale content-length counts the compressed bytes and would fail
    // Connect's length check ("promised N bytes, received M").
    for (final encoding in ['content-encoding', 'Content-Encoding']) {
      for (final length in ['content-length', 'Content-Length']) {
        runtime.onSend = (_, _) async => ApiResponse(
          status: 200,
          headers: {
            'content-type': 'application/proto',
            encoding: 'gzip',
            length: '$compressedLength',
          },
          body: body,
        );
        final result = await remote.pull(null);
        expect(result.serverTime, at);
      }
    }
  });

  test('an entry of 0 survives the round trip', () async {
    final row = {
      'id': 'e1',
      'track_id': 't1',
      'value': 0.0,
      'note': null,
      'recorded_at': at.toIso8601String(),
      'revision': 1,
      'created_at': at.toIso8601String(),
      'updated_at': at.toIso8601String(),
      'deleted_at': null,
    };
    final stamp = Timestamp.fromDateTime(at);
    answer(
      pb.PushEntryResponse(
        entry: pb.Entry(
          id: 'e1',
          trackId: 't1',
          recordedBy: 'john',
          recordedAt: stamp,
          revision: 1,
          createdAt: stamp,
          updatedAt: stamp,
        ),
      ),
    );

    final server = await remote.pushEntry(row);
    expect(
      url,
      'https://api.stawi.org/daymark/daymark.v1.DaymarkService/PushEntry',
    );
    final request = pb.PushEntryRequest.fromBuffer(sent).entry;
    expect(request.recordedAt.toDateTime(), at);
    expect(request.hasNote(), isFalse);
    expect(request.hasDeletedAt(), isFalse);

    expect(server, {...row, 'recorded_by': 'john'});
    expect(Payloads.entryFromServer(server).value.value, 0);
  });

  test('queued payloads of every kind are accepted', () async {
    answer(pb.UpsertProfileResponse());
    await remote.upsertProfile({
      'id': 'john',
      'username': null,
      'display_name': 'John',
      'avatar_url': null,
      'in_rankings': false,
    });
    final profile = pb.UpsertProfileRequest.fromBuffer(sent).profile;
    expect(profile.hasUsername(), isFalse);
    expect(profile.hasInRankings(), isTrue);

    answer(pb.CreateInvitationResponse());
    await remote.createInvitation({
      'id': 'i1',
      'track_id': 't1',
      'invited_by': 'john',
      'invite_code': 'abcdefgh',
      'role': 'follower',
      'expires_at': null,
    });
    expect(pb.CreateInvitationRequest.fromBuffer(sent).inviteCode, 'abcdefgh');

    answer(pb.AddMemberResponse());
    await remote.addMember({
      'track_id': 't1',
      'user_id': 'mary',
      'role': 'contributor',
    });
    expect(pb.AddMemberRequest.fromBuffer(sent).userId, 'mary');

    answer(pb.PushEntryPlaceResponse());
    await remote.pushEntryPlace({
      'entry_id': 'e1',
      'country_code': 'KE',
      'town': null,
      'captured_at': at.toIso8601String(),
    });
    expect(pb.PushEntryPlaceRequest.fromBuffer(sent).place.countryCode, 'KE');
  });

  test('pulled rows can be stored', () async {
    final stamp = Timestamp.fromDateTime(at);
    answer(
      pb.PullChangesResponse(
        serverTime: stamp,
        tracks: [
          pb.Track(
            id: 't1',
            ownerId: 'john',
            name: 'Running',
            valueType: 'number',
            frequency: 'daily',
            visibility: 'public',
            aggregation: 'sum',
            version: 2,
            inRankings: false,
            createdAt: stamp,
            updatedAt: stamp,
          ),
        ],
        members: [
          pb.Member(
            trackId: 't1',
            userId: 'john',
            role: 'owner',
            createdAt: stamp,
          ),
        ],
        profiles: [pb.Profile(id: 'john', inRankings: false)],
        activities: [
          pb.Activity(
            id: 'a1',
            name: 'Running',
            nameKey: 'running',
            valueType: 'number',
            aggregations: ['sum', 'max'],
            better: 'higher',
            status: 'curated',
            createdAt: stamp,
          ),
        ],
        entryPlaces: [
          pb.EntryPlace(entryId: 'e1', profileId: 'john', capturedAt: stamp),
        ],
        revoked: ['t9'],
      ),
    );

    final res = await remote.pull(at);
    expect(pb.PullChangesRequest.fromBuffer(sent).since.toDateTime(), at);
    expect(res.serverTime, at);
    expect(res.revoked, ['t9']);
    final track = Payloads.trackFromServer(res.tracks.single);
    expect(track.inRankings.value, isFalse);
    expect(track.activityId.value, isNull);
    expect(track.createdAt.value, at);
    final member = Payloads.memberFromServer(res.members.single);
    expect(member.notificationEnabled.value, isFalse);
    expect(res.profiles.single['in_rankings'], isFalse);
    expect(
      Payloads.activityFromServer(res.activities.single).aggregations.value,
      'sum,max',
    );
    expect(res.entryPlaces.single['profile_id'], 'john');

    await remote.pull(null);
    expect(pb.PullChangesRequest.fromBuffer(sent).hasSince(), isFalse);
  });

  test('hidden ranking figures stay hidden', () async {
    answer(
      pb.GetActivityRankingResponse(
        better: 'higher',
        world: pb.RankingScope(participants: 3),
      ),
    );
    final res = await remote.activityRanking(
      activityId: 'a1',
      period: 'week',
      anchor: DateTime(2026, 12, 18),
      aggregation: Aggregation.sum,
    );
    expect(pb.GetActivityRankingRequest.fromBuffer(sent).anchor, '2026-12-18');
    final world = res['world'] as Map<String, dynamic>;
    expect(world['participants'], 3);
    expect(world['median'], isNull);
    expect(res['country'], isNull);
  });

  group('failures', () {
    Future<void> push() => remote.follow('t1');

    for (final (status, code, sqlState, permanent) in [
      (403, 'permission_denied', '42501', true),
      (400, 'invalid_argument', '22P02', true),
      (400, 'invalid_argument', '23514', true),
      (409, 'already_exists', '23505', true),
      (400, 'failed_precondition', '23503', false),
      (404, 'not_found', 'P0002', false),
    ]) {
      test('$sqlState is ${permanent ? 'final' : 'retried'}', () async {
        refuse(status, refusal(code, sqlState));
        final e = await failure(push);
        expect(e.permanent, permanent);
        expect(e.code, sqlState);
        expect(e.message, 'no');
        expect(e.signInRequired, isFalse);
      });
    }

    test('a bad invitation code is final', () async {
      refuse(404, refusal('not_found', 'P0002'));
      final e = await failure(() => remote.redeemInvitation('nope'));
      expect(e.permanent, isTrue);
    });

    test('a proxy answer never discards a change', () async {
      for (final status in [400, 403, 404, 502, 503]) {
        refuse(status, '<html>nope</html>', type: 'text/html');
        final e = await failure(push);
        expect(e.permanent, isFalse, reason: '$status');
        expect(e.signInRequired, isFalse, reason: '$status');
      }
    });

    test('a refused token asks for a new sign-in', () async {
      refuse(401, {'code': 'unauthenticated', 'message': 'invalid token'});
      final e = await failure(push);
      expect(e.signInRequired, isTrue);
      expect(e.permanent, isFalse);
    });

    test('no network is offline', () async {
      runtime.onSend = (_, _) =>
          throw AuthError(AuthErrorCode.networkError, 'no route');
      expect((await failure(push)).offline, isTrue);
      runtime.onSend = (_, _) =>
          throw AuthError(AuthErrorCode.tokenRefreshFailed, 'later');
      expect((await failure(push)).offline, isFalse);
    });
  });

  test('a report names exactly one thing', () async {
    answer(pb.ReportResponse());
    await remote.report({
      'id': 'r1',
      'entry_id': 'e1',
      'reason': 'spam',
      'details': '',
    });
    expect(url, endsWith('/daymark.v1.DaymarkService/Report'));
    final req = pb.ReportRequest.fromBuffer(sent);
    expect(req.entryId, 'e1');
    expect(req.hasTrackId() || req.hasUserId(), isFalse);
  });

  test('blocking sends who, and a pull lists them', () async {
    answer(pb.SetBlockedResponse());
    await remote.setBlocked('peter', true);
    final req = pb.SetBlockedRequest.fromBuffer(sent);
    expect((req.userId, req.blocked), ('peter', true));

    answer(
      pb.PullChangesResponse(
        serverTime: Timestamp.fromDateTime(at),
        blocked: [pb.Profile(id: 'peter', displayName: 'Peter')],
      ),
    );
    final pulled = await remote.pull(null);
    expect(pulled.blocked.single, containsPair('display_name', 'Peter'));
  });

  test('deleting data says what, from where and when', () async {
    answer(pb.DeleteDataResponse(entries: 3));
    final count = await remote.deleteData(
      DeletableData.places,
      trackId: 't1',
      to: DateTime.utc(2026),
    );
    expect(count, 3);
    final req = pb.DeleteDataRequest.fromBuffer(sent);
    expect(req.what, 'places');
    expect(req.trackId, 't1');
    expect(req.hasRecordedFrom(), isFalse);
    expect(req.recordedTo.toDateTime(), DateTime.utc(2026));
  });

  test('deleting the account names nobody: the token says who', () async {
    answer(pb.DeleteAccountResponse());
    await remote.deleteAccount();
    expect(url, endsWith('/daymark.v1.DaymarkService/DeleteAccount'));
    expect(sent, isEmpty);
  });
}
