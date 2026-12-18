import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:drift/drift.dart';

import '../data/database.dart';
import '../data/payloads.dart';
import '../data/track_repository.dart';
import '../location/geo_sink.dart';
import 'remote_api.dart';

/// Snapshot of synchronisation for the UI.
class SyncStatus {
  const SyncStatus({
    this.online = true,
    this.syncing = false,
    this.signInRequired = false,
    this.lastSyncedAt,
    this.lastError,
  });

  final bool online;
  final bool syncing;

  /// Nothing syncs until the user signs in again.
  final bool signInRequired;
  final DateTime? lastSyncedAt;
  final String? lastError;

  SyncStatus copyWith({
    bool? online,
    bool? syncing,
    bool? signInRequired,
    DateTime? lastSyncedAt,
    String? lastError,
    bool clearError = false,
  }) => SyncStatus(
    online: online ?? this.online,
    syncing: syncing ?? this.syncing,
    signInRequired: signInRequired ?? this.signInRequired,
    lastSyncedAt: lastSyncedAt ?? this.lastSyncedAt,
    lastError: clearError ? null : (lastError ?? this.lastError),
  );
}

/// A new entry from someone else on a track with notifications on.
class ActivityNotice {
  const ActivityNotice(this.entry, this.trackName, this.who);

  final Entry entry;
  final String trackName;
  final String who;
}

/// Supplies the signed-in user's profile from the profile service.
typedef ProfileLoader = Future<Person> Function();

/// Pushes the outbox, then pulls what changed. Local data is always the
/// source of truth for the UI; this only reconciles it with the server.
class SyncEngine {
  SyncEngine({
    required this.db,
    required this.remote,
    required this.me,
    required this.loadProfile,
    this.geo,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final AppDatabase db;
  final RemoteApi remote;
  final String me;
  final ProfileLoader loadProfile;
  final GeoSink? geo;
  final DateTime Function() _clock;

  static const pullCursorKey = 'pull_cursor';
  static const profileSyncedKey = 'profile_synced_at';

  /// Pulls overlap the previous cursor so rows committed out of order are
  /// not missed. Applying them twice is harmless.
  static const pullOverlap = Duration(minutes: 2);
  static const profileRefresh = Duration(hours: 12);

  final _status = StreamController<SyncStatus>.broadcast();
  final _activity = StreamController<ActivityNotice>.broadcast();
  SyncStatus _current = const SyncStatus();
  Future<void>? _running;
  bool _again = false;
  Timer? _debounce;

  Stream<SyncStatus> get status => _status.stream;
  SyncStatus get currentStatus => _current;
  Stream<ActivityNotice> get activity => _activity.stream;

  void _emit(SyncStatus s) {
    _current = s;
    if (!_status.isClosed) _status.add(s);
  }

  void setOnline(bool online) {
    final cameBack = online && !_current.online;
    _emit(_current.copyWith(online: online));
    if (cameBack) requestSync();
  }

  /// Coalesces bursts of triggers (typing, reconnecting) into one run.
  void requestSync({Duration delay = const Duration(milliseconds: 400)}) {
    _debounce?.cancel();
    _debounce = Timer(delay, () => unawaited(sync()));
  }

  /// Runs one full cycle. Concurrent calls join the running cycle and
  /// schedule one more, so no trigger is lost.
  Future<void> sync() => _run(quiet: false);

  /// Checks for changes in the background: shows no progress, and leaves a
  /// refused session alone until the user acts.
  Future<void> poll() async {
    if (_running != null || _current.signInRequired) return;
    await _run(quiet: true);
  }

  Future<void> _run({required bool quiet}) {
    if (_running != null) {
      _again = true;
      return _running!;
    }
    final run = _cycle(quiet: quiet).whenComplete(() {
      _running = null;
      if (_again) {
        _again = false;
        unawaited(sync());
      }
    });
    _running = run;
    return run;
  }

  /// Runs [action] with no sync under way and none starting until it is done.
  Future<void> whilePaused(Future<void> Function() action) async {
    while (_running != null) {
      await _running;
    }
    _debounce?.cancel();
    final done = Completer<void>();
    _running = done.future;
    try {
      await action();
    } finally {
      _running = null;
      _again = false;
      done.complete();
    }
  }

  /// Erases the user's own entries, or only their places, on the server and
  /// then here. Returns how many. Nothing is removed if the server fails.
  Future<int> deleteData(
    DeletableData what, {
    String? trackId,
    DateTime? from,
    DateTime? to,
  }) async {
    var count = 0;
    await whilePaused(() async {
      final onServer = await remote.deleteData(
        what,
        trackId: trackId,
        from: from,
        to: to,
      );
      count = await db.transaction(() async {
        final matching =
            await (db.select(db.entries)..where((e) {
                  var m = e.recordedBy.equals(me) & e.deletedAt.isNull();
                  if (trackId != null) m = m & e.trackId.equals(trackId);
                  if (from != null) {
                    m = m & e.recordedAt.isBiggerOrEqualValue(from);
                  }
                  if (to != null) m = m & e.recordedAt.isSmallerThanValue(to);
                  return m;
                }))
                .get();
        final entries = what == DeletableData.entries;
        final kinds = [
          if (entries) OutboxKind.entry.name,
          OutboxKind.entryPlace.name,
          OutboxKind.geoPoint.name,
        ];
        var here = 0;
        for (final e in matching) {
          if (entries || e.placeTown != null || e.placeCountry != null) here++;
          // Changes still waiting here would bring it back.
          await (db.delete(
            db.outbox,
          )..where((o) => o.entityId.equals(e.id) & o.kind.isIn(kinds))).go();
          final row = db.entries.id.equals(e.id);
          if (entries) {
            await (db.delete(db.entries)..where((_) => row)).go();
          } else {
            await (db.update(db.entries)..where((_) => row)).write(
              const EntriesCompanion(
                placeTown: Value(null),
                placeCountry: Value(null),
              ),
            );
          }
        }
        // Either side may have had some that the other did not.
        return max(here, onServer);
      });
    });
    requestSync();
    return count;
  }

  Future<void> _cycle({required bool quiet}) async {
    if (!quiet) _emit(_current.copyWith(syncing: true));
    try {
      await _ensureProfile();
      await pushOutbox();
      await pull();
      _emit(
        _current.copyWith(
          syncing: false,
          online: true,
          signInRequired: false,
          lastSyncedAt: _clock(),
          clearError: true,
        ),
      );
    } on RemoteException catch (e) {
      _emit(
        _current.copyWith(
          syncing: false,
          online: !e.offline,
          signInRequired: e.signInRequired || _current.signInRequired,
          lastError: e.offline ? null : e.message,
        ),
      );
    } catch (e) {
      _emit(_current.copyWith(syncing: false, lastError: '$e'));
    }
  }

  /// Mirrors the Antinvestor profile to the Daymark service, which needs it
  /// before any track or entry that references the user.
  Future<void> _ensureProfile() async {
    final last = await db.readValue(profileSyncedKey);
    if (last != null &&
        _clock().difference(DateTime.parse(last)) < profileRefresh) {
      return;
    }
    final person = await loadProfile();
    await db.into(db.profiles).insertOnConflictUpdate(person);
    await remote.upsertProfile(
      Payloads.profile(
        person,
        inRankings: await TrackRepository.readInRankings(db),
      ),
    );
    await db.writeValue(profileSyncedKey, _clock().toIso8601String());
  }

  /// Forces the profile to be fetched and mirrored on the next sync.
  Future<void> invalidateProfile() => (db.delete(
    db.keyValues,
  )..where((k) => k.key.equals(profileSyncedKey))).go();

  // ------------------------------------------------------------------ push

  Future<void> pushOutbox() async {
    final due =
        await (db.select(db.outbox)..where(
              (o) =>
                  o.failedReason.isNull() &
                  o.nextAttemptAt.isSmallerOrEqualValue(_clock()),
            ))
            .get();
    due.sort((a, b) {
      final p = OutboxKind.fromName(a.kind).priority
          .compareTo(OutboxKind.fromName(b.kind).priority);
      return p != 0 ? p : a.enqueuedAt.compareTo(b.enqueuedAt);
    });

    // One failed location point means the service is down or slow: leave the
    // rest queued until the next cycle so entries and the pull never wait.
    var geoStopped = false;
    for (final op in due) {
      final isGeo = op.kind == OutboxKind.geoPoint.name;
      if (isGeo && geoStopped) continue;
      try {
        await _send(op);
        // Only clear the exact change that was sent; a newer one may have
        // replaced it while the request was in flight.
        await (db.delete(db.outbox)..where(
              (o) =>
                  o.kind.equals(op.kind) &
                  o.entityId.equals(op.entityId) &
                  o.token.equals(op.token),
            ))
            .go();
      } on RemoteException catch (e) {
        if (isGeo) {
          geoStopped = true;
        } else if (e.offline || e.signInRequired) {
          rethrow; // nothing else will get through either
        }
        await _recordFailure(op, e);
      }
    }
  }

  Future<void> _send(PendingChange op) async {
    final payload = jsonDecode(op.payload) as Map<String, dynamic>;
    switch (OutboxKind.fromName(op.kind)) {
      case OutboxKind.profile:
        await remote.upsertProfile(payload);
      case OutboxKind.track:
        final server = await remote.pushTrack(payload);
        await _acceptTrack(server);
      case OutboxKind.entry:
        final server = await remote.pushEntry(payload);
        await _acceptEntry(server);
      case OutboxKind.invitation:
        await remote.createInvitation(payload);
      case OutboxKind.memberAdd:
        await remote.addMember(payload);
        await _cleanMember(
          payload['track_id'] as String,
          payload['user_id'] as String,
        );
      case OutboxKind.membership:
        final trackId = op.entityId;
        switch (payload['action']) {
          case 'follow':
            await remote.follow(trackId);
          case 'leave':
            await remote.leave(trackId);
        }
        final notify = payload['notification_enabled'];
        if (notify is bool && payload['action'] != 'leave') {
          await remote.setNotifications(trackId, notify);
        }
        await _cleanMember(trackId, me);
      case OutboxKind.entryPlace:
        await remote.pushEntryPlace(payload);
      case OutboxKind.geoPoint:
        await _sendGeoPoint(payload);
      case OutboxKind.report:
        await remote.report(payload);
      case OutboxKind.block:
        await remote.setBlocked(op.entityId, payload['blocked'] as bool);
    }
  }

  /// Location points are best effort and must never abort a cycle or change
  /// the online status, so every failure here is reported as transient.
  Future<void> _sendGeoPoint(Map<String, dynamic> payload) async {
    final sink = geo;
    if (sink == null) {
      throw const RemoteException('geolocation unavailable');
    }
    final GeoIngestResult result;
    try {
      result = await sink.ingest(me, [payload]);
    } on RemoteException catch (e) {
      if (e.permanent) rethrow;
      throw RemoteException(e.message, code: e.code);
    } catch (e) {
      throw RemoteException('geolocation: $e');
    }
    if (result.rejected > 0) {
      throw const RemoteException('location point rejected', permanent: true);
    }
  }

  Future<void> _recordFailure(PendingChange op, RemoteException e) async {
    final attempts = op.attempts + 1;
    if (e.permanent) {
      await _update(
        op,
        OutboxCompanion(
          attempts: Value(attempts),
          failedReason: Value(e.message),
        ),
      );
      return;
    }
    // 5s, 10s, 20s … capped at 30 minutes, with jitter.
    final base = Duration(seconds: 5 * pow(2, min(attempts - 1, 9)).toInt());
    final capped = base > const Duration(minutes: 30)
        ? const Duration(minutes: 30)
        : base;
    final jitter = Duration(
      milliseconds: Random().nextInt(capped.inMilliseconds ~/ 5 + 1),
    );
    await _update(
      op,
      OutboxCompanion(
        attempts: Value(attempts),
        nextAttemptAt: Value(_clock().add(capped + jitter)),
      ),
    );
  }

  Future<void> _update(PendingChange op, OutboxCompanion values) =>
      (db.update(db.outbox)..where(
            (o) =>
                o.kind.equals(op.kind) &
                o.entityId.equals(op.entityId) &
                o.token.equals(op.token),
          ))
          .write(values);

  /// Adopts the server's row when it is at least as new as ours. A newer
  /// local edit stays dirty and goes out on its own outbox entry.
  Future<void> _acceptTrack(Map<String, dynamic> server) async {
    final row = Payloads.trackFromServer(server);
    final local = await (db.select(
      db.tracks,
    )..where((t) => t.id.equals(row.id.value))).getSingleOrNull();
    if (local == null || row.version.value >= local.version) {
      await db.into(db.tracks).insertOnConflictUpdate(row);
    }
  }

  Future<void> _acceptEntry(Map<String, dynamic> server) async {
    final row = Payloads.entryFromServer(server);
    final local = await (db.select(
      db.entries,
    )..where((e) => e.id.equals(row.id.value))).getSingleOrNull();
    if (local == null || row.revision.value >= local.revision) {
      await db.into(db.entries).insertOnConflictUpdate(row);
    }
  }

  Future<void> _cleanMember(String trackId, String userId) =>
      (db.update(db.members)
            ..where((m) => m.trackId.equals(trackId) & m.userId.equals(userId)))
          .write(const MembersCompanion(dirty: Value(false)));

  // ------------------------------------------------------------------ pull

  Future<void> pull() async {
    final cursor = await db.readValue(pullCursorKey);
    final since = cursor == null
        ? null
        : DateTime.parse(cursor).subtract(pullOverlap);
    final result = await remote.pull(since);
    final notices = <ActivityNotice>[];

    await db.transaction(() async {
      for (final p in result.profiles) {
        await db
            .into(db.profiles)
            .insertOnConflictUpdate(Payloads.profileFromServer(p));
      }

      await _adoptServerConsent(result.profiles);
      final blocked = await _adoptBlocks(result.blocked);

      for (final a in result.activities) {
        await db
            .into(db.activities)
            .insertOnConflictUpdate(Payloads.activityFromServer(a));
      }

      for (final t in result.tracks) {
        final row = Payloads.trackFromServer(t);
        final local = await (db.select(
          db.tracks,
        )..where((x) => x.id.equals(row.id.value))).getSingleOrNull();
        // A pending local edit with a higher version wins until it is pushed.
        if (local == null ||
            !local.dirty ||
            row.version.value >= local.version) {
          await db.into(db.tracks).insertOnConflictUpdate(row);
        }
      }

      for (final m in result.members) {
        final row = Payloads.memberFromServer(m);
        final local =
            await (db.select(db.members)..where(
                  (x) =>
                      x.trackId.equals(row.trackId.value) &
                      x.userId.equals(row.userId.value),
                ))
                .getSingleOrNull();
        if (local == null || !local.dirty) {
          await db.into(db.members).insertOnConflictUpdate(row);
        }
      }

      final memberships = {
        for (final m in await (db.select(
          db.members,
        )..where((m) => m.userId.equals(me))).get())
          m.trackId: m,
      };
      final names = {
        for (final p in await db.select(db.profiles).get())
          p.id: p.displayName ?? p.username ?? 'Someone',
      };

      for (final e in result.entries) {
        final row = Payloads.entryFromServer(e);
        final local = await (db.select(
          db.entries,
        )..where((x) => x.id.equals(row.id.value))).getSingleOrNull();
        if (local != null &&
            local.dirty &&
            row.revision.value < local.revision) {
          continue;
        }
        await db.into(db.entries).insertOnConflictUpdate(row);

        final membership = memberships[row.trackId.value];
        if (local == null &&
            cursor != null &&
            row.recordedBy.value != me &&
            !blocked.contains(row.recordedBy.value) &&
            row.deletedAt.value == null &&
            (membership?.notificationEnabled ?? false)) {
          final track = await (db.select(
            db.tracks,
          )..where((t) => t.id.equals(row.trackId.value))).getSingleOrNull();
          final entry = await (db.select(
            db.entries,
          )..where((x) => x.id.equals(row.id.value))).getSingle();
          notices.add(
            ActivityNotice(
              entry,
              track?.name ?? 'a track',
              names[row.recordedBy.value] ?? 'Someone',
            ),
          );
        }
      }

      for (final p in result.entryPlaces) {
        if (p['profile_id'] != me) continue;
        await (db.update(db.entries)
              ..where((x) => x.id.equals(p['entry_id'] as String)))
            .write(Payloads.placeFromServer(p));
      }

      for (final trackId in result.revoked) {
        await _dropTrack(trackId);
      }

      await db.writeValue(pullCursorKey, result.serverTime.toIso8601String());
    });

    for (final n in notices) {
      _activity.add(n);
    }
  }

  /// The server holds the consent after a reinstall or on a new device. Take
  /// it unless this device has a choice that has not been pushed yet.
  Future<void> _adoptServerConsent(List<Map<String, dynamic>> profiles) async {
    for (final p in profiles) {
      final server = p['in_rankings'];
      if (p['id'] != me || server is! bool) continue;
      final pending =
          await (db.select(db.outbox)..where(
                (o) =>
                    o.kind.equals(OutboxKind.profile.name) &
                    o.entityId.equals(me),
              ))
              .getSingleOrNull();
      final local = await TrackRepository.readInRankings(db);
      if (local == null || pending == null) {
        await db.writeValue(TrackRepository.inRankingsKey, server.toString());
      }
    }
  }

  /// Takes the server's list of blocked people, except where a change made on
  /// this device has not arrived there yet. Returns who is blocked.
  Future<Set<String>> _adoptBlocks(List<Map<String, dynamic>> server) async {
    final pending = {
      for (final o in await (db.select(
        db.outbox,
      )..where((o) => o.kind.equals(OutboxKind.block.name))).get())
        o.entityId,
    };
    await (db.delete(db.blocks)..where((b) => b.userId.isNotIn(pending))).go();
    for (final p in server) {
      final id = p['id'] as String;
      if (pending.contains(id)) continue;
      await db
          .into(db.blocks)
          .insert(
            BlocksCompanion.insert(
              userId: id,
              name:
                  p['display_name'] as String? ??
                  p['username'] as String? ??
                  'Someone',
            ),
          );
    }
    return {for (final b in await db.select(db.blocks).get()) b.userId};
  }

  /// Removes a track the user can no longer see. Their own tracks are kept.
  Future<void> _dropTrack(String trackId) async {
    final track = await (db.select(
      db.tracks,
    )..where((t) => t.id.equals(trackId))).getSingleOrNull();
    if (track != null && track.ownerId == me) return;
    final myMembership =
        await (db.select(db.members)
              ..where((m) => m.trackId.equals(trackId) & m.userId.equals(me)))
            .getSingleOrNull();
    // A re-follow that has not been pushed yet must survive.
    if (myMembership != null &&
        myMembership.dirty &&
        myMembership.deletedAt == null) {
      return;
    }
    await (db.delete(db.entries)..where((e) => e.trackId.equals(trackId))).go();
    await (db.delete(db.members)..where((m) => m.trackId.equals(trackId))).go();
    await (db.delete(db.tracks)..where((t) => t.id.equals(trackId))).go();
  }

  void dispose() {
    _debounce?.cancel();
    _status.close();
    _activity.close();
  }
}
