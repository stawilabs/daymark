import 'package:antinvestor_ui_profile/my_profile.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../core/env.dart';
import '../features/auth/sign_in_screen.dart';
import '../features/following/following_screen.dart';
import '../features/following/join_screen.dart';
import '../features/home/home_screen.dart';
import '../features/moderation/blocked_people_screen.dart';
import '../features/profile/delete_data_screen.dart';
import '../features/profile/places_screen.dart';
import '../features/profile/profile_screen.dart';
import '../features/tracks/track_detail_screen.dart';
import '../features/tracks/track_editor_screen.dart';
import '../features/tracks/tracks_screen.dart';
import 'providers.dart';
import 'shell.dart';

final _rootKey = GlobalKey<NavigatorState>();

/// Build settings that are missing; overridden in tests.
final missingConfigProvider = Provider<List<String>>((_) => Env.missing);

final routerProvider = Provider<GoRouter>((ref) {
  final refresh = ValueNotifier(0);
  ref.listen(sessionProvider, (_, _) => refresh.value++);
  ref.onDispose(refresh.dispose);

  final router = GoRouter(
    navigatorKey: _rootKey,
    initialLocation: '/',
    refreshListenable: refresh,
    redirect: (context, state) {
      final loc = state.matchedLocation;
      if (ref.read(missingConfigProvider).isNotEmpty) {
        return loc == '/setup' ? null : '/setup';
      }

      final session = ref.read(sessionProvider);
      final atGate = loc == '/sign-in' || loc == '/splash' || loc == '/setup';
      final from = state.uri.queryParameters['from'];
      if (session.isLoading && !session.hasValue) {
        // Still restoring the saved session: wait on the splash. A sign-in
        // attempt that failed stays on the sign-in screen so the message is
        // visible. A restore error falls through to sign-in so the person
        // has a way to retry or sign in again.
        if (loc == '/sign-in') return null;
        return loc == '/splash'
            ? null
            : '/splash?from=${Uri.encodeComponent(state.uri.toString())}';
      }
      if (session.value == null) {
        if (loc == '/sign-in') return null;
        final target = atGate ? from : state.uri.toString();
        return target == null
            ? '/sign-in'
            : '/sign-in?from=${Uri.encodeComponent(target)}';
      }
      if (atGate) return (from == null || from.isEmpty) ? '/' : from;
      return null;
    },
    routes: [
      GoRoute(path: '/splash', builder: (_, _) => const _Splash()),
      GoRoute(path: '/setup', builder: (_, _) => const _MissingConfig()),
      GoRoute(path: '/sign-in', builder: (_, _) => const SignInScreen()),
      StatefulShellRoute.indexedStack(
        builder: (_, _, shell) => AppShell(shell: shell),
        branches: [
          StatefulShellBranch(
            routes: [GoRoute(path: '/', builder: (_, _) => const HomeScreen())],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(path: '/tracks', builder: (_, _) => const TracksScreen()),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/following',
                builder: (_, _) => const FollowingScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/profile',
                builder: (_, _) => const ProfileScreen(),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: '/profile/edit',
        parentNavigatorKey: _rootKey,
        builder: (context, _) => MyProfileEditScreen(
          onDone: () =>
              context.canPop() ? context.pop() : context.go('/profile'),
          photoNote:
              'Your photo is public, and appears in every Stawi app you use.',
          recoverLostPhoto: true,
        ),
      ),
      GoRoute(
        path: '/places',
        parentNavigatorKey: _rootKey,
        builder: (_, _) => const PlacesScreen(),
      ),
      GoRoute(
        path: '/delete-data',
        parentNavigatorKey: _rootKey,
        builder: (_, _) => const DeleteDataScreen(),
      ),
      GoRoute(
        path: '/blocked',
        parentNavigatorKey: _rootKey,
        builder: (_, _) => const BlockedPeopleScreen(),
      ),
      GoRoute(
        path: '/tracks/new',
        parentNavigatorKey: _rootKey,
        builder: (_, _) => const TrackEditorScreen(),
      ),
      GoRoute(
        path: '/track/:id',
        parentNavigatorKey: _rootKey,
        builder: (_, s) => TrackDetailScreen(trackId: s.pathParameters['id']!),
        routes: [
          GoRoute(
            path: 'edit',
            parentNavigatorKey: _rootKey,
            builder: (_, s) =>
                TrackEditorScreen(trackId: s.pathParameters['id']),
          ),
        ],
      ),
      // A link that lost its code has nothing to accept.
      GoRoute(path: '/join', redirect: (_, _) => '/following'),
      GoRoute(
        path: '/join/:code',
        parentNavigatorKey: _rootKey,
        builder: (_, s) => JoinScreen(code: s.pathParameters['code']!),
      ),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});

class _Splash extends StatelessWidget {
  const _Splash();

  @override
  Widget build(BuildContext context) =>
      const Scaffold(body: Center(child: CircularProgressIndicator()));
}

class _MissingConfig extends StatelessWidget {
  const _MissingConfig();

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Text(
          'This build is missing configuration: ${Env.missing.join(', ')}.\n\n'
          'Pass them with --dart-define (see README.md).',
          style: Theme.of(context).textTheme.bodyLarge,
        ),
      ),
    ),
  );
}
