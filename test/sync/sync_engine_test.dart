import 'package:daymark/data/database.dart';
import 'package:daymark/data/track_repository.dart';
import 'package:daymark/domain/activity_x.dart';
import 'package:daymark/domain/report_reason.dart';
import 'package:daymark/domain/track_types.dart';
import 'package:daymark/location/geo_fix.dart';
import 'package:daymark/location/geo_sink.dart';
import 'package:daymark/location/place.dart';
import 'package:daymark/sync/remote_api.dart';
import 'package:daymark/sync/sync_engine.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fake_geo_sink.dart';
import '../support/fake_remote.dart';

void main() {
  late AppDatabase db;
  late FakeRemote remote;
  late TrackRepository repo;
  late SyncEngine engine;
  late FakeGeoSink geo;
  var clock = DateTime(2026, 12, 9, 8);

  SyncEngine engineFor(String me) => SyncEngine(
    db: db,
    remote: remote,
    me: me,
    clock: () => clock,
    geo: geo,
    loadProfile: () async => Person(
      id: me,
      username: me,
      displayName: me.toUpperCase(),
      avatarUrl: null,
    ),
  );

  setUp(() {
    clock = DateTime(2026, 12, 9, 8);
    geo = FakeGeoSink();
    db = AppDatabase(NativeDatabase.memory());
    remote = FakeRemote(me: 'john');
    repo = TrackRepository(db, 'john', clock: () => clock);
    engine = engineFor('john');
  });

  tearDown(() async {
    engine.dispose();
    await db.close();
  });

  Future<Track> pushups() => repo.createTrack(
    name: 'Push-ups',
    valueType: ValueType.number,
    unit: 'reps',
    frequency: Frequency.daily,
    visibility: TrackVisibility.public,
    aggregation: Aggregation.sum,
  );

  Future<int> outboxCount() async => (await db.select(db.outbox).get()).length;

  test('recording works fully offline and is queued', () async {
    remote.offline = true;
    final track = await pushups();
    await repo.recordEntry(trackId: track.id, value: 35);

    await engine.sync();

    expect(engine.currentStatus.online, isFalse);
    expect(await outboxCount(), 2);
    final entries = await repo.watchEntries(track.id).first;
    expect(entries.single.value, 35);
    expect(entries.single.dirty, isTrue);
  });

  test(
    'pending changes reach the server once back online, profile first',
    () async {
      remote.offline = true;
      final track = await pushups();
      await repo.recordEntry(trackId: track.id, value: 35);
      await engine.sync();

      remote.offline = false;
      await engine.sync();

      expect(remote.profiles.keys, contains('john'));
      expect(remote.tracks[track.id]!['name'], 'Push-ups');
      expect(remote.entries.values.single['value'], 35);
      expect(await outboxCount(), 0);
      final local = await repo.watchEntries(track.id).first;
      expect(local.single.dirty, isFalse);
    },
  );

  test('retrying a push does not duplicate entries', () async {
    final track = await pushups();
    final entry = await repo.recordEntry(trackId: track.id, value: 35);
    await engine.sync();
    // Same snapshot sent again, e.g. the ack was lost on a flaky network.
    await remote.pushEntry({
      'id': entry.id,
      'track_id': track.id,
      'value': 35.0,
      'recorded_at': entry.recordedAt.toUtc().toIso8601String(),
      'revision': 1,
      'created_at': entry.createdAt.toUtc().toIso8601String(),
      'updated_at': entry.updatedAt.toUtc().toIso8601String(),
    });
    expect(remote.entries.length, 1);
  });

  test('several edits before a sync coalesce into one push', () async {
    final track = await pushups();
    var entry = await repo.recordEntry(trackId: track.id, value: 10);
    entry = await repo.correctEntry(entry, value: 20);
    entry = await repo.correctEntry(entry, value: 30);
    expect(await outboxCount(), 2); // the track and the entry

    await engine.sync();

    expect(remote.entries[entry.id]!['value'], 30);
    expect(remote.entries[entry.id]!['revision'], 3);
  });

  test('an edit made while a push is in flight is not lost', () async {
    final track = await pushups();
    final entry = await repo.recordEntry(trackId: track.id, value: 10);
    var edited = false;
    remote.duringPush = () async {
      if (edited) return;
      edited = true;
      await repo.correctEntry(entry, value: 11);
    };

    await engine.sync();
    // The first push carried value 10; the correction must still be queued.
    expect(remote.entries[entry.id]!['value'], 10);
    expect(await outboxCount(), 1);

    remote.duringPush = null;
    await engine.sync();
    expect(remote.entries[entry.id]!['value'], 11);
    expect(await outboxCount(), 0);
  });

  test('transient failures back off; permanent ones are parked', () async {
    final track = await pushups();
    final flaky = await repo.recordEntry(trackId: track.id, value: 1);
    final bad = await repo.recordEntry(trackId: track.id, value: 2);
    remote.flakyIds.add(flaky.id);
    remote.rejectIds.add(bad.id);

    await engine.sync();

    final rows = {
      for (final o in await db.select(db.outbox).get()) o.entityId: o,
    };
    expect(rows[flaky.id]!.failedReason, isNull);
    expect(rows[flaky.id]!.nextAttemptAt.isAfter(clock), isTrue);
    expect(rows[bad.id]!.failedReason, 'permission denied');

    // Not retried before its backoff expires.
    remote.flakyIds.clear();
    await engine.sync();
    expect(remote.entries.containsKey(flaky.id), isFalse);

    clock = clock.add(const Duration(minutes: 1));
    await engine.sync();
    expect(remote.entries.containsKey(flaky.id), isTrue);
    expect(await repo.watchFailed().first, hasLength(1));
  });

  test('server keeps the newer track version; client adopts it', () async {
    final track = await pushups();
    await engine.sync();
    // Another device of the same owner pushed version 3.
    remote.tracks[track.id] = {
      ...remote.tracks[track.id]!,
      'name': 'Push-ups (morning)',
      'version': 3,
      '_t': DateTime.utc(2027),
    };
    // This device edits from version 1 → 2 and pushes.
    await repo.updateTrack(track.copyWith(name: 'Push-ups daily'));
    await engine.sync();

    final local = await repo.watchTrack(track.id).first;
    expect(local!.track.name, 'Push-ups (morning)');
    expect(local.track.version, 3);
    expect(local.track.dirty, isFalse);
  });

  test('deletes are tombstones that replicate', () async {
    final track = await pushups();
    final entry = await repo.recordEntry(trackId: track.id, value: 5);
    await engine.sync();
    await repo.deleteEntry(entry);
    await engine.sync();
    expect(remote.entries[entry.id]!['deleted_at'], isNotNull);
    expect(await repo.watchEntries(track.id).first, isEmpty);
  });

  group('following', () {
    setUp(() {
      remote.serverTrack('t-peter', 'peter');
      remote.serverEntry('e1', 't-peter', 'peter', 5.2);
      remote.serverEntry('e2', 't-peter', 'peter', 4.8);
      remote.me = 'john';
    });

    test('following a track pulls its full history', () async {
      await engine.sync(); // establish a cursor
      await repo.follow(
        TracksCompanion.insert(
          id: 't-peter',
          ownerId: 'peter',
          name: 'Running',
          valueType: ValueType.number,
          frequency: Frequency.daily,
          visibility: TrackVisibility.public,
          aggregation: Aggregation.sum,
          createdAt: clock,
          updatedAt: clock,
        ),
      );
      await engine.sync();

      final followed = await repo.watchFollowedTracks().first;
      expect(followed.single.track.id, 't-peter');
      expect(followed.single.canRecord, isFalse);
      expect(await repo.watchEntries('t-peter').first, hasLength(2));
    });

    test(
      'new entries from others raise a notice; own entries do not',
      () async {
        await repo.follow(
          TracksCompanion.insert(
            id: 't-peter',
            ownerId: 'peter',
            name: 'Running',
            valueType: ValueType.number,
            frequency: Frequency.daily,
            visibility: TrackVisibility.public,
            aggregation: Aggregation.sum,
            createdAt: clock,
            updatedAt: clock,
          ),
        );
        await engine.sync();
        final notices = <ActivityNotice>[];
        final sub = engine.activity.listen(notices.add);

        remote.serverEntry('e3', 't-peter', 'peter', 6.1);
        await engine.sync();
        await Future<void>.delayed(Duration.zero);

        expect(notices.single.entry.value, 6.1);
        expect(notices.single.trackName, 'Running');
        await sub.cancel();
      },
    );

    test('a revoked track is removed locally', () async {
      remote.members['t-peter|john'] = {
        'track_id': 't-peter',
        'user_id': 'john',
        'role': 'follower',
        'notification_enabled': true,
        'created_at': DateTime.utc(2026).toIso8601String(),
        'deleted_at': null,
        '_t': DateTime.utc(2027),
      };
      await engine.sync();
      expect(await repo.watchFollowedTracks().first, hasLength(1));

      remote.revoked.add('t-peter');
      await engine.sync();

      expect(await repo.watchFollowedTracks().first, isEmpty);
      expect(await repo.watchEntries('t-peter').first, isEmpty);
    });

    test('unfollow drops local copies immediately and syncs', () async {
      remote.members['t-peter|john'] = {
        'track_id': 't-peter',
        'user_id': 'john',
        'role': 'follower',
        'notification_enabled': true,
        'created_at': DateTime.utc(2026).toIso8601String(),
        'deleted_at': null,
        '_t': DateTime.utc(2027),
      };
      await engine.sync();
      remote.offline = true;
      await repo.unfollow('t-peter');
      expect(await repo.watchFollowedTracks().first, isEmpty);

      remote.offline = false;
      await engine.sync();
      expect(remote.members['t-peter|john']!['deleted_at'], isNotNull);
    });
  });

  test('contributors can record into a shared track', () async {
    remote.serverTrack('t-group', 'peter', visibility: 'shared');
    remote.members['t-group|john'] = {
      'track_id': 't-group',
      'user_id': 'john',
      'role': 'contributor',
      'notification_enabled': true,
      'created_at': DateTime.utc(2026).toIso8601String(),
      'deleted_at': null,
      '_t': DateTime.utc(2027),
    };
    await engine.sync();
    final mine = await repo.watchMyTracks().first;
    expect(mine.single.canRecord, isTrue);
    expect(mine.single.isOwner, isFalse);

    await repo.recordEntry(trackId: 't-group', value: 40);
    await engine.sync();
    expect(remote.entries.values.single['recorded_by'], 'john');
  });

  test('only the owner can edit a track', () async {
    remote.serverTrack('t-peter', 'peter');
    remote.members['t-peter|john'] = {
      'track_id': 't-peter',
      'user_id': 'john',
      'role': 'follower',
      'notification_enabled': true,
      'created_at': DateTime.utc(2026).toIso8601String(),
      'deleted_at': null,
      '_t': DateTime.utc(2027),
    };
    await engine.sync();
    final view = await repo.watchTrack('t-peter').first;
    expect(
      () => repo.updateTrack(view!.track.copyWith(name: 'x')),
      throwsStateError,
    );
  });

  test('follower count counts distinct people on my tracks', () async {
    final a = await pushups();
    final b = await repo.createTrack(
      name: 'Water',
      valueType: ValueType.number,
      unit: 'L',
      frequency: Frequency.daily,
      visibility: TrackVisibility.shared,
      aggregation: Aggregation.sum,
    );
    for (final (track, user) in [(a, 'peter'), (b, 'peter'), (b, 'mary')]) {
      await db
          .into(db.members)
          .insert(
            MembersCompanion.insert(
              trackId: track.id,
              userId: user,
              role: MemberRole.follower,
              createdAt: clock,
            ),
          );
    }
    expect(await repo.watchFollowerCount().first, 2);
  });

  test('invitation codes are created offline and pushed later', () async {
    final track = await pushups();
    remote.offline = true;
    final inv = await repo.createInvitation(
      track.id,
      role: MemberRole.contributor,
    );
    expect(inv.inviteCode, hasLength(12));
    remote.offline = false;
    await engine.sync();
    expect(remote.invitations[inv.inviteCode]!['role'], 'contributor');
  });

  test(
    'a refused session keeps changes queued until signing in again',
    () async {
      final track = await pushups();
      await engine.sync();
      await repo.recordEntry(trackId: track.id, value: 12);
      remote.refuseSession = true;
      await engine.sync();
      expect(engine.currentStatus.signInRequired, isTrue);
      expect(engine.currentStatus.online, isTrue);
      expect((await db.select(db.outbox).get()).single.attempts, 0);

      final calls = remote.pushCalls;
      await engine.poll();
      expect(remote.pushCalls, calls, reason: 'polling leaves it alone');

      remote.refuseSession = false;
      await engine.sync();
      expect(engine.currentStatus.signInRequired, isFalse);
      expect(await db.select(db.outbox).get(), isEmpty);
      expect(remote.entries, hasLength(1));
    },
  );

  test('polling picks up changes without showing progress', () async {
    await engine.sync();
    remote.serverTrack('t-peter', 'peter');
    await remote.follow('t-peter');
    final shown = <bool>[];
    final sub = engine.status.listen((s) => shown.add(s.syncing));
    await engine.poll();
    await pumpEventQueue();
    await sub.cancel();
    expect(await db.select(db.tracks).get(), hasLength(1));
    expect(shown, [false]);
  });

  test('sync calls made while a sync runs are not lost', () async {
    final track = await pushups();
    final first = engine.sync();
    await repo.recordEntry(trackId: track.id, value: 1);
    final second = engine.sync();
    await Future.wait([first, second]);
    await Future<void>.delayed(const Duration(milliseconds: 50));
    await engine.sync();
    expect(remote.entries, hasLength(1));
  });

  test('pull stores activities and applies own places to entries', () async {
    final track = await pushups();
    final entry = await repo.recordEntry(trackId: track.id, value: 10);
    await engine.sync();

    remote.activities['a1'] = {
      'id': 'a1',
      'name': 'Push-ups',
      'name_key': 'push-ups',
      'value_type': 'number',
      'unit': 'reps',
      'aggregations': ['sum', 'max'],
      'better': 'higher',
      'status': 'curated',
      'merged_into': null,
      'created_at': DateTime.utc(2026, 12, 10).toIso8601String(),
      '_t': DateTime.utc(2026, 12, 10),
    };
    remote.places[entry.id] = {
      'entry_id': entry.id,
      'profile_id': 'john',
      'country_code': 'KE',
      'town': 'Nairobi',
      'captured_at': DateTime.utc(2026, 12, 10).toIso8601String(),
      '_t': DateTime.utc(2026, 12, 10),
    };
    await engine.sync();

    expect(await db.select(db.activities).get(), hasLength(1));
    final row = await (db.select(
      db.entries,
    )..where((e) => e.id.equals(entry.id))).getSingle();
    expect(row.placeTown, 'Nairobi');
    expect(row.placeCountry, 'KE');
    final a = await repo.activityFor('a1');
    expect(a!.allowed, [Aggregation.sum, Aggregation.max]);
  });

  group('rankings consent', () {
    test(
      'absent local key leaves in_rankings out of the profile push',
      () async {
        await engine.sync();
        expect(remote.profiles['john']!.containsKey('in_rankings'), isFalse);
      },
    );

    test('an explicit false is sent', () async {
      await db.writeValue('in_rankings', 'false');
      await engine.sync();
      expect(remote.profiles['john']!['in_rankings'], false);
    });

    test('server false with no local key is adopted on pull', () async {
      remote.profiles['john'] = {
        'id': 'john',
        'in_rankings': false,
        '_t': DateTime(2026, 12, 1),
      };
      await engine.sync();
      expect(remote.profiles['john']!['in_rankings'], false);
      expect(await db.readValue('in_rankings'), 'false');
      expect(await repo.watchInRankings().first, isFalse);
    });

    test('a pending local choice beats the server value', () async {
      remote.profiles['john'] = {
        'id': 'john',
        'in_rankings': true,
        '_t': DateTime(2026, 12, 1),
      };
      await engine.sync();
      remote.offline = true;
      await repo.saveOwnProfile(
        const Person(
          id: 'john',
          username: 'john',
          displayName: 'J',
          avatarUrl: null,
        ),
      );
      await repo.setInRankings(false);
      remote.offline = false;
      remote.profiles['john']!['in_rankings'] = true;
      await engine.sync();
      expect(remote.profiles['john']!['in_rankings'], false);
      expect(await db.readValue('in_rankings'), 'false');
    });
  });

  group('places and location points', () {
    final fix = GeoFix(
      lat: -1.29,
      lng: 36.82,
      accuracy: 12,
      at: DateTime.utc(2026, 12, 9, 8),
    );
    const place = Place(countryCode: 'KE', town: 'Nairobi');

    Future<Entry> recorded() async {
      final track = await pushups();
      final entry = await repo.recordEntry(trackId: track.id, value: 10);
      await repo.attachPlace(entry.id, place, fix);
      return entry;
    }

    test('place and point are sent after the entry', () async {
      final entry = await recorded();
      await engine.sync();

      expect(remote.places[entry.id]?['town'], 'Nairobi');
      expect(geo.received.single['device_id'], startsWith('daymark-'));
      expect((geo.received.single['extra'] as Map)['entry_id'], entry.id);
      expect(await outboxCount(), 0);
    });

    test('geo point failure does not block entries', () async {
      geo.failWith = Exception('boom');
      final entry = await recorded();
      await engine.sync();

      expect(remote.entries, contains(entry.id));
      expect(remote.places, contains(entry.id));
      final rows = await db.select(db.outbox).get();
      expect(rows.single.kind, 'geoPoint');
      expect(rows.single.attempts, 1);
      expect(rows.single.failedReason, isNull);
    });

    test(
      'after the first geo failure the cycle sends no more points',
      () async {
        geo.failWith = Exception('boom');
        var calls = 0;
        final counting = _CountingSink(geo, () => calls++);
        final e = SyncEngine(
          db: db,
          remote: remote,
          me: 'john',
          clock: () => clock,
          geo: counting,
          loadProfile: () async => const Person(
            id: 'john',
            username: 'john',
            displayName: 'J',
            avatarUrl: null,
          ),
        );
        addTearDown(e.dispose);
        final track = await pushups();
        for (var i = 0; i < 3; i++) {
          final entry = await repo.recordEntry(
            trackId: track.id,
            value: 1.0 + i,
          );
          await repo.attachPlace(entry.id, place, fix);
        }
        await e.sync();

        expect(calls, 1);
        expect(remote.entries, hasLength(3));
        expect(remote.places, hasLength(3));
        expect(await db.readValue(SyncEngine.pullCursorKey), isNotNull);
        final points = (await db.select(db.outbox).get())
            .where((o) => o.kind == 'geoPoint')
            .toList();
        expect(points, hasLength(3));
        expect(points.map((o) => o.attempts).toList()..sort(), [0, 0, 1]);
      },
    );

    test('rejected geo point is dropped for good', () async {
      geo.rejected = 1;
      await recorded();
      await engine.sync();

      final rows = await db.select(db.outbox).get();
      expect(rows.single.kind, 'geoPoint');
      expect(rows.single.failedReason, isNotNull);
    });

    test('deleting an entry drops its pending place and point', () async {
      final entry = await recorded();
      await repo.deleteEntry(entry);

      final kinds = (await db.select(db.outbox).get()).map((o) => o.kind);
      expect(kinds, unorderedEquals(['track', 'entry']));
      expect(kinds, isNot(contains('entryPlace')));
      expect(kinds, isNot(contains('geoPoint')));
    });

    test('place push waits for its entry', () async {
      final entry = await recorded();
      remote.flakyIds.add(entry.id);
      await engine.sync();
      expect(remote.places, isEmpty);
      expect(
        (await db.select(db.outbox).get()).map((o) => o.kind),
        contains('entryPlace'),
      );

      remote.flakyIds.clear();
      clock = clock.add(const Duration(hours: 1));
      await engine.sync();
      expect(remote.places[entry.id]?['town'], 'Nairobi');
    });

    test('geo sink unreachable does not mark the app offline', () async {
      geo.failWith = const RemoteException('no route', offline: true);
      await recorded();
      await engine.sync();

      expect(engine.currentStatus.online, isTrue);
      expect(engine.currentStatus.lastSyncedAt, isNotNull);
    });

    test('missing geo sink is transient', () async {
      final bare = SyncEngine(
        db: db,
        remote: remote,
        me: 'john',
        clock: () => clock,
        loadProfile: () async => Person(
          id: 'john',
          username: 'john',
          displayName: 'J',
          avatarUrl: null,
        ),
      );
      addTearDown(bare.dispose);
      await recorded();
      await bare.sync();

      final row = (await db.select(db.outbox).get()).single;
      expect(row.failedReason, isNull);
      expect(row.attempts, 1);
    });

    test('place without a resolved town still queues the point', () async {
      final track = await pushups();
      final entry = await repo.recordEntry(trackId: track.id, value: 1);
      await repo.attachPlace(entry.id, null, fix);
      final kinds = (await db.select(db.outbox).get()).map((o) => o.kind);
      expect(kinds, contains('geoPoint'));
      expect(kinds, isNot(contains('entryPlace')));
    });
  });

  group('blocking and reporting', () {
    Future<void> followPeter() async {
      remote.serverTrack('t-peter', 'peter');
      remote.serverEntry('e1', 't-peter', 'peter', 5);
      await remote.follow('t-peter');
      await engine.sync();
    }

    test('blocking works offline and reaches the server later', () async {
      await followPeter();
      final mine = await pushups();
      await engine.sync();
      await remote.addMember({
        'track_id': mine.id,
        'user_id': 'peter',
        'role': 'contributor',
      });
      await engine.sync();
      remote.offline = true;

      await repo.block('peter', 'Peter');
      expect(await repo.watchTrack('t-peter').first, isNull);
      expect(await repo.watchEntries('t-peter').first, isEmpty);
      expect((await repo.watchMembers(mine.id).first).map((m) => m.userId), [
        'john',
      ]);
      expect((await repo.watchBlocked().first).single.name, 'Peter');

      remote.offline = false;
      await engine.sync();
      expect(remote.blocked, {'peter'});
      expect(await outboxCount(), 0);
      expect(await repo.watchTrack('t-peter').first, isNull);
    });

    test('a pull does not undo a block still on its way', () async {
      await engine.sync();
      remote.flakyIds.add('peter');
      await repo.block('peter', 'Peter');
      await engine.sync();
      expect(remote.blocked, isEmpty);
      expect(await repo.watchBlocked().first, hasLength(1));
    });

    test('the list follows the server, as on a new phone', () async {
      remote.blocked.add('peter');
      remote.profiles['peter'] = {'id': 'peter', 'display_name': 'Peter'};
      await engine.sync();
      expect((await repo.watchBlocked().first).single.name, 'Peter');

      await repo.unblock('peter');
      await engine.sync();
      expect(remote.blocked, isEmpty);
      expect(await repo.watchBlocked().first, isEmpty);
    });

    test('a blocked person causes no notices in a shared group', () async {
      remote.serverTrack('group', 'ann', visibility: 'shared');
      await remote.follow('group');
      remote.blocked.add('peter');
      await engine.sync();
      final notices = <ActivityNotice>[];
      final sub = engine.activity.listen(notices.add);
      remote.serverEntry('e-peter', 'group', 'peter', 1);
      remote.serverEntry('e-ann', 'group', 'ann', 2);
      await engine.sync();
      await pumpEventQueue();
      expect(notices.map((n) => n.entry.id), ['e-ann']);
      await sub.cancel();
    });

    test('a report is queued and sent before the block', () async {
      await followPeter();
      remote.offline = true;
      await repo.report(
        trackId: 't-peter',
        reason: ReportReason.spam,
        details: ' Ads ',
      );
      await repo.block('peter', 'Peter');
      remote.offline = false;
      await engine.sync();
      expect(remote.reports.single, containsPair('track_id', 't-peter'));
      expect(remote.reports.single, containsPair('details', 'Ads'));
      expect(OutboxKind.report.priority, lessThan(OutboxKind.block.priority));
    });
  });

  group('deleting some data', () {
    test(
      'includes what has not been sent, and only the chosen period',
      () async {
        remote.serverTrack('mine', 'john');
        await engine.sync();
        remote.offline = true;
        final old = await repo.recordEntry(
          trackId: 'mine',
          value: 1,
          recordedAt: DateTime.utc(2025, 3),
        );
        final recent = await repo.recordEntry(
          trackId: 'mine',
          value: 2,
          recordedAt: DateTime.utc(2026, 3),
        );
        await expectLater(
          engine.deleteData(DeletableData.entries, to: DateTime.utc(2026)),
          throwsA(isA<RemoteException>()),
        );
        expect(await db.select(db.entries).get(), hasLength(2));

        remote.offline = false;
        expect(
          await engine.deleteData(
            DeletableData.entries,
            to: DateTime.utc(2026),
          ),
          1,
        );
        await engine.sync();
        expect(remote.entries, isNot(contains(old.id)));
        expect(remote.entries, contains(recent.id));
        expect((await db.select(db.entries).get()).single.id, recent.id);
      },
    );

    test('only places keeps the entry and stops its unsent place', () async {
      remote.serverTrack('mine', 'john');
      await engine.sync();
      final e = await repo.recordEntry(trackId: 'mine', value: 1);
      await repo.attachPlace(
        e.id,
        const Place(countryCode: 'KE', town: 'Nairobi'),
        GeoFix(lat: 1, lng: 2, accuracy: 3, at: DateTime.utc(2026)),
      );
      expect(await engine.deleteData(DeletableData.places), 1);
      await engine.sync();
      expect(remote.entries, contains(e.id));
      expect(remote.places, isEmpty);
      final row = (await db.select(db.entries).get()).single;
      expect((row.value, row.placeTown, row.placeCountry), (1, null, null));
      expect(await db.select(db.outbox).get(), isEmpty);
    });
  });
}

class _CountingSink implements GeoSink {
  _CountingSink(this.inner, this.onCall);
  final GeoSink inner;
  final void Function() onCall;
  @override
  Future<GeoIngestResult> ingest(
    String subjectId,
    List<Map<String, Object?>> points,
  ) {
    onCall();
    return inner.ingest(subjectId, points);
  }
}
