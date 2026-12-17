import 'package:daymark/app/app.dart';
import 'package:daymark/app/providers.dart';
import 'package:daymark/app/router.dart';
import 'package:daymark/data/database.dart';
import 'package:daymark/data/track_repository.dart';
import 'package:daymark/domain/track_types.dart';
import 'package:daymark/location/geo_fix.dart';
import 'package:daymark/location/location_capture.dart';
import 'package:daymark/location/place.dart';
import 'package:daymark/sync/sync_engine.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fake_remote.dart';

class _SignedIn extends SessionController {
  @override
  Future<Session?> build() async => Session('john');
}

class _Source implements LocationSource {
  bool grant = true;
  bool throws = false;
  int requests = 0;

  @override
  Future<bool> hasPermission() async => grant;

  @override
  Future<bool> requestPermission() async {
    requests++;
    if (throws) throw StateError('platform failure');
    return grant;
  }

  @override
  Future<GeoFix?> lastKnown() async =>
      GeoFix(lat: -1.29, lng: 36.82, accuracy: 20, at: DateTime.now());

  @override
  Future<GeoFix?> current(Duration timeout) async => null;
}

class _Resolver implements PlaceResolver {
  @override
  Future<Place?> resolve(double lat, double lng) async =>
      const Place(countryCode: 'KE', town: 'Nairobi');
}

void main() {
  late AppDatabase db;
  late _Source source;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    source = _Source();
  });

  Future<void> pumpApp(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final remote = FakeRemote(me: 'john')..offline = true;
    await TrackRepository(db, 'john').createTrack(
      name: 'Push-ups',
      valueType: ValueType.number,
      unit: 'reps',
      frequency: Frequency.daily,
      visibility: TrackVisibility.personal,
      aggregation: Aggregation.sum,
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          missingConfigProvider.overrideWithValue(const []),
          databaseProvider.overrideWithValue(db),
          remoteApiProvider.overrideWithValue(remote),
          sessionProvider.overrideWith(_SignedIn.new),
          locationCaptureProvider.overrideWith(
            (ref) => LocationCapture(
              db: db,
              repo: ref.watch(repositoryProvider),
              source: source,
              resolver: _Resolver(),
            ),
          ),
          syncEngineProvider.overrideWith((ref) {
            final engine = SyncEngine(
              db: db,
              remote: ref.watch(remoteApiProvider),
              me: ref.watch(meProvider),
              loadProfile: () async => const Person(
                id: 'john',
                username: 'john',
                displayName: 'John Doe',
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
    await tester.tap(find.text('Push-ups'));
    await tester.pumpAndSettle();
  }

  Future<void> record(WidgetTester tester, String value) async {
    await tester.tap(find.text('Record'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, value);
    await tester.tap(find.widgetWithText(FilledButton, 'Record'));
    await tester.pumpAndSettle();
  }

  Future<void> tearDownApp(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    final closing = db.close();
    await tester.pump(const Duration(seconds: 1));
    await closing;
  }

  Future<int> geoRows() async => (await db.select(db.outbox).get())
      .where((o) => o.kind == OutboxKind.geoPoint.name)
      .length;

  Future<String?> setting() => db.readValue(LocationCapture.settingKey);

  const title = 'Save where you record?';

  testWidgets('first record asks before location is saved', (tester) async {
    await pumpApp(tester);
    await record(tester, '12');
    expect(find.text(title), findsOneWidget);
    expect(
      find.textContaining('kept for 90 days and visible only to you'),
      findsOne,
    );
    expect(find.text('Allow'), findsOneWidget);
    expect(find.text('Not now'), findsOneWidget);
    expect(find.text('12'), findsWidgets);
    await tearDownApp(tester);
  });

  testWidgets('Not now stores off and is not asked again', (tester) async {
    await pumpApp(tester);
    await record(tester, '12');
    await tester.tap(find.text('Not now'));
    await tester.pumpAndSettle();
    expect(await setting(), 'off');

    await record(tester, '13');
    expect(find.text(title), findsNothing);
    expect(await geoRows(), 0);
    await tearDownApp(tester);
  });

  testWidgets('dismissing leaves it undecided', (tester) async {
    await pumpApp(tester);
    await record(tester, '12');
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();
    expect(find.text(title), findsNothing);
    expect(await setting(), isNull);
    await tearDownApp(tester);
  });

  testWidgets('Allow with permission records a geo point', (tester) async {
    await pumpApp(tester);
    await record(tester, '12');
    await tester.tap(find.text('Allow'));
    await tester.pumpAndSettle();
    expect(await setting(), 'on');
    expect(source.requests, 1);
    expect(await geoRows(), 1);
    await tearDownApp(tester);
  });

  testWidgets('Allow with permission denied still records, no error', (
    tester,
  ) async {
    source.grant = false;
    await pumpApp(tester);
    await record(tester, '12');
    await tester.tap(find.text('Allow'));
    await tester.pumpAndSettle();
    expect(await setting(), 'off');
    expect(await geoRows(), 0);
    expect(find.byType(SnackBar), findsNothing);
    expect(find.text('12'), findsWidgets);
    await tearDownApp(tester);
  });

  testWidgets('a throwing permission request ends as off, no error', (
    tester,
  ) async {
    source.throws = true;
    await pumpApp(tester);
    await record(tester, '12');
    await tester.tap(find.text('Allow'));
    await tester.pumpAndSettle();
    expect(await setting(), 'off');
    expect(find.byType(SnackBar), findsNothing);
    expect(find.text('12'), findsWidgets);
    await tearDownApp(tester);
  });

  testWidgets('values beyond the server limit are rejected inline', (
    tester,
  ) async {
    await pumpApp(tester);
    await record(tester, '1000000000001');
    expect(find.text('That number is too large'), findsOneWidget);
    expect(find.text(title), findsNothing);
    expect(await db.select(db.entries).get(), isEmpty);
    await tearDownApp(tester);
  });
}
