// Renders Play Store screenshots from the real app with sample data.
// Not part of CI (lives outside test/). Regenerate with:
//   flutter test test_store/screenshots_test.dart --update-goldens
// Output: test_store/screenshots/*.png (1080x1920).
import 'dart:io';
import 'dart:math';

import 'package:daymark/app/app.dart';
import 'package:daymark/app/providers.dart';
import 'package:daymark/app/router.dart';
import 'package:daymark/data/database.dart';
import 'package:daymark/data/track_repository.dart';
import 'package:daymark/domain/track_types.dart';
import 'package:daymark/sync/remote_api.dart';
import 'package:daymark/sync/sync_engine.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../test/support/fake_remote.dart';

class _SignedIn extends SessionController {
  @override
  Future<Session?> build() async => const Session('john');
}

Future<void> _loadFonts() async {
  final root = Platform.environment['FLUTTER_ROOT'] ?? '/home/j/code/flutter';
  final dir = '$root/bin/cache/artifacts/material_fonts';
  Future<ByteData> bytes(String f) async =>
      ByteData.sublistView(await File('$dir/$f').readAsBytes());
  final roboto = FontLoader('Roboto');
  for (final w in ['Regular', 'Medium', 'Bold', 'Light', 'Black']) {
    roboto.addFont(bytes('Roboto-$w.ttf'));
  }
  await roboto.load();
  final icons = FontLoader('MaterialIcons')
    ..addFont(bytes('MaterialIcons-Regular.otf'));
  await icons.load();
}

void main() {
  setUpAll(_loadFonts);

  testWidgets('store screenshots', (tester) async {
    tester.view.physicalSize = const Size(1080, 1920);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);

    final db = AppDatabase(NativeDatabase.memory());
    final remote = FakeRemote(me: 'john')
      ..rankingResult = {
        'period_start': '2026-12-14',
        'period_end': '2026-12-21',
        'aggregation': 'sum',
        'better': 'higher',
        'world': {
          'name': 'World',
          'participants': 340,
          'my_value': 0,
          'my_rank': 12,
          'top_value': 42,
          'median': 11,
          'below_share': 0.95,
        },
        'country': {
          'name': 'Kenya',
          'participants': 58,
          'my_value': 0,
          'my_rank': 4,
          'top_value': 36,
          'median': 12,
          'below_share': 0.95,
        },
        'town': {
          'name': 'Nairobi',
          'participants': 24,
          'my_value': 0,
          'my_rank': 2,
          'top_value': 0,
          'median': 0,
          'below_share': 0.95,
        },
      };
    final repo = TrackRepository(db, 'john');
    final rnd = Random(7);
    final today = DateTime.now();
    DateTime day(int ago, [int hour = 8]) =>
        DateTime(today.year, today.month, today.day - ago, hour);

    await tester.runAsync(() async {
      await db
          .into(db.activities)
          .insert(
            ActivitiesCompanion.insert(
              id: 'a-run',
              name: 'Running',
              nameKey: 'running',
              valueType: 'number',
              unit: const Value('km'),
              aggregations: 'sum,average,max',
              createdAt: DateTime.utc(2026, 12, 1),
            ),
          );
      final running = await repo.createTrack(
        name: 'Morning run',
        description: 'Easy pace, before work',
        valueType: ValueType.number,
        unit: 'km',
        frequency: Frequency.daily,
        visibility: TrackVisibility.shared,
        aggregation: Aggregation.sum,
        activityId: 'a-run',
      );
      for (var i = 45; i >= 0; i--) {
        if (i > 9 && rnd.nextInt(4) == 0)
          continue; // a few rest days, then a streak
        final km =
            4 + i.isEven.hashCode % 2 + rnd.nextDouble() * 3 + (45 - i) / 15;
        await repo.recordEntry(
          trackId: running.id,
          value: double.parse(km.toStringAsFixed(1)),
          recordedAt: day(i, 6),
        );
      }

      final pushups = await repo.createTrack(
        name: 'Push-ups',
        valueType: ValueType.number,
        unit: 'reps',
        frequency: Frequency.daily,
        visibility: TrackVisibility.personal,
        aggregation: Aggregation.sum,
      );
      for (var i = 20; i >= 0; i--) {
        for (final h in [7, 19]) {
          await repo.recordEntry(
            trackId: pushups.id,
            value: (20 + rnd.nextInt(16)).toDouble(),
            recordedAt: day(i, h),
          );
        }
      }

      final savings = await repo.createTrack(
        name: 'Savings',
        description: 'Towards a new laptop',
        valueType: ValueType.number,
        unit: 'KES',
        frequency: Frequency.monthly,
        visibility: TrackVisibility.personal,
        aggregation: Aggregation.sum,
      );
      for (var i = 150; i >= 0; i -= 7) {
        await repo.recordEntry(
          trackId: savings.id,
          value: (1500 + rnd.nextInt(8) * 250).toDouble(),
          recordedAt: day(i, 18),
        );
      }

      final water = await repo.createTrack(
        name: 'Water',
        valueType: ValueType.number,
        unit: 'L',
        frequency: Frequency.daily,
        visibility: TrackVisibility.personal,
        aggregation: Aggregation.sum,
      );
      for (var i = 12; i >= 0; i--) {
        await repo.recordEntry(
          trackId: water.id,
          value: double.parse((1.6 + rnd.nextDouble()).toStringAsFixed(1)),
          recordedAt: day(i, 12),
        );
      }

      // Someone else's public track to follow.
      await remote.upsertProfile({
        'id': 'amina',
        'username': 'amina',
        'display_name': 'Amina W.',
        'avatar_url': null,
      });
      remote.serverTrack('t-amina', 'amina');
      for (final (id, owner, who, name, unit, low, high) in [
        ('t-pages', 'grace', 'Grace O.', 'Reading', 'pages', 12, 40),
        (
          't-steps',
          'team',
          'Riverside Walkers',
          'Steps together',
          'steps',
          8000,
          14000,
        ),
      ]) {
        await remote.upsertProfile({
          'id': owner,
          'username': owner,
          'display_name': who,
          'avatar_url': null,
        });
        remote.serverTrack(id, owner);
        remote.tracks[id]!.addAll({'name': name, 'unit': unit});
        for (var i = 20; i >= 0; i--) {
          remote.serverEntry(
            '$id$i',
            id,
            owner,
            (low + rnd.nextInt(high - low)).toDouble(),
            recordedAt: day(i, 7),
          );
        }
        await remote.follow(id);
      }
      remote.discoverResults = [
        for (final (who, name, about, unit, followers) in [
          (
            'Coach Daniel',
            'Couch to 5K',
            'Three runs a week, all welcome',
            'km',
            214,
          ),
          (
            'Mary W.',
            'Milk from the farm',
            'Four cows, morning and evening',
            'L',
            37,
          ),
          ('Kibera Readers', 'Pages read', 'Our book club total', 'pages', 86),
          ('Sam K.', 'Cycling to work', '', 'km', 19),
        ])
          DiscoveredTrack(
            id: name,
            ownerId: who,
            ownerName: who,
            name: name,
            description: about,
            valueType: ValueType.number,
            unit: unit,
            frequency: Frequency.daily,
            aggregation: Aggregation.sum,
            followerCount: followers,
            lastEntryAt: day(0, 7),
          ),
      ];
      for (var i = 20; i >= 0; i--) {
        remote.serverEntry(
          'a$i',
          't-amina',
          'amina',
          double.parse((5 + rnd.nextDouble() * 6).toStringAsFixed(1)),
          recordedAt: day(i, 7),
        );
      }
      await remote.follow('t-amina');
    });

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          missingConfigProvider.overrideWithValue(const []),
          databaseProvider.overrideWithValue(db),
          remoteApiProvider.overrideWithValue(remote),
          sessionProvider.overrideWith(_SignedIn.new),
          syncEngineProvider.overrideWith((ref) {
            final engine = SyncEngine(
              db: db,
              remote: ref.watch(remoteApiProvider),
              me: ref.watch(meProvider),
              loadProfile: () async => const Person(
                id: 'john',
                username: 'john',
                displayName: 'John Mwangi',
                avatarUrl: null,
              ),
            );
            ref.onDispose(engine.dispose);
            return engine;
          }),
        ],
        child: const DaymarkApp(),
      ),
    );
    await tester.pumpAndSettle();
    final container = ProviderScope.containerOf(
      tester.element(find.byType(DaymarkApp)),
    );
    await container.read(syncEngineProvider).sync();
    await tester.pumpAndSettle();

    // People on the run, and a ranking that matches what was recorded.
    final run = (await db.select(db.tracks).get()).firstWhere(
      (t) => t.name == 'Morning run',
    );
    for (final id in ['amina', 'grace', 'team']) {
      await remote.addMember({
        'track_id': run.id,
        'user_id': id,
        'role': 'follower',
      });
    }
    final monday = day(today.weekday - 1, 0);
    final week = (await db.select(db.entries).get())
        .where((e) => e.trackId == run.id && !e.recordedAt.isBefore(monday))
        .fold(0.0, (sum, e) => sum + e.value);
    final mine = double.parse(week.toStringAsFixed(1));
    for (final (scope, top, median) in [
      ('world', 1.9, 0.5),
      ('country', 1.6, 0.6),
      ('town', 1.2, 0.6),
    ]) {
      (remote.rankingResult[scope]! as Map).addAll(<String, Object>{
        'my_value': mine,
        'top_value': (mine * top).roundToDouble(),
        'median': (mine * median).roundToDouble(),
      });
    }
    await container.read(syncEngineProvider).sync();
    await tester.pumpAndSettle();

    Future<void> shot(String name) => expectLater(
      find.byType(DaymarkApp),
      matchesGoldenFile('screenshots/$name.png'),
    );

    await shot('1-home');

    await tester.tap(find.text('Morning run').first);
    await tester.pumpAndSettle();
    await shot('2-track');

    await tester.tap(find.text('Week'));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -470));
    await tester.pumpAndSettle();
    await shot('4-rankings');
    await tester.pageBack();
    await tester.pumpAndSettle();

    await tester.tap(find.text('Following').last);
    await tester.pumpAndSettle();
    await shot('3-following');
    await tester.tap(find.text('Discover'));
    await tester.pumpAndSettle();
    await shot('5-discover');

    await tester.pumpWidget(const SizedBox());
    final closing = db.close();
    await tester.pump(const Duration(seconds: 1));
    await closing;
  });
}
