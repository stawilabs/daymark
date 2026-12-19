import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../data/database.dart';
import '../../data/track_repository.dart';
import '../../domain/track_types.dart';
import '../../domain/values.dart';
import '../../shared/widgets.dart';
import '../tracks/track_card.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final c = theme.colorScheme;
    final mine = ref.watch(myTracksProvider).value ?? const <TrackView>[];
    final following =
        ref.watch(followedTracksProvider).value ?? const <TrackView>[];
    final followers = ref.watch(followerCountProvider).value ?? 0;
    final entries =
        ref.watch(entriesByTrackProvider(trackIdsKey(mine))).value ??
        const <String, List<Entry>>{};
    final activity =
        ref.watch(activityProvider).value ?? const <ActivityItem>[];

    return Scaffold(
      body: RefreshIndicator(
        onRefresh: () => ref.read(syncEngineProvider).sync(),
        child: CustomScrollView(
          slivers: [
            SliverAppBar(
              pinned: true,
              title: const Text('Daymark'),
              actions: const [SyncIndicator()],
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
              sliver: SliverList.list(
                children: [
                  Text(
                    DateFormat('EEEE, d MMMM').format(DateTime.now()),
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: c.onSurfaceVariant,
                    ),
                  ),
                  Text('Your overview', style: theme.textTheme.headlineMedium),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      Expanded(
                        child: StatTile(
                          label: 'Active tracks',
                          value: mine.length,
                        ),
                      ),
                      Expanded(
                        child: StatTile(label: 'Followers', value: followers),
                      ),
                      Expanded(
                        child: StatTile(
                          label: 'Following',
                          value: following.length,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            SliverToBoxAdapter(
              child: SectionLabel(
                'Your tracks',
                trailing: TextButton.icon(
                  onPressed: () => context.push('/tracks/new'),
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: const Text('New'),
                ),
              ),
            ),
            if (mine.isEmpty)
              SliverToBoxAdapter(
                child: EmptyState(
                  icon: Icons.insights_rounded,
                  title: 'Track anything',
                  message:
                      'Push-ups, savings, sleep, litres of milk. If it has a value, '
                      'you can track it, share it and follow it over time.',
                  action: FilledButton(
                    onPressed: () => context.push('/tracks/new'),
                    child: const Text('Create your first track'),
                  ),
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                sliver: SliverList.separated(
                  itemCount: mine.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (_, i) => TrackCard(
                    view: mine[i],
                    entries: entries[mine[i].track.id] ?? const [],
                  ),
                ),
              ),
            if (activity.isNotEmpty) ...[
              const SliverToBoxAdapter(
                child: SectionLabel('From people you follow'),
              ),
              SliverList.builder(
                itemCount: activity.length,
                itemBuilder: (_, i) => _ActivityTile(item: activity[i]),
              ),
            ],
            const SliverToBoxAdapter(child: SizedBox(height: 32)),
          ],
        ),
      ),
    );
  }
}

class _ActivityTile extends StatelessWidget {
  const _ActivityTile({required this.item});

  final ActivityItem item;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final t = item.track;
    final value = Values.format(item.entry.value, t.valueType);
    final unit = t.valueType == ValueType.number ? ' ${t.unit}' : '';
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 20),
      leading: PersonAvatar(person: item.person),
      title: Text.rich(
        TextSpan(
          children: [
            TextSpan(
              text: personName(item.person),
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            TextSpan(text: ' · ${t.name}'),
          ],
        ),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      subtitle: Text(relativeTime(item.entry.recordedAt)),
      trailing: Text(
        '$value$unit',
        style: theme.textTheme.titleMedium?.copyWith(
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
      onTap: () => context.push('/track/${t.id}'),
    );
  }
}
