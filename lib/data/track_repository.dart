import 'dart:convert';
import 'dart:math';

import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../domain/report_reason.dart';
import '../domain/track_types.dart';
import '../location/geo_fix.dart';
import '../location/place.dart';
import '../sync/remote_api.dart';
import 'database.dart';
import 'payloads.dart';

/// Outbox kinds, in the order the server needs them (a track before its
/// entries, a profile before anything that references it).
enum OutboxKind {
  profile(0),
  track(1),
  invitation(2),
  memberAdd(2),
  membership(2),
  report(2),
  entry(3),
  entryPlace(4),
  geoPoint(5),
  block(6);

  const OutboxKind(this.priority);
  final int priority;

  static OutboxKind fromName(String name) =>
      values.firstWhere((k) => k.name == name);
}

/// A track together with the current user's relationship to it.
class TrackView {
  const TrackView(this.track, this.myRole, {this.notificationsOn = true});

  final Track track;
  final MemberRole? myRole;
  final bool notificationsOn;

  bool get isOwner => myRole == MemberRole.owner;
  bool get canRecord =>
      isOwner ||
      (myRole == MemberRole.contributor &&
          track.visibility != TrackVisibility.personal);
}

/// One of my entries that carries a place, with its track.
class PlacedEntry {
  const PlacedEntry(this.entry, this.track);

  final Entry entry;
  final Track track;
}

/// An entry from someone else on a track the user follows.
class ActivityItem {
  const ActivityItem(this.entry, this.track, this.person);

  final Entry entry;
  final Track track;
  final Person? person;
}

/// All local reads and writes. Writes go to SQLite and the outbox in one
/// transaction and return immediately; the sync engine pushes them later.
/// Nothing here waits for the network.
class TrackRepository {
  TrackRepository(this.db, this.me, {DateTime Function()? clock, this.remote})
    : _clock = clock ?? DateTime.now;

  final AppDatabase db;

  /// Needed only for the online-only [createActivity].
  final RemoteApi? remote;

  /// The signed-in user's Antinvestor profile id.
  final String me;
  final DateTime Function() _clock;
  static const _uuid = Uuid();

  /// Called after every local write so sync can start straight away.
  void Function()? onLocalChange;

  // ---------------------------------------------------------------- reads

  /// Unmerged activities, curated first, then by name.
  Stream<List<Activity>> watchActivities() =>
      (db.select(db.activities)
            ..where((a) => a.mergedInto.isNull())
            ..orderBy([
              (a) => OrderingTerm.desc(a.status.equals('curated')),
              (a) => OrderingTerm.asc(a.name),
            ]))
          .watch();

  /// The activity with this id, following merges to the surviving one.
  Future<Activity?> activityFor(String? id) async {
    final seen = <String>{};
    var current = id;
    while (current != null && seen.add(current)) {
      final a = await (db.select(
        db.activities,
      )..where((x) => x.id.equals(current!))).getSingleOrNull();
      if (a == null || a.mergedInto == null) return a;
      current = a.mergedInto;
    }
    return null;
  }

  Stream<List<TrackView>> watchMyTracks() {
    final m = db.members;
    final query =
        db.select(db.tracks).join([
            innerJoin(
              m,
              m.trackId.equalsExp(db.tracks.id) &
                  m.userId.equals(me) &
                  m.deletedAt.isNull(),
            ),
          ])
          ..where(
            db.tracks.deletedAt.isNull() &
                m.role.isIn([
                  MemberRole.owner.name,
                  MemberRole.contributor.name,
                ]),
          )
          ..orderBy([OrderingTerm.asc(db.tracks.name)]);
    return query.watch().map(_toViews);
  }

  Stream<List<TrackView>> watchFollowedTracks() {
    final m = db.members;
    final query =
        db.select(db.tracks).join([
            innerJoin(
              m,
              m.trackId.equalsExp(db.tracks.id) &
                  m.userId.equals(me) &
                  m.deletedAt.isNull(),
            ),
          ])
          ..where(
            db.tracks.deletedAt.isNull() &
                m.role.equals(MemberRole.follower.name),
          )
          ..orderBy([OrderingTerm.asc(db.tracks.name)]);
    return query.watch().map(_toViews);
  }

  List<TrackView> _toViews(List<TypedResult> rows) => [
    for (final r in rows)
      TrackView(
        r.readTable(db.tracks),
        r.readTable(db.members).role,
        notificationsOn: r.readTable(db.members).notificationEnabled,
      ),
  ];

  Stream<TrackView?> watchTrack(String id) {
    final m = db.members;
    final query = db.select(db.tracks).join([
      leftOuterJoin(
        m,
        m.trackId.equalsExp(db.tracks.id) &
            m.userId.equals(me) &
            m.deletedAt.isNull(),
      ),
    ])..where(db.tracks.id.equals(id));
    return query.watchSingleOrNull().map((r) {
      if (r == null) return null;
      final member = r.readTableOrNull(m);
      return TrackView(
        r.readTable(db.tracks),
        member?.role,
        notificationsOn: member?.notificationEnabled ?? false,
      );
    });
  }

  Stream<List<Entry>> watchEntries(String trackId) =>
      (db.select(db.entries)
            ..where((e) => e.trackId.equals(trackId) & e.deletedAt.isNull())
            ..orderBy([(e) => OrderingTerm.desc(e.recordedAt)]))
          .watch();

  /// Entries for many tracks at once, for overview cards.
  Stream<Map<String, List<Entry>>> watchEntriesFor(Set<String> trackIds) {
    if (trackIds.isEmpty) return Stream.value(const {});
    return (db.select(db.entries)
          ..where((e) => e.trackId.isIn(trackIds) & e.deletedAt.isNull())
          ..orderBy([(e) => OrderingTerm.desc(e.recordedAt)]))
        .watch()
        .map((rows) {
          final map = <String, List<Entry>>{};
          for (final e in rows) {
            (map[e.trackId] ??= []).add(e);
          }
          return map;
        });
  }

  Stream<List<Member>> watchMembers(String trackId) => (db.select(
    db.members,
  )..where((m) => m.trackId.equals(trackId) & m.deletedAt.isNull())).watch();

  Stream<Map<String, Person>> watchPeople() => db
      .select(db.profiles)
      .watch()
      .map((rows) => {for (final p in rows) p.id: p});

  Stream<Person?> watchPerson(String id) => (db.select(
    db.profiles,
  )..where((p) => p.id.equals(id))).watchSingleOrNull();

  /// Latest entries others recorded on tracks the user follows or shares.
  Stream<List<ActivityItem>> watchActivity({int limit = 20}) {
    final m = db.members;
    final query =
        db.select(db.entries).join([
            innerJoin(db.tracks, db.tracks.id.equalsExp(db.entries.trackId)),
            innerJoin(
              m,
              m.trackId.equalsExp(db.entries.trackId) &
                  m.userId.equals(me) &
                  m.deletedAt.isNull(),
            ),
            leftOuterJoin(
              db.profiles,
              db.profiles.id.equalsExp(db.entries.recordedBy),
            ),
          ])
          ..where(
            db.entries.deletedAt.isNull() &
                db.tracks.deletedAt.isNull() &
                db.entries.recordedBy.equals(me).not(),
          )
          ..orderBy([OrderingTerm.desc(db.entries.recordedAt)])
          ..limit(limit);
    return query.watch().map(
      (rows) => [
        for (final r in rows)
          ActivityItem(
            r.readTable(db.entries),
            r.readTable(db.tracks),
            r.readTableOrNull(db.profiles),
          ),
      ],
    );
  }

  /// Distinct people following or contributing to the user's own tracks.
  Stream<int> watchFollowerCount() {
    final owned = db.alias(db.members, 'owned');
    final query =
        db.selectOnly(db.members, distinct: true).join([
            innerJoin(
              owned,
              owned.trackId.equalsExp(db.members.trackId) &
                  owned.userId.equals(me) &
                  owned.role.equals(MemberRole.owner.name) &
                  owned.deletedAt.isNull(),
            ),
          ])
          ..addColumns([db.members.userId])
          ..where(
            db.members.deletedAt.isNull() & db.members.userId.equals(me).not(),
          );
    return query.watch().map((rows) => rows.length);
  }

  // ------------------------------------------------------------ activities

  /// Creates (or finds) a shared activity on the server and stores it
  /// locally. Online only: returns null when there is no connection.
  /// Other server errors, such as a same-name activity with a different
  /// unit, are rethrown as [RemoteException].
  Future<Activity?> createActivity({
    required String name,
    required ValueType valueType,
    String unit = '',
    required List<Aggregation> aggregations,
    required Better better,
  }) async {
    final remote = this.remote;
    if (remote == null) return null;
    final Map<String, dynamic> row;
    try {
      row = await remote.createActivity({
        'name': name.trim(),
        'value_type': valueType.code,
        'unit': valueType == ValueType.number ? unit.trim() : '',
        'aggregations': [for (final a in aggregations) a.code],
        'better': better.code,
      });
    } on RemoteException catch (e) {
      if (e.offline) return null;
      rethrow;
    }
    await db
        .into(db.activities)
        .insertOnConflictUpdate(Payloads.activityFromServer(row));
    return (db.select(
      db.activities,
    )..where((a) => a.id.equals(row['id'] as String))).getSingle();
  }

  // --------------------------------------------------------------- tracks

  Future<Track> createTrack({
    required String name,
    String description = '',
    required ValueType valueType,
    String unit = '',
    required Frequency frequency,
    required TrackVisibility visibility,
    required Aggregation aggregation,
    String? activityId,
    bool inRankings = true,
  }) async {
    final now = _clock();
    final track = Track(
      id: _uuid.v4(),
      ownerId: me,
      name: name.trim(),
      description: description.trim(),
      valueType: valueType,
      unit: unit.trim(),
      frequency: frequency,
      visibility: visibility,
      aggregation: aggregation,
      activityId: activityId,
      inRankings: inRankings,
      version: 1,
      createdAt: now,
      updatedAt: now,
      deletedAt: null,
      dirty: true,
    );
    await db.transaction(() async {
      await db.into(db.tracks).insert(track);
      await db
          .into(db.members)
          .insertOnConflictUpdate(
            MembersCompanion.insert(
              trackId: track.id,
              userId: me,
              role: MemberRole.owner,
              createdAt: now,
            ),
          );
      await _enqueue(OutboxKind.track, track.id, Payloads.track(track));
    });
    _changed();
    return track;
  }

  /// Saves a changed configuration as a new version.
  Future<Track> updateTrack(Track edited) async {
    final current = await _ownedTrack(edited.id);
    final next = edited.copyWith(
      ownerId: current.ownerId,
      valueType: current.valueType,
      version: current.version + 1,
      createdAt: current.createdAt,
      updatedAt: _clock(),
      dirty: true,
    );
    await db.transaction(() async {
      await db.update(db.tracks).replace(next);
      await _enqueue(OutboxKind.track, next.id, Payloads.track(next));
    });
    _changed();
    return next;
  }

  /// Tombstones the track so the deletion reaches every follower.
  Future<void> deleteTrack(String id) async {
    final current = await _ownedTrack(id);
    final now = _clock();
    await db.transaction(() async {
      // Places and points of its entries must not be sent afterwards.
      final ids = db.selectOnly(db.entries)
        ..addColumns([db.entries.id])
        ..where(db.entries.trackId.equals(id));
      await (db.delete(db.outbox)..where(
            (o) =>
                o.entityId.isInQuery(ids) &
                o.kind.isIn([
                  OutboxKind.entryPlace.name,
                  OutboxKind.geoPoint.name,
                ]),
          ))
          .go();
      await updateTrack(current.copyWith(deletedAt: Value(now)));
    });
  }

  Future<Track> _ownedTrack(String id) async {
    final t = await (db.select(
      db.tracks,
    )..where((t) => t.id.equals(id))).getSingle();
    if (t.ownerId != me) {
      throw StateError('Only the owner can change a track');
    }
    return t;
  }

  // -------------------------------------------------------------- entries

  Future<Entry> recordEntry({
    required String trackId,
    required double value,
    DateTime? recordedAt,
    String? note,
  }) async {
    final now = _clock();
    final entry = Entry(
      id: _uuid.v4(),
      trackId: trackId,
      recordedBy: me,
      value: value,
      note: _clean(note),
      recordedAt: recordedAt ?? now,
      revision: 1,
      createdAt: now,
      updatedAt: now,
      deletedAt: null,
      dirty: true,
    );
    await db.transaction(() async {
      await db.into(db.entries).insert(entry);
      await _enqueue(OutboxKind.entry, entry.id, Payloads.entry(entry));
    });
    _changed();
    return entry;
  }

  /// A correction is a new revision of the same entry.
  Future<Entry> correctEntry(
    Entry entry, {
    double? value,
    DateTime? recordedAt,
    String? note,
  }) async {
    if (entry.recordedBy != me) {
      throw StateError('Only the person who recorded an entry can change it');
    }
    final current = await (db.select(
      db.entries,
    )..where((e) => e.id.equals(entry.id))).getSingle();
    final next = current.copyWith(
      value: value ?? current.value,
      recordedAt: recordedAt ?? current.recordedAt,
      note: note == null ? Value(current.note) : Value(_clean(note)),
      revision: current.revision + 1,
      updatedAt: _clock(),
      dirty: true,
    );
    await db.transaction(() async {
      await db.update(db.entries).replace(next);
      await _enqueue(OutboxKind.entry, next.id, Payloads.entry(next));
    });
    _changed();
    return next;
  }

  Future<void> deleteEntry(Entry entry) async {
    final current = await (db.select(
      db.entries,
    )..where((e) => e.id.equals(entry.id))).getSingle();
    if (current.recordedBy != me) {
      throw StateError('Only the person who recorded an entry can delete it');
    }
    final now = _clock();
    final next = current.copyWith(
      deletedAt: Value(now),
      revision: current.revision + 1,
      updatedAt: now,
      dirty: true,
    );
    await db.transaction(() async {
      await db.update(db.entries).replace(next);
      await _enqueue(OutboxKind.entry, next.id, Payloads.entry(next));
      // A deleted entry's place and point must not be sent afterwards.
      await (db.delete(db.outbox)..where(
            (o) =>
                o.entityId.equals(next.id) &
                o.kind.isIn([
                  OutboxKind.entryPlace.name,
                  OutboxKind.geoPoint.name,
                ]),
          ))
          .go();
    });
    _changed();
  }

  static const geoDeviceIdKey = 'geo_device_id';

  /// A stable random id for this install, sent with every location point.
  Future<String> geoDeviceId() async {
    final existing = await db.readValue(geoDeviceIdKey);
    if (existing != null && existing.length >= 3) return existing;
    final id = 'daymark-${_uuid.v4()}';
    await db.writeValue(geoDeviceIdKey, id);
    return id;
  }

  /// Records where an entry was made. The point always goes to the
  /// geolocation service; the coarse [place] only when it was resolved.
  Future<void> attachPlace(String entryId, Place? place, GeoFix fix) async {
    final entry = await (db.select(
      db.entries,
    )..where((e) => e.id.equals(entryId))).getSingleOrNull();
    if (entry == null || entry.deletedAt != null) return;
    final deviceId = await geoDeviceId();
    await db.transaction(() async {
      if (place != null) {
        await (db.update(db.entries)..where((e) => e.id.equals(entryId))).write(
          EntriesCompanion(
            placeTown: Value(place.town),
            placeCountry: Value(place.countryCode),
          ),
        );
        await _enqueue(
          OutboxKind.entryPlace,
          entryId,
          Payloads.entryPlace(entryId, place, fix.at),
        );
      }
      await _enqueue(
        OutboxKind.geoPoint,
        entryId,
        fix.toPoint(
          deviceId: deviceId,
          entryId: entryId,
          trackId: entry.trackId,
        ),
      );
    });
    _changed();
  }

  // ---------------------------------------------------------- subscriptions

  /// Follows a public track found through discovery. The track's
  /// definition is stored straight away; its history arrives on next sync.
  Future<void> follow(TracksCompanion track) async {
    final trackId = track.id.value;
    await db.transaction(() async {
      await db.into(db.tracks).insert(track, mode: InsertMode.insertOrIgnore);
      await db
          .into(db.members)
          .insertOnConflictUpdate(
            MembersCompanion.insert(
              trackId: trackId,
              userId: me,
              role: MemberRole.follower,
              createdAt: _clock(),
              deletedAt: const Value(null),
              dirty: const Value(true),
            ),
          );
      await _enqueue(OutboxKind.membership, trackId, {'action': 'follow'});
    });
    _changed();
  }

  /// Stops following. Local copies are dropped at once; the server learns
  /// of it through the outbox.
  Future<void> unfollow(String trackId) async {
    await db.transaction(() async {
      await (db.update(
        db.members,
      )..where((m) => m.trackId.equals(trackId) & m.userId.equals(me))).write(
        MembersCompanion(deletedAt: Value(_clock()), dirty: const Value(true)),
      );
      await (db.delete(
        db.entries,
      )..where((e) => e.trackId.equals(trackId))).go();
      await (db.delete(db.members)..where(
            (m) => m.trackId.equals(trackId) & m.userId.equals(me).not(),
          ))
          .go();
      await (db.delete(
        db.tracks,
      )..where((t) => t.id.equals(trackId) & t.ownerId.equals(me).not())).go();
      await _enqueue(OutboxKind.membership, trackId, {'action': 'leave'});
    });
    _changed();
  }

  Future<void> setNotifications(String trackId, bool enabled) async {
    await db.transaction(() async {
      await (db.update(
        db.members,
      )..where((m) => m.trackId.equals(trackId) & m.userId.equals(me))).write(
        MembersCompanion(
          notificationEnabled: Value(enabled),
          dirty: const Value(true),
        ),
      );
      // Do not overwrite a pending follow with a notifications-only change.
      final pending = await _pendingMembership(trackId);
      if (pending == null || pending['action'] == 'notifications') {
        await _enqueue(OutboxKind.membership, trackId, {
          'action': 'notifications',
          'notification_enabled': enabled,
        });
      } else {
        await _enqueue(OutboxKind.membership, trackId, {
          ...pending,
          'notification_enabled': enabled,
        });
      }
    });
    _changed();
  }

  Future<Map<String, dynamic>?> _pendingMembership(String trackId) async {
    final row =
        await (db.select(db.outbox)..where(
              (o) =>
                  o.kind.equals(OutboxKind.membership.name) &
                  o.entityId.equals(trackId),
            ))
            .getSingleOrNull();
    return row == null ? null : jsonDecode(row.payload) as Map<String, dynamic>;
  }

  /// Creates a share link. Works offline: the code is generated here and
  /// becomes redeemable once it syncs.
  Future<Invitation> createInvitation(
    String trackId, {
    MemberRole role = MemberRole.follower,
    Duration? validFor = const Duration(days: 14),
  }) async {
    await _ownedTrack(trackId);
    final now = _clock();
    final invitation = Invitation(
      id: _uuid.v4(),
      trackId: trackId,
      inviteCode: _inviteCode(),
      role: role,
      expiresAt: validFor == null ? null : now.add(validFor),
      createdAt: now,
    );
    await db.transaction(() async {
      await db.into(db.invitations).insert(invitation);
      await _enqueue(
        OutboxKind.invitation,
        invitation.id,
        Payloads.invitation(invitation, me),
      );
    });
    _changed();
    return invitation;
  }

  /// Adds a specific person to a track the user owns.
  Future<void> addMember(String trackId, String userId, MemberRole role) async {
    await _ownedTrack(trackId);
    await db.transaction(() async {
      await db
          .into(db.members)
          .insertOnConflictUpdate(
            MembersCompanion.insert(
              trackId: trackId,
              userId: userId,
              role: role,
              createdAt: _clock(),
              dirty: const Value(true),
            ),
          );
      await _enqueue(OutboxKind.memberAdd, '$trackId|$userId', {
        'track_id': trackId,
        'user_id': userId,
        'role': role.code,
      });
    });
    _changed();
  }

  Future<void> saveOwnProfile(Person person) async {
    await db.transaction(() async {
      await db.into(db.profiles).insertOnConflictUpdate(person);
      await _enqueue(
        OutboxKind.profile,
        person.id,
        Payloads.profile(person, inRankings: await readInRankings(db)),
      );
    });
    _changed();
  }

  /// The stored consent, or null when this device has no choice yet. Callers
  /// must not send a default to the server: it may hold an opt-out.
  static Future<bool?> readInRankings(AppDatabase db) async =>
      switch (await db.readValue(inRankingsKey)) {
        'true' => true,
        'false' => false,
        _ => null,
      };

  static const inRankingsKey = 'in_rankings';

  Stream<bool> watchInRankings() =>
      db.watchValue(inRankingsKey).map((v) => v != 'false');

  /// Stores the consent and sends it with the profile. Without a local
  /// profile row it is stored only; the next profile push carries it.
  Future<void> setInRankings(bool value) async {
    await db.transaction(() async {
      await db.writeValue(inRankingsKey, value.toString());
      final mine = await (db.select(
        db.profiles,
      )..where((p) => p.id.equals(me))).getSingleOrNull();
      if (mine != null) {
        await _enqueue(
          OutboxKind.profile,
          mine.id,
          Payloads.profile(mine, inRankings: value),
        );
      }
    });
    _changed();
  }

  /// My entries that have a place, newest first, with their track.
  Stream<List<PlacedEntry>> watchPlacedEntries() {
    final q =
        db.select(db.entries).join([
            innerJoin(db.tracks, db.tracks.id.equalsExp(db.entries.trackId)),
          ])
          ..where(
            db.entries.recordedBy.equals(me) &
                db.entries.deletedAt.isNull() &
                (db.entries.placeTown.isNotNull() |
                    db.entries.placeCountry.isNotNull()),
          )
          ..orderBy([OrderingTerm.desc(db.entries.recordedAt)]);
    return q.watch().map(
      (rows) => [
        for (final r in rows)
          PlacedEntry(r.readTable(db.entries), r.readTable(db.tracks)),
      ],
    );
  }

  // ----------------------------------------------------- blocks, reports

  Stream<List<BlockedPerson>> watchBlocked() => (db.select(
    db.blocks,
  )..orderBy([(b) => OrderingTerm.asc(b.name)])).watch();

  /// Keeps the user and [userId] apart. Their tracks leave this device at
  /// once and they leave the user's tracks; the server does the same for both.
  Future<void> block(String userId, String name) async {
    if (userId == me) throw StateError('You cannot block yourself');
    await db.transaction(() async {
      await db
          .into(db.blocks)
          .insertOnConflictUpdate(
            BlocksCompanion.insert(userId: userId, name: name),
          );
      final tracks = await db.select(db.tracks).get();
      for (final t in tracks.where((t) => t.ownerId == userId)) {
        await (db.delete(
          db.entries,
        )..where((e) => e.trackId.equals(t.id))).go();
        await (db.delete(
          db.members,
        )..where((m) => m.trackId.equals(t.id))).go();
        await (db.delete(db.tracks)..where((x) => x.id.equals(t.id))).go();
        // A follow still waiting would be refused.
        await (db.delete(db.outbox)..where(
              (o) =>
                  o.kind.equals(OutboxKind.membership.name) &
                  o.entityId.equals(t.id),
            ))
            .go();
      }
      final mine = [
        for (final t in tracks)
          if (t.ownerId == me) t.id,
      ];
      await (db.update(db.members)
            ..where((m) => m.userId.equals(userId) & m.trackId.isIn(mine)))
          .write(MembersCompanion(deletedAt: Value(_clock())));
      await _enqueue(OutboxKind.block, userId, {'blocked': true});
    });
    _changed();
  }

  /// Lifts a block. Tracks have to be followed or shared again.
  Future<void> unblock(String userId) async {
    await db.transaction(() async {
      await (db.delete(db.blocks)..where((b) => b.userId.equals(userId))).go();
      await _enqueue(OutboxKind.block, userId, {'blocked': false});
    });
    _changed();
  }

  /// Reports one track, entry or person to the operators.
  Future<void> report({
    String? trackId,
    String? entryId,
    String? userId,
    required ReportReason reason,
    String details = '',
  }) async {
    assert([trackId, entryId, userId].nonNulls.length == 1);
    final id = _uuid.v4();
    await _enqueue(OutboxKind.report, id, {
      'id': id,
      'track_id': ?trackId,
      'entry_id': ?entryId,
      'user_id': ?userId,
      'reason': reason.code,
      'details': details.trim(),
    });
    _changed();
  }

  // --------------------------------------------------------------- outbox

  Stream<int> watchPendingCount() {
    final count = db.outbox.entityId.count();
    return (db.selectOnly(db.outbox)
          ..addColumns([count])
          ..where(db.outbox.failedReason.isNull()))
        .watchSingle()
        .map((r) => r.read(count) ?? 0);
  }

  Stream<List<PendingChange>> watchFailed() =>
      (db.select(db.outbox)..where((o) => o.failedReason.isNotNull())).watch();

  Future<void> discardFailed() =>
      (db.delete(db.outbox)..where((o) => o.failedReason.isNotNull())).go();

  Future<void> _enqueue(
    OutboxKind kind,
    String entityId,
    Map<String, Object?> payload,
  ) {
    final now = _clock();
    return db
        .into(db.outbox)
        .insertOnConflictUpdate(
          OutboxCompanion.insert(
            kind: kind.name,
            entityId: entityId,
            payload: jsonEncode(payload),
            token: _uuid.v4(),
            enqueuedAt: now,
            nextAttemptAt: now,
            attempts: const Value(0),
            failedReason: const Value(null),
          ),
        );
  }

  void _changed() => onLocalChange?.call();

  static String? _clean(String? note) {
    final t = note?.trim();
    return t == null || t.isEmpty ? null : t;
  }

  static final _random = Random.secure();
  static const _alphabet =
      'ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnpqrstuvwxyz23456789';

  static String _inviteCode() => List.generate(
    12,
    (_) => _alphabet[_random.nextInt(_alphabet.length)],
  ).join();
}
