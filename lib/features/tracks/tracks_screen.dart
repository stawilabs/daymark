import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../data/database.dart';
import '../../data/track_repository.dart';
import '../../shared/widgets.dart';
import 'track_card.dart';

/// Tracks the user owns or contributes to.
class TracksScreen extends ConsumerWidget {
  const TracksScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tracks = ref.watch(myTracksProvider);
    final list = tracks.value ?? const <TrackView>[];
    final entries =
        ref.watch(entriesByTrackProvider(trackIdsKey(list))).value ??
        const <String, List<Entry>>{};
    final people = ref.watch(peopleProvider).value ?? const <String, Person>{};
    final owned = list.where((v) => v.isOwner).toList();
    final contributing = list.where((v) => !v.isOwner).toList();

    Widget cards(List<TrackView> views) => SliverPadding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      sliver: SliverList.separated(
        itemCount: views.length,
        separatorBuilder: (_, _) => const SizedBox(height: 10),
        itemBuilder: (_, i) => TrackCard(
          view: views[i],
          entries: entries[views[i].track.id] ?? const [],
          owner: views[i].isOwner ? null : people[views[i].track.ownerId],
        ),
      ),
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Tracks'),
        actions: const [SyncIndicator()],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/tracks/new'),
        icon: const Icon(Icons.add_rounded),
        label: const Text('New track'),
      ),
      body: tracks.isLoading && list.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : list.isEmpty
          ? Center(
              child: EmptyState(
                icon: Icons.stacked_line_chart_rounded,
                title: 'No tracks yet',
                message: 'A track is anything you measure over time. It works offline.',
                action: FilledButton(
                  onPressed: () => context.push('/tracks/new'),
                  child: const Text('Create a track'),
                ),
              ),
            )
          : CustomScrollView(
              slivers: [
                if (owned.isNotEmpty) ...[
                  const SliverToBoxAdapter(child: SectionLabel('Yours')),
                  cards(owned),
                ],
                if (contributing.isNotEmpty) ...[
                  const SliverToBoxAdapter(
                    child: SectionLabel('Contributing to'),
                  ),
                  cards(contributing),
                ],
                const SliverToBoxAdapter(child: SizedBox(height: 120)),
              ],
            ),
    );
  }
}
