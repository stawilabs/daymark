import 'dart:async';
import 'dart:convert';

import 'package:daymark/app/providers.dart';
import 'package:daymark/data/database.dart';
import 'package:daymark/data/track_repository.dart';
import 'package:daymark/domain/track_types.dart';
import 'package:daymark/features/tracks/track_editor_screen.dart';
import 'package:daymark/sync/remote_api.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../support/fake_remote.dart';

void main() {
  late AppDatabase db;
  late FakeRemote remote;
  late TrackRepository repo;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    remote = FakeRemote(me: 'john');
    repo = TrackRepository(db, 'john', remote: remote);
    Future<void> seed(
      String id,
      String name,
      String key,
      String unit,
      String aggs,
      String status,
    ) => db
        .into(db.activities)
        .insert(
          ActivitiesCompanion.insert(
            id: id,
            name: name,
            nameKey: key,
            valueType: 'number',
            unit: Value(unit),
            aggregations: aggs,
            status: Value(status),
            createdAt: DateTime.utc(2026, 12, 1),
          ),
        );
    await seed(
      'a-run',
      'Running',
      'running',
      'km',
      'sum,average,max',
      'curated',
    );
    await seed('a-push', 'Push-ups', 'pushups', 'reps', 'sum,max', 'community');
  });

  Future<void> pumpEditor(WidgetTester tester, {String? trackId}) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox());
      final closing = db.close();
      await tester.pump(const Duration(seconds: 1));
      await closing;
    });
    final router = GoRouter(
      initialLocation: '/',
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) =>
              trackId == null ? const TrackEditorScreen() : const Text('home'),
        ),
        GoRoute(
          path: '/edit',
          builder: (_, _) => TrackEditorScreen(trackId: trackId),
        ),
        GoRoute(
          path: '/track/:id',
          builder: (_, s) => Text('opened ${s.pathParameters['id']}'),
        ),
      ],
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          remoteApiProvider.overrideWithValue(remote),
          repositoryProvider.overrideWithValue(repo),
        ],
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();
    if (trackId != null) {
      unawaited(router.push('/edit'));
      await tester.pumpAndSettle();
    }
  }

  Future<void> openPicker(WidgetTester tester) async {
    await tester.tap(find.text('None (personal)'));
    await tester.pumpAndSettle();
  }

  Future<void> pickRunning(WidgetTester tester) async {
    await openPicker(tester);
    await tester.tap(find.text('Running'));
    await tester.pumpAndSettle();
  }

  testWidgets('a near-miss name offers the existing activity', (tester) async {
    await pumpEditor(tester);
    await openPicker(tester);
    await tester.enterText(find.byType(TextField).last, 'push ups');
    await tester.pumpAndSettle();
    expect(find.text('Did you mean Push-ups?'), findsOneWidget);
    expect(find.text('Create "push ups"'), findsOneWidget);
  });

  testWidgets('picking Running fixes the unit and limits the chips', (
    tester,
  ) async {
    await pumpEditor(tester);
    await pickRunning(tester);

    final unit = tester.widget<TextField>(
      find.byWidgetPredicate(
        (w) => w is TextField && w.controller?.text == 'km',
      ),
    );
    expect(unit.enabled, isFalse);
    expect(find.byType(ChoiceChip), findsNWidgets(3));
    for (final label in ['Total', 'Average', 'Highest']) {
      expect(find.widgetWithText(ChoiceChip, label), findsOneWidget);
    }
    expect(find.text('Include in anonymous rankings'), findsOneWidget);
  });

  testWidgets('clearing the link restores the free fields', (tester) async {
    await pumpEditor(tester);
    await pickRunning(tester);
    await tester.tap(find.byTooltip('Clear activity'));
    await tester.pumpAndSettle();
    expect(find.text('None (personal)'), findsOneWidget);
    expect(find.byType(ChoiceChip), findsNWidgets(6));
    expect(find.text('Include in anonymous rankings'), findsNothing);
  });

  testWidgets('saving carries the activity id and aggregation', (tester) async {
    await pumpEditor(tester);
    await tester.enterText(find.byType(TextField).first, 'Morning run');
    await pickRunning(tester);
    await tester.tap(find.text('Create track'));
    await tester.pumpAndSettle();

    final rows = await db.select(db.outbox).get();
    final payload = jsonDecode(
      rows.firstWhere((o) => o.kind == 'track').payload,
    ) as Map<String, dynamic>;
    expect(payload['activity_id'], 'a-run');
    expect(payload['aggregation'], 'sum');
    expect(payload['in_rankings'], true);
  });

  testWidgets('creating an activity offline explains the connection', (
    tester,
  ) async {
    remote.offline = true;
    await pumpEditor(tester);
    await openPicker(tester);
    await tester.enterText(find.byType(TextField).last, 'Swimming');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Create "Swimming"'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Create activity'));
    await tester.pumpAndSettle();
    expect(
      find.text(
        'Creating activities needs a connection. You can link it later.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('creating an activity online links it', (tester) async {
    await pumpEditor(tester);
    await openPicker(tester);
    await tester.enterText(find.byType(TextField).last, 'Swimming');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Create "Swimming"'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Create activity'));
    await tester.pumpAndSettle();
    expect(remote.activities, hasLength(1));
    expect(find.text('Swimming'), findsOneWidget);
    expect(find.byTooltip('Clear activity'), findsOneWidget);
  });

  testWidgets('a track with a different unit cannot link to Running', (
    tester,
  ) async {
    final t = await repo.createTrack(
      name: 'Jog',
      valueType: ValueType.number,
      unit: 'mi',
      frequency: Frequency.daily,
      visibility: TrackVisibility.personal,
      aggregation: Aggregation.sum,
    );
    await pumpEditor(tester, trackId: t.id);
    await openPicker(tester);
    expect(find.text('Different unit'), findsNWidgets(2)); // km and reps vs mi
    await tester.tap(find.text('Running'));
    await tester.pumpAndSettle();
    // Still in the picker, nothing linked.
    expect(find.text('Different unit'), findsNWidgets(2)); // km and reps vs mi
  });

  testWidgets('a track on Average linked to Running stays Average', (
    tester,
  ) async {
    final t = await repo.createTrack(
      name: 'Jog',
      valueType: ValueType.number,
      unit: 'km',
      frequency: Frequency.daily,
      visibility: TrackVisibility.personal,
      aggregation: Aggregation.average,
    );
    await pumpEditor(tester, trackId: t.id);
    await pickRunning(tester);
    await tester.tap(find.text('Save changes'));
    await tester.pumpAndSettle();
    final saved = await (db.select(
      db.tracks,
    )..where((x) => x.id.equals(t.id))).getSingle();
    expect(saved.aggregation, Aggregation.average);
    expect(saved.activityId, 'a-run');
  });

  testWidgets('saving keeps a link whose activity is not synced yet', (
    tester,
  ) async {
    final t = await repo.createTrack(
      name: 'Jog',
      valueType: ValueType.number,
      unit: 'km',
      frequency: Frequency.daily,
      visibility: TrackVisibility.personal,
      aggregation: Aggregation.sum,
      activityId: 'not-synced',
    );
    await pumpEditor(tester, trackId: t.id);
    await tester.tap(find.text('Save changes'));
    await tester.pumpAndSettle();
    final saved = await (db.select(
      db.tracks,
    )..where((x) => x.id.equals(t.id))).getSingle();
    expect(saved.activityId, 'not-synced');
  });

  testWidgets('a name clash with a different unit explains itself', (
    tester,
  ) async {
    remote.createError = const RemoteException(
      'unit mismatch',
      permanent: true,
      code: '22023',
    );
    await pumpEditor(tester);
    await openPicker(tester);
    await tester.enterText(find.byType(TextField).last, 'Swimming');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Create "Swimming"'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Create activity'));
    await tester.pumpAndSettle();
    expect(
      find.text(
        'An activity with that name already exists with a different unit.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('other permanent errors get the generic message', (tester) async {
    remote.createError = const RemoteException('denied', permanent: true);
    await pumpEditor(tester);
    await openPicker(tester);
    await tester.enterText(find.byType(TextField).last, 'Swimming');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Create "Swimming"'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Create activity'));
    await tester.pumpAndSettle();
    expect(
      find.text('Could not create the activity. Try again.'),
      findsOneWidget,
    );
  });

  testWidgets('typing the exact name hides the did-you-mean row', (
    tester,
  ) async {
    await pumpEditor(tester);
    await openPicker(tester);
    await tester.enterText(find.byType(TextField).last, 'Push-ups');
    await tester.pumpAndSettle();
    expect(find.text('Did you mean Push-ups?'), findsNothing);
  });
}
