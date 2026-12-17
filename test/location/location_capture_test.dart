import 'package:daymark/data/database.dart';
import 'package:daymark/data/track_repository.dart';
import 'package:daymark/domain/track_types.dart';
import 'package:daymark/location/geo_fix.dart';
import 'package:daymark/location/location_capture.dart';
import 'package:daymark/location/place.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

class FakeSource implements LocationSource {
  bool permission = true;
  GeoFix? last;
  Object? currentError;
  GeoFix? currentFix;
  final currentCalls = <Duration>[];

  @override
  Future<bool> hasPermission() async => permission;

  @override
  Future<bool> requestPermission() async => permission;

  @override
  Future<GeoFix?> lastKnown() async => last;

  @override
  Future<GeoFix?> current(Duration timeout) async {
    currentCalls.add(timeout);
    if (currentError != null) throw currentError!;
    return currentFix;
  }
}

class FakeResolver implements PlaceResolver {
  Object? error;
  Place? result = const Place(countryCode: 'KE', town: 'Nairobi');

  @override
  Future<Place?> resolve(double lat, double lng) async {
    if (error != null) throw error!;
    return result;
  }
}

void main() {
  late AppDatabase db;
  late TrackRepository repo;
  late FakeSource source;
  late FakeResolver resolver;
  late LocationCapture capture;
  final now = DateTime.utc(2026, 12, 9, 8);

  GeoFix fix({required Duration age, double accuracy = 20}) =>
      GeoFix(lat: -1.29, lng: 36.82, accuracy: accuracy, at: now.subtract(age));

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    repo = TrackRepository(db, 'john', clock: () => now);
    source = FakeSource()..currentFix = fix(age: Duration.zero);
    resolver = FakeResolver();
    capture = LocationCapture(
      db: db,
      repo: repo,
      source: source,
      resolver: resolver,
      clock: () => now,
    );
    await capture.setSetting(LocationSetting.on);
  });

  tearDown(() => db.close());

  Future<Entry> recorded({Duration age = Duration.zero}) async {
    final track = await repo.createTrack(
      name: 'Push-ups',
      valueType: ValueType.number,
      unit: 'reps',
      frequency: Frequency.daily,
      visibility: TrackVisibility.public,
      aggregation: Aggregation.sum,
    );
    return repo.recordEntry(
      trackId: track.id,
      value: 10,
      recordedAt: now.subtract(age),
    );
  }

  Future<List<String>> kinds() async => [
    for (final o in await db.select(db.outbox).get())
      if (o.kind == OutboxKind.entryPlace.name ||
          o.kind == OutboxKind.geoPoint.name)
        o.kind,
  ];

  Future<Entry> reload(Entry e) =>
      (db.select(db.entries)..where((r) => r.id.equals(e.id))).getSingle();

  test('setting defaults to undecided and round-trips', () async {
    await db.writeValue('location_enabled', 'garbage');
    expect(await capture.setting(), LocationSetting.undecided);
    await capture.setSetting(LocationSetting.off);
    expect(await capture.setting(), LocationSetting.off);
  });

  test('off captures nothing', () async {
    await capture.setSetting(LocationSetting.off);
    await capture.captureFor(await recorded());
    expect(await kinds(), isEmpty);
    expect(source.currentCalls, isEmpty);
  });

  test('undecided captures nothing', () async {
    await capture.setSetting(LocationSetting.undecided);
    await capture.captureFor(await recorded());
    expect(await kinds(), isEmpty);
  });

  test('revoked permission captures nothing', () async {
    source.permission = false;
    await capture.captureFor(await recorded());
    expect(await kinds(), isEmpty);
    expect(source.currentCalls, isEmpty);
  });

  test('entries recorded 2 hours ago are skipped', () async {
    await capture.captureFor(await recorded(age: const Duration(hours: 2)));
    expect(await kinds(), isEmpty);
    expect(source.currentCalls, isEmpty);
  });

  test('fresh accurate last known fix is used without current', () async {
    source.last = fix(age: const Duration(minutes: 1), accuracy: 50);
    final e = await recorded();
    await capture.captureFor(e);
    expect(source.currentCalls, isEmpty);
    expect(await kinds(), unorderedEquals(['entryPlace', 'geoPoint']));
    final row = await reload(e);
    expect(row.placeTown, 'Nairobi');
    expect(row.placeCountry, 'KE');
  });

  test('stale last known fix falls back to current with 15 s', () async {
    source.last = fix(age: const Duration(minutes: 5), accuracy: 50);
    await capture.captureFor(await recorded());
    expect(source.currentCalls, [const Duration(seconds: 15)]);
    expect(await kinds(), unorderedEquals(['entryPlace', 'geoPoint']));
  });

  test('inaccurate last known fix falls back to current', () async {
    source.last = fix(age: const Duration(minutes: 1), accuracy: 900);
    await capture.captureFor(await recorded());
    expect(source.currentCalls, hasLength(1));
  });

  test('current throwing captures nothing and does not throw', () async {
    source.currentError = Exception('gps off');
    await capture.captureFor(await recorded());
    expect(await kinds(), isEmpty);
  });

  test('current returning null captures nothing', () async {
    source.currentFix = null;
    await capture.captureFor(await recorded());
    expect(await kinds(), isEmpty);
  });

  test('resolver failure keeps the point only', () async {
    resolver.error = Exception('offline');
    final e = await recorded();
    await capture.captureFor(e);
    expect(await kinds(), ['geoPoint']);
    final row = await reload(e);
    expect(row.placeTown, isNull);
    expect(row.placeCountry, isNull);
  });

  test('country-only place has a null town', () async {
    resolver.result = const Place(countryCode: 'KE', town: null);
    final e = await recorded();
    await capture.captureFor(e);
    expect(await kinds(), unorderedEquals(['entryPlace', 'geoPoint']));
    final row = await reload(e);
    expect(row.placeTown, isNull);
    expect(row.placeCountry, 'KE');
  });
}
