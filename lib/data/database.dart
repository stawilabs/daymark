import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

import '../domain/track_types.dart';

part 'database.g.dart';

/// Read model of Antinvestor profiles for everyone the user shares tracks with.
@DataClassName('Person')
class Profiles extends Table {
  TextColumn get id => text()();
  TextColumn get username => text().nullable()();
  TextColumn get displayName => text().nullable()();
  TextColumn get avatarUrl => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

/// The definition of what is being measured.
class Tracks extends Table {
  TextColumn get id => text()();
  TextColumn get ownerId => text()();
  TextColumn get name => text()();
  TextColumn get description => text().withDefault(const Constant(''))();
  TextColumn get valueType => textEnum<ValueType>()();
  TextColumn get unit => text().withDefault(const Constant(''))();
  TextColumn get frequency => textEnum<Frequency>()();
  TextColumn get visibility => textEnum<TrackVisibility>()();
  TextColumn get aggregation => textEnum<Aggregation>()();

  /// The shared activity this track counts towards, if any.
  TextColumn get activityId => text().nullable()();

  /// Whether the track takes part in rankings.
  BoolColumn get inRankings => boolean().withDefault(const Constant(true))();

  /// Bumped on every local edit; the server keeps the highest version.
  IntColumn get version => integer().withDefault(const Constant(1))();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
  DateTimeColumn get deletedAt => dateTime().nullable()();

  /// True while a local change has not been acknowledged by the server.
  BoolColumn get dirty => boolean().withDefault(const Constant(false))();

  @override
  Set<Column> get primaryKey => {id};
}

/// The shared vocabulary of what people measure, curated or community made.
@DataClassName('Activity')
class Activities extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get nameKey => text()();
  TextColumn get valueType => text()();
  TextColumn get unit => text().withDefault(const Constant(''))();

  /// Comma-joined aggregation codes allowed for rankings.
  TextColumn get aggregations => text()();
  TextColumn get better => text().withDefault(const Constant('higher'))();

  /// `curated` or `community`.
  TextColumn get status => text().withDefault(const Constant('community'))();
  TextColumn get mergedInto => text().nullable()();
  DateTimeColumn get createdAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

/// An observation of a track.
class Entries extends Table {
  TextColumn get id => text()();
  TextColumn get trackId => text()();
  TextColumn get recordedBy => text()();
  RealColumn get value => real()();
  TextColumn get note => text().nullable()();

  /// Where the entry was recorded, when the person allowed location.
  TextColumn get placeTown => text().nullable()();
  TextColumn get placeCountry => text().nullable()();

  /// When the measurement happened, not when it synchronised.
  DateTimeColumn get recordedAt => dateTime()();

  /// Bumped on every correction; the server keeps the highest revision.
  IntColumn get revision => integer().withDefault(const Constant(1))();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
  DateTimeColumn get deletedAt => dateTime().nullable()();
  BoolColumn get dirty => boolean().withDefault(const Constant(false))();

  @override
  Set<Column> get primaryKey => {id};
}

/// Subscriptions: who owns, contributes to, or follows a track.
class Members extends Table {
  TextColumn get trackId => text()();
  TextColumn get userId => text()();
  TextColumn get role => textEnum<MemberRole>()();
  BoolColumn get notificationEnabled =>
      boolean().withDefault(const Constant(true))();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get deletedAt => dateTime().nullable()();
  BoolColumn get dirty => boolean().withDefault(const Constant(false))();

  @override
  Set<Column> get primaryKey => {trackId, userId};
}

/// Share links created by the owner.
class Invitations extends Table {
  TextColumn get id => text()();
  TextColumn get trackId => text()();
  TextColumn get inviteCode => text().unique()();
  TextColumn get role => textEnum<MemberRole>()();
  DateTimeColumn get expiresAt => dateTime().nullable()();
  DateTimeColumn get createdAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

/// People the user has blocked. Their names are kept because nothing else
/// about them is.
@DataClassName('BlockedPerson')
class Blocks extends Table {
  TextColumn get userId => text()();
  TextColumn get name => text()();

  @override
  Set<Column> get primaryKey => {userId};
}

/// Outbound changes waiting to reach the server. One row per entity:
/// a newer change to the same entity replaces the pending one, because
/// every payload is a full snapshot.
@DataClassName('PendingChange')
class Outbox extends Table {
  TextColumn get kind => text()();
  TextColumn get entityId => text()();
  TextColumn get payload => text()();

  /// Changes on every replace, so a push only clears the exact change it sent.
  TextColumn get token => text()();
  DateTimeColumn get enqueuedAt => dateTime()();
  IntColumn get attempts => integer().withDefault(const Constant(0))();
  DateTimeColumn get nextAttemptAt => dateTime()();

  /// Set when the server rejected the change for good.
  TextColumn get failedReason => text().nullable()();

  @override
  Set<Column> get primaryKey => {kind, entityId};
}

class KeyValues extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();

  @override
  Set<Column> get primaryKey => {key};
}

@DriftDatabase(
  tables: [
    Profiles,
    Tracks,
    Entries,
    Members,
    Invitations,
    Outbox,
    KeyValues,
    Activities,
    Blocks,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor]) : super(executor ?? _open());

  @override
  int get schemaVersion => 4;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      await m.createAll();
      await customStatement(
        'CREATE INDEX entries_track_time ON entries (track_id, recorded_at)',
      );
      await customStatement('CREATE INDEX members_user ON members (user_id)');
    },
    onUpgrade: (m, from, to) async {
      if (from < 2) {
        await m.createTable(activities);
        await m.addColumn(tracks, tracks.activityId);
        await m.addColumn(tracks, tracks.inRankings);
        await m.addColumn(entries, entries.placeTown);
        await m.addColumn(entries, entries.placeCountry);
      }
      if (from < 3) {
        // v2 added activities, which arrive by pull only. v3 moved to the
        // Daymark service, whose clock and profile mirror are its own. Start
        // both from scratch; pending changes stay queued and go there.
        await (delete(keyValues)..where(
              (k) => k.key.isIn(const ['pull_cursor', 'profile_synced_at']),
            ))
            .go();
      }
      if (from < 4) await m.createTable(blocks);
    },
  );

  static QueryExecutor _open() => driftDatabase(
    name: 'daymark',
    native: const DriftNativeOptions(shareAcrossIsolates: true),
  );

  Future<String?> readValue(String key) async => (await (select(
    keyValues,
  )..where((k) => k.key.equals(key))).getSingleOrNull())?.value;

  Future<void> writeValue(String key, String value) => into(
    keyValues,
  ).insertOnConflictUpdate(KeyValuesCompanion.insert(key: key, value: value));

  Stream<String?> watchValue(String key) => (select(
    keyValues,
  )..where((k) => k.key.equals(key))).watchSingleOrNull().map((r) => r?.value);

  static const _accountKey = 'account_id';

  /// Makes [profileId] the owner of this database. Data left by another
  /// account, whose session ended without signing out, is removed first.
  Future<void> claim(String profileId) => transaction(() async {
    final owner = await readValue(_accountKey);
    if (owner == profileId) return;
    if (owner != null) await wipe();
    await writeValue(_accountKey, profileId);
  });

  /// Removes everything; used when the user signs out.
  Future<void> wipe() => transaction(() async {
    for (final table in allTables) {
      await delete(table).go();
    }
  });
}
