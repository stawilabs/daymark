import 'dart:async';

import 'package:antinvestor_auth_runtime/antinvestor_auth_runtime.dart';
import 'package:antinvestor_ui_profile/my_profile.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/auth.dart';
import '../core/profile_service.dart';
import '../data/database.dart';
import '../data/track_repository.dart';
import '../location/device_location.dart';
import '../location/geo_sink.dart';
import '../location/location_capture.dart';
import '../sync/daymark_remote.dart';
import '../sync/remote_api.dart';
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
      // This build and signIn() consume the state directly while loading;
      // only react to later transitions, when a session is already settled.
      if (state.isLoading) return;
      final signedIn = state.value != null;
      final settled =
          s == AuthState.authenticated || s == AuthState.unauthenticated;
      if (settled && (s == AuthState.authenticated) != signedIn)
        ref.invalidateSelf();
    });
    ref.onDispose(sub.cancel);

    var restored = await settledState(runtime);
    if (restored == AuthState.unauthenticated) return null;
    if (restored != AuthState.authenticated &&
        restored != AuthState.refreshing) {
      // A transient storage failure (for example the secure store briefly
      // busy while background sync rotates tokens) is not a sign-out. Retry
      // the restore a few times without launching an interactive flow;
      // getUserClaims() triggers the runtime's own init retry.
      for (var attempt = 0; attempt < 3; attempt++) {
        await Future<void>.delayed(
          Duration(milliseconds: 100 * (1 << attempt)),
        );
        try {
          await runtime.getUserClaims().timeout(const Duration(seconds: 2));
        } catch (_) {
          // Still unavailable; check the runtime state and try again.
        }
        restored = runtime.state;
        if (restored == AuthState.unauthenticated) return null;
        if (restored == AuthState.authenticated ||
            restored == AuthState.refreshing) {
          break;
        }
      }
      if (restored != AuthState.authenticated &&
          restored != AuthState.refreshing) {
        // Keep the stored session (not a sign-out), but let the person
        // retry from sign-in instead of trapping the app on the splash.
        throw StateError('Could not restore the saved session yet');
      }
    }
    return _session(runtime);
  }

  Future<Session?> _session(AuthRuntime runtime) async {
    final id = (await runtime.getUserClaims()).sub;
    if (id == null) return null;
    await ref.read(databaseProvider).claim(id);
    return Session(id);
  }

  Future<void> signIn() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      final runtime = ref.read(authRuntimeProvider);
      try {
        await runtime.ensureAuthenticated();
      } on AuthError catch (e) {
        if (e.code != AuthErrorCode.storageUnavailable) rethrow;
        // A stored session that cannot be restored must not block a fresh
        // sign-in. Clear it and retry the interactive flow once.
        await runtime.logout();
        await runtime.ensureAuthenticated();
      }
      return _session(runtime);
    });
  }

  /// Signs out and removes every local copy of the user's data.
  Future<void> signOut() async {
    await ref.read(databaseProvider).wipe();
    await endSession();
  }

  /// Returns to the sign-in screen but keeps local data and unsynced
  /// changes, for when the server no longer accepts the session.
  Future<void> endSession() async {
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

final remoteApiProvider = Provider<RemoteApi>(
  (ref) => DaymarkRemote(ref.watch(authRuntimeProvider)),
);

final profileServiceProvider = Provider<ProfileService>(
  (ref) => ProfileService(ref.watch(authRuntimeProvider)),
);

/// Lets the shared profile screens read and save the user's own profile.
final ownProfileEditorProvider = Provider<MyProfileRepository>((ref) {
  final db = ref.watch(databaseProvider);
  final me = ref.watch(meProvider);
  return ref
      .watch(profileServiceProvider)
      .editor(
        own: () => (db.select(
          db.profiles,
        )..where((p) => p.id.equals(me))).getSingleOrNull(),
        save: ref.watch(repositoryProvider).saveOwnProfile,
      );
});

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
/// a timer while the app is open, so others' entries show up.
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
  ];
  final timer = Timer.periodic(const Duration(seconds: 30), (_) {
    final app = WidgetsBinding.instance.lifecycleState;
    if (app == null || app == AppLifecycleState.resumed) engine.poll();
  });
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

/// Erases everything the user has in Daymark, here and on the server, and
/// signs out. Needs a connection; nothing is removed if the server fails.
final deleteAccountProvider = Provider<Future<void> Function()>(
  // Read, not watched: the engine goes away when the session ends.
  (ref) =>
      () => ref.read(syncEngineProvider).whilePaused(() async {
        // A sync in between would send the profile again.
        await ref.read(remoteApiProvider).deleteAccount();
        await ref.read(sessionProvider.notifier).signOut();
      }),
);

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

final blockedPeopleProvider = StreamProvider<List<BlockedPerson>>(
  (ref) => ref.watch(repositoryProvider).watchBlocked(),
);

/// Ids of the people the user has blocked.
final blockedIdsProvider = Provider<Set<String>>(
  (ref) => {
    for (final b
        in ref.watch(blockedPeopleProvider).value ?? const <BlockedPerson>[])
      b.userId,
  },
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
