import 'dart:typed_data';

import 'package:antinvestor_auth_runtime/antinvestor_auth_runtime.dart';
import 'package:antinvestor_ui_profile/my_profile.dart';
import 'package:daymark/app/app.dart';
import 'package:daymark/app/providers.dart';
import 'package:daymark/app/router.dart';
import 'package:daymark/data/database.dart';
import 'package:daymark/domain/track_types.dart';
import 'package:daymark/sync/remote_api.dart';
import 'package:daymark/sync/sync_engine.dart';
import 'package:drift/native.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fake_remote.dart';
import '../support/wire_runtime.dart';

class _SignedIn extends SessionController {
  _SignedIn(this.id);
  final String? id;

  @override
  Future<Session?> build() async => id == null ? null : Session(id!);
}

class _RestoreFailed extends SessionController {
  @override
  Future<Session?> build() async =>
      throw StateError('Could not restore the saved session yet');
}

void main() {
  late AppDatabase db;
  late FakeRemote remote;

  var accountUpdates = 0;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    accountUpdates = 0;
    remote = FakeRemote(me: 'john');
  });

  Future<void> pumpApp(WidgetTester tester, {String? user = 'john'}) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    // Already decided, so recording never raises the location disclosure.
    await db.writeValue('location_enabled', 'off');

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          missingConfigProvider.overrideWithValue(const []),
          authRuntimeProvider.overrideWithValue(
            WireRuntime((url, _) async {
              expect(url, endsWith('/profile.v1.ProfileService/Update'));
              accountUpdates++;
              return ApiResponse(
                status: 200,
                headers: const {'content-type': 'application/proto'},
                body: Uint8List(0),
              );
            }),
          ),
          databaseProvider.overrideWithValue(db),
          myProfileRepositoryProvider.overrideWith(
            (ref) => ref.watch(ownProfileEditorProvider),
          ),
          remoteApiProvider.overrideWithValue(remote),
          sessionProvider.overrideWith(() => _SignedIn(user)),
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
  }

  // The in-memory database lives in the test's fake-async zone, so its
  // close has to be pumped rather than awaited directly.
  Future<void> tearDownApp(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    final closing = db.close();
    await tester.pump(const Duration(seconds: 1));
    await closing;
  }

  testWidgets('signed-out users see the sign-in screen', (tester) async {
    await pumpApp(tester, user: null);
    expect(find.text('Continue with Stawi account'), findsOneWidget);
    expect(find.text('Terms of use'), findsOneWidget);
    expect(find.text('Privacy policy'), findsOneWidget);
    await tearDownApp(tester);
  });

  testWidgets('a session restore error offers sign-in instead of spinning', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          missingConfigProvider.overrideWithValue(const []),
          authRuntimeProvider.overrideWithValue(
            WireRuntime((_, _) async => throw UnimplementedError()),
          ),
          databaseProvider.overrideWithValue(db),
          sessionProvider.overrideWith(_RestoreFailed.new),
        ],
        child: const DaymarkApp(),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Continue with Stawi account'), findsOneWidget);
    expect(
      find.text('Sign-in did not complete. Please try again.'),
      findsOneWidget,
    );
    await tearDownApp(tester);
  });

  testWidgets('a new name is saved to the account and shown', (tester) async {
    await pumpApp(tester);
    final container = ProviderScope.containerOf(
      tester.element(find.byType(DaymarkApp)),
    );
    await container.read(syncEngineProvider).sync();
    await tester.pumpAndSettle();

    await tester.tap(find.text('Profile').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Edit profile'));
    await tester.pumpAndSettle();
    expect(find.text('Tap to add a photo'), findsOneWidget);
    expect(find.textContaining('Your photo is public'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'John Mark');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(accountUpdates, 1);
    expect(find.text('Edit Profile'), findsNothing);
    expect(find.text('John Mark'), findsOneWidget);
    expect(remote.profiles['john']?['display_name'], 'John Mark');
    await tearDownApp(tester);
  });

  testWidgets('create a track, record offline, and see it on home', (
    tester,
  ) async {
    remote.offline = true;
    await pumpApp(tester);

    expect(find.text('Your overview'), findsOneWidget);
    expect(find.text('Create your first track'), findsOneWidget);

    await tester.tap(find.text('Create your first track'));
    await tester.pumpAndSettle();

    // Name is required.
    await tester.tap(find.text('Create track'));
    await tester.pumpAndSettle();
    expect(find.text('Give it a name'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField).first, 'Push-ups');
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Unit, e.g. km, repetitions, litres'),
      'reps',
    );
    await tester.tap(find.text('Create track'));
    await tester.pumpAndSettle();

    // Lands on the new track.
    expect(find.text('Push-ups'), findsOneWidget);
    expect(find.text('Nothing recorded yet'), findsOneWidget);

    await tester.tap(find.text('Record'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, '35');
    await tester.tap(find.widgetWithText(FilledButton, 'Record'));
    await tester.pumpAndSettle();

    expect(find.text('35'), findsWidgets);
    expect(find.text('Not synced yet'), findsOneWidget);
    expect(remote.entries, isEmpty);

    // Back home, the card shows today's total.
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Push-ups'), findsOneWidget);
    expect(find.text('Reps · Daily'), findsOneWidget);
    expect(find.text('35'), findsOneWidget);

    // Reconnect: the outbox drains.
    remote.offline = false;
    final container = ProviderScope.containerOf(
      tester.element(find.byType(DaymarkApp)),
    );
    container.read(syncEngineProvider).sync();
    await tester.pumpAndSettle();
    expect(remote.entries.values.single['value'], 35);

    await tearDownApp(tester);
  });

  testWidgets('a personal track is shared with a link from the track list', (
    tester,
  ) async {
    final shared = <String>[];
    const channel = MethodChannel('dev.fluttercommunity.plus/share');
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(channel, (call) async {
      shared.add((call.arguments as Map)['text'] as String);
      return 'sent';
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));

    await pumpApp(tester);
    final container = ProviderScope.containerOf(
      tester.element(find.byType(DaymarkApp)),
    );
    final repo = container.read(repositoryProvider);
    final pending = repo.createTrack(
      name: 'Water',
      valueType: ValueType.number,
      frequency: Frequency.daily,
      visibility: TrackVisibility.personal,
      aggregation: Aggregation.sum,
    );
    await tester.pumpAndSettle();
    final track = await pending;
    container.read(routerProvider).go('/tracks');
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Share Water').hitTestable());
    await tester.pumpAndSettle();
    expect(find.textContaining('Only you can see this track'), findsOneWidget);
    expect(
      container.read(trackViewProvider(track.id)).value?.track.visibility,
      anyOf(isNull, TrackVisibility.personal),
      reason: 'opening the sheet shares nothing',
    );

    await tester.tap(find.text('Share link'));
    await tester.pumpAndSettle();
    expect(
      shared.single,
      matches(
        RegExp(
          r'^Follow "Water" on Daymark: https://daymark\.stawi\.org/join/[0-9A-Za-z]+$',
        ),
      ),
    );
    expect(find.text('Only people you invite can see it.'), findsOneWidget);
    expect(remote.tracks[track.id]?['visibility'], 'shared');

    await tearDownApp(tester);
  });

  /// Peter's link to his track, opened on this phone.
  Future<GoRouter> openInvitation(WidgetTester tester) async {
    remote
      ..serverTrack('t-peter', 'peter', visibility: 'shared')
      ..profiles['peter'] = {'id': 'peter', 'display_name': 'Peter'}
      ..invitations['goodlink'] = {'track_id': 't-peter', 'role': 'follower'};
    final router = ProviderScope.containerOf(
      tester.element(find.byType(DaymarkApp)),
    ).read(routerProvider)..go('/join/goodlink');
    await tester.pumpAndSettle();
    return router;
  }

  testWidgets('a share link shows who invites and is accepted in one tap', (
    tester,
  ) async {
    await pumpApp(tester);
    await openInvitation(tester);
    expect(find.text('Peter invited you to'), findsOneWidget);
    expect(find.text('Running'), findsOneWidget);
    expect(find.byType(TextField), findsNothing, reason: 'no code to type');
    expect(remote.members, isNot(contains('t-peter|john')));

    await tester.tap(find.text('Accept'));
    await tester.pumpAndSettle();
    expect(remote.members, contains('t-peter|john'));
    expect(find.textContaining('by Peter'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Running').hitTestable(), findsOneWidget);

    await openInvitation(tester);
    expect(find.text('Open track'), findsOneWidget);
    await tearDownApp(tester);
  });

  testWidgets('an invitation can be left alone', (tester) async {
    await pumpApp(tester);
    await openInvitation(tester);
    await tester.tap(find.text('Not now'));
    await tester.pumpAndSettle();
    expect(find.text('Not following anything yet'), findsOneWidget);
    expect(remote.members, isNot(contains('t-peter|john')));
    await tearDownApp(tester);
  });

  testWidgets('an invitation opens once the phone is back online', (
    tester,
  ) async {
    await pumpApp(tester);
    remote.offline = true;
    await openInvitation(tester);
    expect(find.textContaining('You are offline'), findsOneWidget);
    remote.offline = false;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.text('Accept'), findsOneWidget);
    await tearDownApp(tester);
  });

  testWidgets('a link that has ended says so', (tester) async {
    await pumpApp(tester);
    final router = await openInvitation(tester);
    router.go('/join/oldlink');
    await tester.pumpAndSettle();
    expect(find.text('This invitation no longer works'), findsOneWidget);
    router.go('/join');
    await tester.pumpAndSettle();
    expect(find.text('Not following anything yet'), findsOneWidget);
    await tearDownApp(tester);
  });

  testWidgets('discover lists public tracks and follows them', (tester) async {
    remote.discoverResults = [
      const DiscoveredTrack(
        id: 't-peter',
        ownerId: 'peter',
        ownerName: 'Peter',
        name: 'Running',
        description: 'Morning runs',
        valueType: ValueType.number,
        unit: 'km',
        frequency: Frequency.daily,
        aggregation: Aggregation.sum,
        followerCount: 3,
      ),
    ];
    remote.serverTrack('t-peter', 'peter');
    remote.serverEntry('e1', 't-peter', 'peter', 5.2);
    await pumpApp(tester);

    await tester.tap(find.text('Following').last);
    await tester.pumpAndSettle();
    expect(find.text('Not following anything yet'), findsOneWidget);

    await tester.tap(find.text('Discover').first);
    await tester.pumpAndSettle();
    expect(find.text('Running'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, 'Follow'));
    await tester.pumpAndSettle();
    final container = ProviderScope.containerOf(
      tester.element(find.byType(DaymarkApp)),
    );
    container.read(syncEngineProvider).sync();
    await tester.pumpAndSettle();

    await tester.tap(find.text('Following').at(1));
    await tester.pumpAndSettle();
    expect(find.text('Running'), findsOneWidget);
    expect(find.text('5.2'), findsOneWidget);

    await tearDownApp(tester);
  });

  testWidgets('track cards show the current streak; detail shows the best', (
    tester,
  ) async {
    final t = DateTime.now();
    DateTime daysAgo(int n) => DateTime(t.year, t.month, t.day - n, 12);
    remote.serverTrack('t-peter', 'peter');
    // Current run: today and yesterday. Best run: 5 to 3 days ago.
    for (final n in [0, 1, 3, 4, 5]) {
      remote.serverEntry('e$n', 't-peter', 'peter', 1, recordedAt: daysAgo(n));
    }
    await remote.follow('t-peter');
    await pumpApp(tester);
    final container = ProviderScope.containerOf(
      tester.element(find.byType(DaymarkApp)),
    );
    await container.read(syncEngineProvider).sync();
    await tester.pumpAndSettle();

    await tester.tap(find.text('Following').last);
    await tester.pumpAndSettle();
    expect(find.text('2 days in a row'), findsOneWidget);

    await tester.tap(find.text('Running'));
    await tester.pumpAndSettle();
    expect(find.text('2 days in a row · best 3'), findsOneWidget);

    await tearDownApp(tester);
  });

  testWidgets('a refused session asks to sign in and keeps local data', (
    tester,
  ) async {
    remote.refuseSession = true;
    await pumpApp(tester);
    await db.writeValue('kept', 'yes');
    final container = ProviderScope.containerOf(
      tester.element(find.byType(DaymarkApp)),
    );
    await container.read(syncEngineProvider).sync();
    await tester.pumpAndSettle();

    await tester.tap(find.text('Profile').last);
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Sign in'), 200);
    expect(
      find.text('Sign in again to sync. Your data is safe on this device.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();
    // Signed-in providers shut down by failing; no screen may show it.
    expect(tester.takeException(), isStateError);
    expect(find.byType(ErrorWidget), findsNothing);
    expect(find.text('Continue with Stawi account'), findsOneWidget);
    expect(await db.readValue('kept'), 'yes');
    await tearDownApp(tester);
  });

  testWidgets('some data can be deleted and the rest stays', (tester) async {
    remote
      ..serverTrack('keep', 'john')
      ..serverTrack('clean', 'john')
      ..serverEntry('e1', 'keep', 'john', 1)
      ..serverEntry('e2', 'clean', 'john', 2);
    remote.tracks['keep']!['name'] = 'Keep me';
    remote.tracks['clean']!['name'] = 'Clean me';
    await pumpApp(tester);
    final container = ProviderScope.containerOf(
      tester.element(find.byType(DaymarkApp)),
    );
    await container.read(syncEngineProvider).sync();
    await tester.pumpAndSettle();
    Future<List<String>> here() async => [
      for (final e in await db.select(db.entries).get())
        if (e.deletedAt == null) e.id,
    ];
    expect(await here(), unorderedEquals(['e1', 'e2']));

    await tester.tap(find.text('Profile').last);
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Delete some data'), 200);
    await tester.ensureVisible(find.text('Delete some data'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete some data'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('All tracks'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Clean me').last);
    await tester.pumpAndSettle();

    Future<void> confirm() async {
      await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Delete').last);
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
    }

    remote.offline = true;
    await confirm();
    expect(find.textContaining('You are offline'), findsOneWidget);
    expect(await here(), unorderedEquals(['e1', 'e2']));
    await tester.pumpAndSettle(const Duration(seconds: 5));

    remote.offline = false;
    await confirm();
    expect(find.text('Deleted 1 entry'), findsOneWidget);
    expect(await here(), ['e1']);
    expect(remote.entries['e2']!['deleted_at'], isNotNull);
    expect(remote.entries['e1']!['deleted_at'], isNull);
    await tester.pumpAndSettle(const Duration(seconds: 5));
    await tearDownApp(tester);
  });

  testWidgets('deleting the account clears the server and the phone', (
    tester,
  ) async {
    remote.serverTrack('mine', 'john');
    await pumpApp(tester);
    final container = ProviderScope.containerOf(
      tester.element(find.byType(DaymarkApp)),
    );
    await container.read(syncEngineProvider).sync();
    await tester.pumpAndSettle();
    expect(remote.profiles, contains('john'));

    await tester.tap(find.text('Profile').last);
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Delete account'), 200);
    await tester.ensureVisible(find.text('Delete account'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete account'));
    await tester.pumpAndSettle();

    // Nothing is removed unless the server has done its part.
    remote.offline = true;
    await tester.tap(find.text('Delete everything'));
    await tester.pumpAndSettle();
    expect(find.textContaining('You are offline'), findsOneWidget);
    expect(await db.select(db.tracks).get(), isNotEmpty);

    remote.offline = false;
    await tester.tap(find.text('Delete everything'));
    await tester.pumpAndSettle();
    // As at every sign-out: what is still on screen asks who is signed in.
    expect(tester.takeException(), isA<StateError>());
    expect(remote.deleted, isTrue);
    expect(remote.profiles, isNot(contains('john')));
    expect(await db.select(db.tracks).get(), isEmpty);
    expect(await db.select(db.outbox).get(), isEmpty);
    expect(find.text('Continue with Stawi account'), findsOneWidget);
    expect(find.text('Delete your account?'), findsNothing);
    await tearDownApp(tester);
  });

  testWidgets('a public track can be reported and its owner blocked', (
    tester,
  ) async {
    remote.profiles['peter'] = {'id': 'peter', 'display_name': 'Peter'};
    remote.serverTrack('t-peter', 'peter');
    remote.serverEntry('e1', 't-peter', 'peter', 5);
    await remote.follow('t-peter');
    await pumpApp(tester);
    final container = ProviderScope.containerOf(
      tester.element(find.byType(DaymarkApp)),
    );
    Future<void> sync() async {
      await container.read(syncEngineProvider).sync();
      await tester.pumpAndSettle();
    }

    await sync();
    await tester.tap(find.text('Following').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Running'));
    await tester.pumpAndSettle();

    // One menu for the track, one for its only entry.
    expect(find.byTooltip('More'), findsNWidgets(2));
    await tester.tap(
      find.descendant(
        of: find.byType(AppBar),
        matching: find.byTooltip('More'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Unfollow'), findsOneWidget);
    await tester.tap(find.text('Report track'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Spam or a scam'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Send report'),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.ensureVisible(find.text('Also block Peter'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Also block Peter'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Send report'));
    await tester.pumpAndSettle();

    // The track is gone and the screen with it.
    expect(find.text('Not following anything yet'), findsOneWidget);
    await sync();
    expect(remote.reports.single, containsPair('reason', 'spam'));
    expect(remote.blocked, {'peter'});

    await tester.tap(find.text('Profile').last);
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Blocked people'), 200);
    await tester.ensureVisible(find.text('Blocked people'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Blocked people'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Unblock'));
    await tester.pumpAndSettle();
    expect(find.text('Nobody is blocked'), findsOneWidget);
    await sync();
    expect(remote.blocked, isEmpty);
    await tearDownApp(tester);
  });

  testWidgets('entries of a blocked person are hidden in a group', (
    tester,
  ) async {
    remote.serverTrack('group', 'ann', visibility: 'shared');
    remote.serverEntry('e1', 'group', 'ann', 2);
    remote.serverEntry('e2', 'group', 'peter', 5);
    await remote.follow('group');
    remote.blocked.add('peter');
    await pumpApp(tester);
    final container = ProviderScope.containerOf(
      tester.element(find.byType(DaymarkApp)),
    );
    await container.read(syncEngineProvider).sync();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Following').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Running'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('1 entry'), 200);
    expect(find.text('5 km'), findsNothing);
    await tearDownApp(tester);
  });
}
