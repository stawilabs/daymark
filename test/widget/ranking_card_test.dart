import 'dart:convert';

import 'package:daymark/app/providers.dart';
import 'package:daymark/data/database.dart';
import 'package:daymark/data/track_repository.dart';
import 'package:daymark/domain/track_types.dart';
import 'package:daymark/features/rankings/ranking_card.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fake_remote.dart';

Map<String, dynamic> scope(
  String? name,
  int n, {
  double? me,
  int? rank,
  double? top,
  double? median,
  double? below,
}) => {
  'name': name,
  'participants': n,
  'my_value': me,
  'my_rank': rank,
  'top_value': top,
  'median': median,
  'below_share': below,
};

void main() {
  late AppDatabase db;
  late FakeRemote remote;
  late Track track;
  late Activity activity;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    remote = FakeRemote(me: 'john');
    final repo = TrackRepository(db, 'john', remote: remote);
    await db
        .into(db.activities)
        .insert(
          ActivitiesCompanion.insert(
            id: 'a-run',
            name: 'Running',
            nameKey: 'running',
            valueType: 'number',
            unit: const Value('km'),
            aggregations: 'sum,average',
            createdAt: DateTime.utc(2026, 12, 1),
          ),
        );
    activity = await (db.select(db.activities)).getSingle();
    track = await repo.createTrack(
      name: 'Jog',
      valueType: ValueType.number,
      unit: 'km',
      frequency: Frequency.weekly,
      visibility: TrackVisibility.personal,
      aggregation: Aggregation.sum,
      activityId: 'a-run',
    );
  });

  Future<void> pump(WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          remoteApiProvider.overrideWithValue(remote),
        ],
        child: MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: RankingCard(
                track: track,
                activity: activity,
                aggregation: Aggregation.sum,
              ),
            ),
          ),
        ),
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

  Map<String, dynamic> ranking({
    Map<String, dynamic>? world,
    Map<String, dynamic>? town,
    String better = 'high',
  }) => {
    'period_start': '2026-12-14',
    'period_end': '2026-12-21',
    'aggregation': 'sum',
    'better': better,
    'world': world,
    'country': null,
    'town': town,
  };

  testWidgets('normal row shows rank, top and median', (tester) async {
    remote.rankingResult = ranking(
      world: scope(
        'World',
        340,
        me: 420,
        rank: 12,
        top: 1150,
        median: 210,
        below: 0.9,
      ),
    );
    await pump(tester);
    expect(
      find.text('You 420 · #12 of 340 · top 1,150 · median 210'),
      findsOneWidget,
    );
    expect(
      find.text('Rankings are anonymous. Turn off in track settings.'),
      findsOneWidget,
    );
  });

  testWidgets('hidden top is left out', (tester) async {
    remote.rankingResult = ranking(
      world: scope('World', 30, me: 420, rank: 12, median: 210),
    );
    await pump(tester);
    expect(find.text('You 420 · #12 of 30 · median 210'), findsOneWidget);
  });

  testWidgets('a small town is not shown as figures', (tester) async {
    remote.rankingResult = ranking(
      world: scope('World', 340, me: 420, rank: 12, median: 210),
      town: scope('Nairobi', 3),
    );
    await pump(tester);
    expect(find.text('Not enough people in Nairobi yet'), findsOneWidget);
  });

  testWidgets('better none shows the share below you', (tester) async {
    remote.rankingResult = ranking(
      better: 'none',
      world: scope('World', 340, me: 6.1, median: 5.8, below: 0.6),
    );
    await pump(tester);
    expect(
      find.text('You 6.1 · median 5.8 · 60% are below you'),
      findsOneWidget,
    );
  });

  testWidgets('no value this period', (tester) async {
    remote.rankingResult = ranking(world: scope('World', 340, median: 210));
    await pump(tester);
    expect(find.text('No entries this week · median 210'), findsOneWidget);
  });

  testWidgets('offline shows the cache with its time', (tester) async {
    await db.writeValue(
      'ranking:a-run:week:sum',
      jsonEncode({
        'fetched_at': DateTime(2026, 12, 16, 14, 5).toIso8601String(),
        'data': ranking(
          world: scope('World', 340, me: 420, rank: 12, median: 210),
        ),
      }),
    );
    remote.offline = true;
    await pump(tester);
    expect(find.textContaining('#12 of 340'), findsOneWidget);
    expect(find.text('As of 14:05'), findsOneWidget);
  });

  testWidgets('offline without a cache says so, no snackbar', (tester) async {
    remote.offline = true;
    await pump(tester);
    expect(find.text('Rankings need a connection'), findsOneWidget);
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('a successful fetch is cached under the key', (tester) async {
    remote.rankingResult = ranking(
      world: scope('World', 340, me: 420, rank: 12, median: 210),
    );
    await pump(tester);
    expect(await db.readValue('ranking:a-run:week:sum'), isNotNull);
  });
}
