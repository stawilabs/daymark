import 'dart:convert';

import 'package:daymark/app/providers.dart';
import 'package:daymark/data/database.dart';
import 'package:daymark/data/track_repository.dart';
import 'package:daymark/domain/track_types.dart';
import 'package:daymark/features/profile/places_screen.dart';
import 'package:daymark/features/profile/profile_screen.dart';
import 'package:daymark/features/tracks/track_detail_screen.dart';
import 'package:daymark/location/geo_fix.dart';
import 'package:daymark/location/location_capture.dart';
import 'package:daymark/location/place.dart';
import 'package:daymark/sync/sync_engine.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fake_remote.dart';

class _Source implements LocationSource {
  bool grant = true;
  int requests = 0;
  @override
  Future<bool> hasPermission() async => grant;
  @override
  Future<bool> requestPermission() async {
    requests++;
    return grant;
  }

  @override
  Future<GeoFix?> lastKnown() async => null;
  @override
  Future<GeoFix?> current(Duration timeout) async => null;
}

class _Resolver implements PlaceResolver {
  @override
  Future<Place?> resolve(double lat, double lng) async => null;
}

void main() {
  late AppDatabase db;
  late FakeRemote remote;
  late TrackRepository repo;
  late _Source source;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    remote = FakeRemote(me: 'john')..offline = true;
    repo = TrackRepository(db, 'john', remote: remote);
    source = _Source();
  });

  Future<void> pump(WidgetTester tester, Widget home) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          remoteApiProvider.overrideWithValue(remote),
          meProvider.overrideWithValue('john'),
          syncEngineProvider.overrideWith((ref) {
            final engine = SyncEngine(
              db: db,
              remote: remote,
              me: 'john',
              loadProfile: () async => const Person(
                id: 'john',
                username: 'john',
                displayName: 'John',
                avatarUrl: null,
              ),
            );
            ref.onDispose(engine.dispose);
            return engine;
          }),
          locationCaptureProvider.overrideWith(
            (ref) => LocationCapture(
              db: db,
              repo: ref.watch(repositoryProvider),
              source: source,
              resolver: _Resolver(),
            ),
          ),
        ],
        child: MaterialApp(home: home),
      ),
    );
    await tester.pumpAndSettle();
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox());
      final closing = db.close();
      await tester.pump(const Duration(seconds: 1));
      await closing;
    });
  }

  Future<Track> pushups({bool shared = false}) => repo.createTrack(
    name: 'Push-ups',
    valueType: ValueType.number,
    unit: 'reps',
    frequency: Frequency.daily,
    visibility: shared ? TrackVisibility.shared : TrackVisibility.personal,
    aggregation: Aggregation.sum,
  );

  Future<void> place(Entry e, String town, String country) =>
      (db.update(db.entries)..where((x) => x.id.equals(e.id))).write(
        EntriesCompanion(placeTown: Value(town), placeCountry: Value(country)),
      );

  testWidgets('moving between towns shows the travel line', (tester) async {
    final t = await pushups();
    final a = await repo.recordEntry(
      trackId: t.id,
      value: 40,
      recordedAt: DateTime(2026, 12, 14, 7, 10),
    );
    final b = await repo.recordEntry(
      trackId: t.id,
      value: 30,
      recordedAt: DateTime(2026, 12, 14, 18, 0),
    );
    final c = await repo.recordEntry(
      trackId: t.id,
      value: 20,
      recordedAt: DateTime(2026, 12, 15, 8, 0),
    );
    await place(a, 'Nairobi', 'KE');
    await place(b, 'Nairobi', 'KE');
    await place(c, 'Nakuru', 'KE');
    await pump(tester, const PlacesScreen());
    expect(find.text('Nairobi → Nakuru'), findsOneWidget);
    expect(find.text('Nairobi, KE · Push-ups 40 · 07:10'), findsOneWidget);
  });

  testWidgets('empty state', (tester) async {
    await pump(tester, const PlacesScreen());
    expect(
      find.text('Entries you record with location on will appear here.'),
      findsOneWidget,
    );
  });

  testWidgets('turning off rankings queues in_rankings false', (tester) async {
    await repo.saveOwnProfile(
      const Person(
        id: 'john',
        username: 'john',
        displayName: 'John',
        avatarUrl: null,
      ),
    );
    await pump(tester, const ProfileScreen());
    final sw = find.widgetWithText(
      SwitchListTile,
      'Include me in anonymous rankings',
    );
    await tester.scrollUntilVisible(sw, 200);
    await tester.tap(sw);
    await tester.pumpAndSettle();
    final op = (await db.select(db.outbox).get()).singleWhere(
      (o) => o.kind == OutboxKind.profile.name,
    );
    expect(jsonDecode(op.payload)['in_rankings'], false);
    expect(await db.readValue('in_rankings'), 'false');

    // A later full profile save keeps the flag.
    await repo.saveOwnProfile(
      const Person(
        id: 'john',
        username: 'john',
        displayName: 'Johnny',
        avatarUrl: null,
      ),
    );
    final again = (await db.select(db.outbox).get()).singleWhere(
      (o) => o.kind == OutboxKind.profile.name,
    );
    expect(jsonDecode(again.payload)['in_rankings'], false);
  });

  testWidgets('location switch only turns on when permission is granted', (
    tester,
  ) async {
    source.grant = false;
    await pump(tester, const ProfileScreen());
    final sw = find.widgetWithText(
      SwitchListTile,
      'Save location with entries',
    );
    await tester.scrollUntilVisible(sw, 200);
    await tester.tap(sw);
    await tester.pumpAndSettle();
    expect(source.requests, 1);
    expect(await db.readValue(LocationCapture.settingKey), 'off');
    expect(tester.widget<SwitchListTile>(sw).value, false);
    expect(find.byType(SnackBar), findsNothing);

    source.grant = true;
    await tester.tap(sw);
    await tester.pumpAndSettle();
    expect(await db.readValue(LocationCapture.settingKey), 'on');
    expect(tester.widget<SwitchListTile>(sw).value, true);
  });

  testWidgets('another member entry shows no town; mine does', (tester) async {
    final t = await pushups(shared: true);
    final mine = await repo.recordEntry(trackId: t.id, value: 11);
    await place(mine, 'Nairobi', 'KE');
    await db
        .into(db.entries)
        .insert(
          EntriesCompanion.insert(
            id: 'e-amy',
            trackId: t.id,
            recordedBy: 'amy',
            value: 22,
            recordedAt: DateTime.now(),
            createdAt: DateTime.now(),
            updatedAt: DateTime.now(),
            placeTown: const Value('Nakuru'),
            placeCountry: const Value('KE'),
          ),
        );
    await pump(tester, TrackDetailScreen(trackId: t.id));
    await tester.scrollUntilVisible(find.text('11 reps'), 200);
    expect(find.textContaining('Nairobi'), findsOneWidget);
    expect(find.textContaining('Nakuru'), findsNothing);
  });

  group('rankings card on track detail', () {
    Future<Track> linked() async {
      await db
          .into(db.activities)
          .insert(
            ActivitiesCompanion.insert(
              id: 'a-run',
              name: 'Running',
              nameKey: 'running',
              valueType: 'number',
              unit: const Value('reps'),
              aggregations: 'sum,average',
              createdAt: DateTime.utc(2026, 12, 1),
            ),
          );
      return repo.createTrack(
        name: 'Jog',
        valueType: ValueType.number,
        unit: 'reps',
        frequency: Frequency.weekly,
        visibility: TrackVisibility.shared,
        aggregation: Aggregation.sum,
        activityId: 'a-run',
      );
    }

    testWidgets('shown to the owner, refetches on chip switch', (tester) async {
      final t = await linked();
      remote.rankingResult = const {'scopes': []};
      await pump(tester, TrackDetailScreen(trackId: t.id));
      expect(find.text('Rankings'), findsOneWidget);
      expect(remote.rankingCalls, ['week:sum']);
      await tester.tap(find.text('Month'));
      await tester.pumpAndSettle();
      expect(remote.rankingCalls, ['week:sum', 'month:sum']);
    });

    testWidgets('not shown on a track I only follow', (tester) async {
      final t = await linked();
      await (db.update(db.members)..where((m) => m.userId.equals('john')))
          .write(const MembersCompanion(role: Value(MemberRole.follower)));
      await pump(tester, TrackDetailScreen(trackId: t.id));
      expect(find.text('Rankings'), findsNothing);
      expect(remote.rankingCalls, isEmpty);
    });
  });
}
