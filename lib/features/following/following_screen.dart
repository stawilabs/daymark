import 'dart:async';

import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../data/database.dart';
import '../../data/track_repository.dart';
import '../../domain/track_types.dart';
import '../../shared/widgets.dart';
import '../../sync/remote_api.dart';
import '../moderation/moderation_actions.dart';
import '../tracks/track_card.dart';

class FollowingScreen extends StatelessWidget {
  const FollowingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Following'),
          actions: [
            IconButton(
              tooltip: 'Join with a code',
              icon: const Icon(Icons.qr_code_2_rounded),
              onPressed: () => context.push('/join'),
            ),
            const SyncIndicator(),
          ],
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Following'),
              Tab(text: 'Discover'),
            ],
          ),
        ),
        body: const TabBarView(children: [_FollowedList(), _Discover()]),
      ),
    );
  }
}

class _FollowedList extends ConsumerWidget {
  const _FollowedList();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final followed =
        ref.watch(followedTracksProvider).value ?? const <TrackView>[];
    final entries =
        ref.watch(entriesByTrackProvider(trackIdsKey(followed))).value ??
        const <String, List<Entry>>{};
    final people = ref.watch(peopleProvider).value ?? const <String, Person>{};

    if (followed.isEmpty) {
      return Center(
        child: EmptyState(
          icon: Icons.visibility_outlined,
          title: 'Not following anything yet',
          message: 'Follow public tracks from Discover, or open a link someone shared with you.',
          action: OutlinedButton(
            onPressed: () => DefaultTabController.of(context).animateTo(1),
            child: const Text('Discover tracks'),
          ),
        ),
      );
    }
    return RefreshIndicator(
      onRefresh: () => ref.read(syncEngineProvider).sync(),
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        itemCount: followed.length,
        separatorBuilder: (_, _) => const SizedBox(height: 10),
        itemBuilder: (_, i) => TrackCard(
          view: followed[i],
          entries: entries[followed[i].track.id] ?? const [],
          owner: people[followed[i].track.ownerId],
        ),
      ),
    );
  }
}

class _Discover extends ConsumerStatefulWidget {
  const _Discover();

  @override
  ConsumerState<_Discover> createState() => _DiscoverState();
}

class _DiscoverState extends ConsumerState<_Discover> {
  final _controller = TextEditingController();
  String _query = '';
  Timer? _debounce;

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  Future<void> _follow(DiscoveredTrack t) async {
    final now = DateTime.now();
    await ref
        .read(repositoryProvider)
        .follow(
          TracksCompanion.insert(
            id: t.id,
            ownerId: t.ownerId,
            name: t.name,
            description: Value(t.description),
            valueType: t.valueType,
            unit: Value(t.unit),
            frequency: t.frequency,
            visibility: TrackVisibility.public,
            aggregation: t.aggregation,
            version: const Value(0), // any server version replaces this stub
            createdAt: now,
            updatedAt: now,
          ),
        );
    if (mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Following ${t.name}')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = theme.colorScheme;
    final results = ref.watch(discoverProvider(_query));
    final me = ref.watch(meProvider);
    final blocked = ref.watch(blockedIdsProvider);
    final mine = {
      for (final v
          in ref.watch(followedTracksProvider).value ?? const <TrackView>[])
        v.track.id,
      for (final v in ref.watch(myTracksProvider).value ?? const <TrackView>[])
        v.track.id,
    };

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: TextField(
            controller: _controller,
            textInputAction: TextInputAction.search,
            decoration: const InputDecoration(
              hintText: 'Search public tracks',
              prefixIcon: Icon(Icons.search_rounded),
            ),
            onChanged: (v) {
              _debounce?.cancel();
              _debounce = Timer(
                const Duration(milliseconds: 350),
                () => setState(() => _query = v.trim()),
              );
            },
          ),
        ),
        Expanded(
          child: results.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => Center(
              child: EmptyState(
                icon: Icons.cloud_off_rounded,
                title: 'Discover needs a connection',
                message: e is RemoteException && !e.offline
                    ? e.message
                    : 'Your own tracks keep working offline.',
                action: OutlinedButton(
                  onPressed: () => ref.invalidate(discoverProvider(_query)),
                  child: const Text('Try again'),
                ),
              ),
            ),
            data: (list) {
              final visible = [
                for (final t in list)
                  if (t.ownerId != me && !blocked.contains(t.ownerId)) t,
              ];
              if (visible.isEmpty) {
                return const Center(
                  child: EmptyState(
                    icon: Icons.travel_explore_rounded,
                    title: 'Nothing found',
                    message: 'Public tracks from other people show up here.',
                  ),
                );
              }
              return ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                itemCount: visible.length,
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (_, i) {
                  final t = visible[i];
                  final following = mine.contains(t.id);
                  return Card(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(18, 14, 12, 14),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  t.name,
                                  style: theme.textTheme.titleMedium,
                                ),
                                Text(
                                  '${t.ownerName} · ${t.unit.isEmpty ? t.valueType.label : t.unit}'
                                  ' · ${t.frequency.label}',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: c.onSurfaceVariant,
                                  ),
                                ),
                                if (t.description.isNotEmpty) ...[
                                  const SizedBox(height: 4),
                                  Text(
                                    t.description,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                                const SizedBox(height: 6),
                                Text(
                                  '${t.followerCount} following'
                                  '${t.lastEntryAt == null ? '' : ' · updated ${relativeTime(t.lastEntryAt!).toLowerCase()}'}',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: c.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          following
                              ? OutlinedButton(
                                  onPressed: () =>
                                      context.push('/track/${t.id}'),
                                  child: const Text('Open'),
                                )
                              : FilledButton(
                                  onPressed: () => _follow(t),
                                  child: const Text('Follow'),
                                ),
                          ModerationMenu(
                            personId: t.ownerId,
                            personName: t.ownerName,
                            trackId: t.id,
                          ),
                        ],
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }
}
