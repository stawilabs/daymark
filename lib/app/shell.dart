import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../domain/track_types.dart';
import '../domain/values.dart';
import '../sync/sync_engine.dart';
import 'providers.dart';

/// The four destinations, plus app-wide sync behaviour: syncing when the
/// app returns to the foreground and announcing new entries from people
/// the user follows.
class AppShell extends ConsumerStatefulWidget {
  const AppShell({super.key, required this.shell});

  final StatefulNavigationShell shell;

  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

class _AppShellState extends ConsumerState<AppShell>
    with WidgetsBindingObserver {
  StreamSubscription<ActivityNotice>? _activity;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _activity = ref.read(syncEngineProvider).activity.listen(_announce);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _activity?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed)
      ref.read(syncEngineProvider).requestSync();
  }

  Future<void> _announce(ActivityNotice n) async {
    if (!mounted) return;
    final db = ref.read(databaseProvider);
    final track = await (db.select(
      db.tracks,
    )..where((t) => t.id.equals(n.entry.trackId))).getSingleOrNull();
    if (!mounted || track == null) return;
    final unit = track.valueType == ValueType.number && track.unit.isNotEmpty
        ? ' ${track.unit}'
        : '';
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          '${n.who} recorded ${Values.format(n.entry.value, track.valueType)}$unit · ${n.trackName}',
        ),
        action: SnackBarAction(
          label: 'View',
          onPressed: () => context.push('/track/${track.id}'),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // The session can end a frame before the router leaves this shell. The
    // tabs need a signed-in user, so they go first.
    if (ref.watch(sessionProvider).value == null) return const SizedBox();
    return Scaffold(
      body: widget.shell,
      bottomNavigationBar: NavigationBar(
        selectedIndex: widget.shell.currentIndex,
        onDestinationSelected: (i) => widget.shell.goBranch(
          i,
          initialLocation: i == widget.shell.currentIndex,
        ),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.show_chart_rounded),
            selectedIcon: Icon(Icons.show_chart_rounded),
            label: 'Tracks',
          ),
          NavigationDestination(
            icon: Icon(Icons.visibility_outlined),
            selectedIcon: Icon(Icons.visibility_rounded),
            label: 'Following',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline_rounded),
            selectedIcon: Icon(Icons.person_rounded),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}
