import 'dart:async';

import 'package:antinvestor_auth_runtime/antinvestor_auth_runtime.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase/supabase.dart' show SupabaseClient;

import '../core/auth.dart';
import '../core/env.dart';
import '../core/profile_service.dart';
import '../core/supabase_auth.dart';
import '../data/database.dart';
import '../data/track_repository.dart';
import '../location/device_location.dart';
import '../location/geo_sink.dart';
import '../location/location_capture.dart';
import '../sync/remote_api.dart';
import '../sync/supabase_remote.dart';
import '../sync/sync_engine.dart';

/// The signed-in user, identified by their Antinvestor profile id.
class Session {
  const Session(this.profileId);
  final String profileId;
}

final databaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(db.close);
  return db;
});

class SessionController extends AsyncNotifier<Session?> {
  @override
  Future<Session?> build() async {
    final runtime = ref.watch(authRuntimeProvider);
    final sub = runtime.authStateStream.listen((s) {
      final signedIn = state.value != null;
      final settled =
          s == AuthState.authenticated || s == AuthState.unauthenticated;
      if (settled && (s == AuthState.authenticated) != signedIn)
        ref.invalidateSelf();
    });
    ref.onDispose(sub.cancel);

    if (await settledState(runtime) != AuthState.authenticated) return null;
    return _session(runtime);
  }

  static Future<Session?> _session(AuthRuntime runtime) async {
    final id = (await runtime.getUserClaims()).sub;
    return id == null ? null : Session(id);
  }

  Future<void> signIn() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      final runtime = ref.read(authRuntimeProvider);
      await runtime.ensureAuthenticated();
      return _session(runtime);
    });
  }

  /// Signs out and removes every local copy of the user's data.
  Future<void> signOut() async {
    ref.read(tokenSourceProvider).clear();
    await ref.read(databaseProvider).wipe();
    await ref.read(authRuntimeProvider).logout();
    state = const AsyncData(null);
  }
}

final sessionProvider = AsyncNotifierProvider<SessionController, Session?>(
  SessionController.new,
);

/// The current user's profile id. Only read below the signed-in gate.
final meProvider = Provider<String>((ref) {
  final session = ref.watch(sessionProvider).value;
  if (session == null) throw StateError('Not signed in');
  return session.profileId;
});

final tokenSourceProvider = Provider<SupabaseTokenSource>(
  (ref) => SupabaseTokenSource(ref.watch(authRuntimeProvider)),
);

final supabaseProvider = Provider<SupabaseClient>((ref) {
  final tokens = ref.watch(tokenSourceProvider);
  final client = SupabaseClient(
    Env.supabaseUrl,
    Env.supabaseAnonKey,
    accessToken: tokens.token,
  );
  ref.onDispose(client.dispose);
  return client;
});

final remoteApiProvider = Provider<RemoteApi>(
  (ref) => SupabaseRemote(
    ref.watch(supabaseProvider),
    onUnauthorized: ref.watch(tokenSourceProvider).clear,
  ),
);

final profileServiceProvider = Provider<ProfileService>(
  (ref) => ProfileService(ref.watch(authRuntimeProvider)),
);

final repositoryProvider = Provider<TrackRepository>((ref) {
  final repo = TrackRepository(
    ref.watch(databaseProvider),
    ref.watch(meProvider),
    remote: ref.watch(remoteApiProvider),
  );
  repo.onLocalChange = () => ref.read(syncEngineProvider).requestSync();
  return repo;
});

/// The activity a track is linked to, if it is known on this device.
final activityForProvider = FutureProvider.family<Activity?, String?>(
  (ref, id) => ref.watch(repositoryProvider).activityFor(id),
);

final locationCaptureProvider = Provider<LocationCapture>(
  (ref) => LocationCapture(
    db: ref.watch(databaseProvider),
    repo: ref.watch(repositoryProvider),
    source: GeolocatorSource(),
    resolver: GeocodingResolver(),
  ),
);

/// Syncs for the signed-in user: on local writes, on reconnect, on
/// realtime change events, and every few minutes as a fallback.
final syncEngineProvider = Provider<SyncEngine>((ref) {
  final engine = SyncEngine(
    db: ref.watch(databaseProvider),
    remote: ref.watch(remoteApiProvider),
    me: ref.watch(meProvider),
    loadProfile: ref.watch(profileServiceProvider).me,
    geo: GeolocationGeoSink(ref.watch(authRuntimeProvider)),
  );

  final subs = <StreamSubscription<Object?>>[
    Connectivity().onConnectivityChanged.listen(
      (r) => engine.setOnline(!r.every((c) => c == ConnectivityResult.none)),
    ),
    engine.remote.changes().listen(
      (_) => engine.requestSync(delay: const Duration(seconds: 1)),
    ),
  ];
  final timer = Timer.periodic(
    const Duration(minutes: 5),
    (_) => engine.sync(),
  );
  unawaited(engine.sync());

  ref.onDispose(() {
    timer.cancel();
    for (final s in subs) {
      s.cancel();
    }
    engine.dispose();
  });
  return engine;
});

final syncStatusProvider = StreamProvider<SyncStatus>((ref) async* {
  final engine = ref.watch(syncEngineProvider);
  yield engine.currentStatus;
  yield* engine.status;
});

final pendingChangesProvider = StreamProvider<int>(
  (ref) => ref.watch(repositoryProvider).watchPendingCount(),
);

final failedChangesProvider = StreamProvider<List<PendingChange>>(
  (ref) => ref.watch(repositoryProvider).watchFailed(),
);

final myTracksProvider = StreamProvider<List<TrackView>>(
  (ref) => ref.watch(repositoryProvider).watchMyTracks(),
);

final followedTracksProvider = StreamProvider<List<TrackView>>(
  (ref) => ref.watch(repositoryProvider).watchFollowedTracks(),
);

final trackViewProvider = StreamProvider.family<TrackView?, String>(
  (ref, id) => ref.watch(repositoryProvider).watchTrack(id),
);

final trackEntriesProvider = StreamProvider.family<List<Entry>, String>(
  (ref, trackId) => ref.watch(repositoryProvider).watchEntries(trackId),
);

/// Keyed by a sorted, comma-joined list of track ids so equal sets share
/// one subscription.
final entriesByTrackProvider =
    StreamProvider.family<Map<String, List<Entry>>, String>(
      (ref, ids) => ref
          .watch(repositoryProvider)
          .watchEntriesFor(ids.isEmpty ? const {} : ids.split(',').toSet()),
    );

String trackIdsKey(Iterable<TrackView> views) =>
    (views.map((v) => v.track.id).toList()..sort()).join(',');

final placedEntriesProvider = StreamProvider<List<PlacedEntry>>(
  (ref) => ref.watch(repositoryProvider).watchPlacedEntries(),
);

final inRankingsProvider = StreamProvider<bool>(
  (ref) => ref.watch(repositoryProvider).watchInRankings(),
);

final locationSettingProvider = FutureProvider<LocationSetting>(
  (ref) => ref.watch(locationCaptureProvider).setting(),
);

final trackMembersProvider = StreamProvider.family<List<Member>, String>(
  (ref, trackId) => ref.watch(repositoryProvider).watchMembers(trackId),
);

final peopleProvider = StreamProvider<Map<String, Person>>(
  (ref) => ref.watch(repositoryProvider).watchPeople(),
);

final activityProvider = StreamProvider<List<ActivityItem>>(
  (ref) => ref.watch(repositoryProvider).watchActivity(),
);

final followerCountProvider = StreamProvider<int>(
  (ref) => ref.watch(repositoryProvider).watchFollowerCount(),
);

final discoverProvider = FutureProvider.autoDispose
    .family<List<DiscoveredTrack>, String>(
      (ref, query) =>
          ref.watch(remoteApiProvider).discover(query.isEmpty ? null : query),
    );
