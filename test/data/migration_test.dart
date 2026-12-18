import 'package:daymark/data/database.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('upgrading from v1 adds activities and the new columns', () async {
    final db = AppDatabase(
      NativeDatabase.memory(
        setup: (raw) {
          raw.execute('''
            CREATE TABLE tracks (
              id TEXT NOT NULL PRIMARY KEY, owner_id TEXT NOT NULL,
              name TEXT NOT NULL, description TEXT NOT NULL DEFAULT '',
              value_type TEXT NOT NULL, unit TEXT NOT NULL DEFAULT '',
              frequency TEXT NOT NULL, visibility TEXT NOT NULL,
              aggregation TEXT NOT NULL, version INTEGER NOT NULL DEFAULT 1,
              created_at TEXT NOT NULL, updated_at TEXT NOT NULL,
              deleted_at TEXT NULL, dirty INTEGER NOT NULL DEFAULT 0)''');
          raw.execute('''
            CREATE TABLE entries (
              id TEXT NOT NULL PRIMARY KEY, track_id TEXT NOT NULL,
              recorded_by TEXT NOT NULL, value REAL NOT NULL, note TEXT NULL,
              recorded_at TEXT NOT NULL, revision INTEGER NOT NULL DEFAULT 1,
              created_at TEXT NOT NULL, updated_at TEXT NOT NULL,
              deleted_at TEXT NULL, dirty INTEGER NOT NULL DEFAULT 0)''');
          raw.execute(
            'CREATE TABLE key_values (key TEXT NOT NULL PRIMARY KEY,'
            ' value TEXT NOT NULL)',
          );
          raw.execute(
            "INSERT INTO key_values VALUES ('pull_cursor','2026-12-10T00:00:00.000Z'),"
            " ('profile_synced_at','2026-12-10T00:00:00.000Z'),"
            " ('in_rankings','false')",
          );
          raw.execute(
            "INSERT INTO tracks (id, owner_id, name, value_type, frequency,"
            " visibility, aggregation, created_at, updated_at) VALUES"
            " ('t1','u','Run','number','daily','personal','sum','2026-01-01T00:00:00.000Z','2026-01-01T00:00:00.000Z')",
          );
          raw.execute('PRAGMA user_version = 1');
        },
      ),
    );
    addTearDown(db.close);

    final track = await db.select(db.tracks).getSingle();
    expect(track.inRankings, isTrue);
    expect(track.activityId, isNull);
    // The Daymark service knows neither this cursor nor this profile yet.
    expect(await db.readValue('pull_cursor'), isNull);
    expect(await db.readValue('profile_synced_at'), isNull);
    expect(await db.readValue('in_rankings'), 'false');

    await db
        .into(db.activities)
        .insert(
          ActivitiesCompanion.insert(
            id: 'a1',
            name: 'Running',
            nameKey: 'running',
            valueType: 'number',
            aggregations: 'sum,max',
            createdAt: DateTime(2026),
          ),
        );
    expect(await db.select(db.activities).get(), hasLength(1));
    expect(await db.select(db.blocks).get(), isEmpty);
  });

  test('another account never sees data left on the device', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    await db.claim('ann');
    await db.writeValue('in_rankings', 'false');

    await db.claim('ann');
    expect(await db.readValue('in_rankings'), 'false');
    await db.claim('bob');
    expect(await db.readValue('in_rankings'), isNull);
    await db.claim('ann');
    expect(await db.readValue('in_rankings'), isNull);
  });

  test(
    'claiming a database from before accounts were recorded keeps it',
    () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      await db.writeValue('in_rankings', 'false');
      await db.claim('ann');
      expect(await db.readValue('in_rankings'), 'false');
    },
  );
}
