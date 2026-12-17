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

/// An observation of a track.
class Entries extends Table {
  TextColumn get id => text()();
  TextColumn get trackId => text()();
  TextColumn get recordedBy => text()();
  RealColumn get value => real()();
  TextColumn get note => text().nullable()();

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
  tables: [Profiles, Tracks, Entries, Members, Invitations, Outbox, KeyValues],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor]) : super(executor ?? _open());

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      await m.createAll();
      await customStatement(
        'CREATE INDEX entries_track_time ON entries (track_id, recorded_at)',
      );
      await customStatement('CREATE INDEX members_user ON members (user_id)');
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

  /// Removes everything; used when the user signs out.
  Future<void> wipe() => transaction(() async {
    for (final table in allTables) {
      await delete(table).go();
    }
  });
}
