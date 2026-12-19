import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../data/database.dart';
import '../../data/track_repository.dart';
import '../../domain/activity_x.dart';
import '../../domain/track_types.dart';
import '../../domain/values.dart';
import '../../shared/widgets.dart';
import '../moderation/moderation_actions.dart';
import '../rankings/ranking_card.dart';
import 'entry_sheet.dart';
import 'history_chart.dart';
import 'share_sheet.dart';
import 'track_summary.dart';

class TrackDetailScreen extends ConsumerWidget {
  const TrackDetailScreen({super.key, required this.trackId});

  final String trackId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final view = ref.watch(trackViewProvider(trackId));
    return view.when(
      loading: () =>
          const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (e, _) => Scaffold(
        appBar: AppBar(),
        body: Center(child: Text('$e')),
      ),
      data: (v) => v == null || v.track.deletedAt != null
          ? Scaffold(
              appBar: AppBar(),
              body: const EmptyState(
                icon: Icons.visibility_off_outlined,
                title: 'Track unavailable',
                message: 'It was deleted, or you no longer have access to it.',
              ),
            )
          : _TrackDetail(view: v),
    );
  }
}

class _TrackDetail extends ConsumerStatefulWidget {
  const _TrackDetail({required this.view});

  final TrackView view;

  @override
  ConsumerState<_TrackDetail> createState() => _TrackDetailState();
}

class _TrackDetailState extends ConsumerState<_TrackDetail> {
  Aggregation? _viewAs;

  TrackView get view => widget.view;
  Track get track => view.track;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = theme.colorScheme;
    final entries =
        ref.watch(trackEntriesProvider(track.id)).value ?? const <Entry>[];
    final people = ref.watch(peopleProvider).value ?? const <String, Person>{};
    final members =
        ref.watch(trackMembersProvider(track.id)).value ?? const <Member>[];
    final me = ref.watch(meProvider);
    final activity = ref.watch(activityForProvider(track.activityId)).value;
    final options = allowedAggregations(track.valueType, activity);
    final viewAs = options.contains(_viewAs) ? _viewAs! : track.aggregation;
    final summary = TrackSummary(track, entries, viewAs: viewAs);
    // Totals still count a blocked person's entries, as they do for the group.
    final blocked = ref.watch(blockedIdsProvider);
    final contributions = [
      for (final part in summary.contributions)
        if (!blocked.contains(part.key)) part,
    ];
    final history = blocked.isEmpty
        ? entries
        : [
            for (final e in entries)
              if (!blocked.contains(e.recordedBy)) e,
          ];
    final followers = members.where((m) => m.role != MemberRole.owner).length;
    final isGroup =
        members.any((m) => m.role == MemberRole.contributor) ||
        entries.any((e) => e.recordedBy != track.ownerId);

    return Scaffold(
      appBar: AppBar(
        actions: [
          if (view.isOwner) ...[
            TextButton.icon(
              icon: const Icon(Icons.share_rounded),
              label: const Text('Share'),
              onPressed: () => showShareSheet(context, track),
            ),
            IconButton(
              tooltip: 'Edit track',
              icon: const Icon(Icons.tune_rounded),
              onPressed: () => context.push('/track/${track.id}/edit'),
            ),
          ] else
            ModerationMenu(
              personId: track.ownerId,
              personName: personName(people[track.ownerId]),
              trackId: track.id,
              onBlocked: () {
                if (context.mounted) context.pop();
              },
              actions: [
                if (view.myRole != null) ...[
                  CheckedPopupMenuItem(
                    value: () => ref
                        .read(repositoryProvider)
                        .setNotifications(track.id, !view.notificationsOn),
                    checked: view.notificationsOn,
                    child: const Text('Notify me of new entries'),
                  ),
                  PopupMenuItem(
                    value: () async {
                      await ref.read(repositoryProvider).unfollow(track.id);
                      if (context.mounted) context.pop();
                    },
                    child: Text(
                      view.myRole == MemberRole.contributor
                          ? 'Leave group'
                          : 'Unfollow',
                    ),
                  ),
                ],
              ],
            ),
        ],
      ),
      floatingActionButton: view.canRecord
          ? FloatingActionButton.extended(
              onPressed: () => showEntrySheet(context, ref, track),
              icon: const Icon(Icons.add_rounded),
              label: const Text('Record'),
            )
          : null,
      body: CustomScrollView(
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 0),
            sliver: SliverList.list(
              children: [
                Text(track.name, style: theme.textTheme.headlineMedium),
                const SizedBox(height: 4),
                Text(
                  [
                    if (!view.isOwner)
                      'by ${personName(people[track.ownerId])}',
                    summary.subtitle,
                    track.visibility.label,
                  ].join(' · '),
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: c.onSurfaceVariant,
                  ),
                ),
                if (track.description.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(track.description, style: theme.textTheme.bodyMedium),
                ],
                const SizedBox(height: 24),
                Text(
                  summary.periodCaption.toUpperCase(),
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: c.onSurfaceVariant,
                  ),
                ),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Flexible(
                      child: Text(
                        summary.currentText,
                        style: theme.textTheme.displayLarge?.copyWith(
                          fontSize: 64,
                        ),
                        maxLines: 1,
                      ),
                    ),
                    if (summary.current != null &&
                        summary.unitText.isNotEmpty) ...[
                      const SizedBox(width: 8),
                      Text(
                        summary.unitText,
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: c.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ],
                ),
                Wrap(
                  spacing: 16,
                  children: [
                    if (summary.streakWithBestText case final streak?)
                      _Fact(
                        icon: Icons.local_fire_department_outlined,
                        text: streak,
                      ),
                    if (view.isOwner &&
                        track.visibility != TrackVisibility.personal)
                      _Fact(
                        icon: Icons.people_outline_rounded,
                        text:
                            '$followers ${followers == 1 ? 'person' : 'people'}',
                      ),
                    if (track.dirty)
                      const _Fact(
                        icon: Icons.cloud_upload_outlined,
                        text: 'Not synced yet',
                      ),
                  ],
                ),
                if (options.length > 1) ...[
                  const SizedBox(height: 16),
                  Text(
                    'VIEW AS',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: c.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 4),
                  SizedBox(
                    width: double.infinity,
                    child: SegmentedButton<Aggregation>(
                      showSelectedIcon: false,
                      segments: [
                        for (final a in options)
                          ButtonSegment(value: a, label: Text(a.label)),
                      ],
                      selected: {viewAs},
                      onSelectionChanged: (s) =>
                          setState(() => _viewAs = s.first),
                    ),
                  ),
                ],
                const SizedBox(height: 20),
                HistoryChart(summary: summary),
              ],
            ),
          ),
          if (activity != null &&
              track.inRankings &&
              (view.myRole == MemberRole.owner ||
                  view.myRole == MemberRole.contributor))
            SliverToBoxAdapter(
              child: RankingCard(
                track: track,
                activity: activity,
                aggregation: viewAs,
              ),
            ),
          if (isGroup && contributions.isNotEmpty) ...[
            const SliverToBoxAdapter(child: SectionLabel('Group this period')),
            SliverList.builder(
              itemCount: contributions.length,
              itemBuilder: (context, i) {
                final part = contributions[i];
                final person = people[part.key];
                return ListTile(
                  leading: PersonAvatar(person: person),
                  title: Text(part.key == me ? 'You' : personName(person)),
                  trailing: Text(
                    Values.formatAggregate(part.value, track.valueType, viewAs),
                    style: theme.textTheme.titleMedium,
                  ),
                );
              },
            ),
          ],
          SliverToBoxAdapter(
            child: SectionLabel(
              'History',
              trailing: Text(
                '${history.length} ${history.length == 1 ? 'entry' : 'entries'}',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: c.onSurfaceVariant,
                ),
              ),
            ),
          ),
          if (history.isEmpty)
            SliverToBoxAdapter(
              child: EmptyState(
                icon: Icons.edit_note_rounded,
                title: 'Nothing recorded yet',
                message: view.canRecord
                    ? 'Record the first measurement. It is saved on this device right away.'
                    : 'Entries appear here as they are recorded.',
              ),
            )
          else
            SliverList.builder(
              itemCount: history.length,
              itemBuilder: (context, i) => _EntryTile(
                entry: history[i],
                track: track,
                person: people[history[i].recordedBy],
                mine: history[i].recordedBy == me,
                showAuthor: isGroup,
              ),
            ),
          const SliverToBoxAdapter(child: SizedBox(height: 120)),
        ],
      ),
    );
  }
}

class _Fact extends StatelessWidget {
  const _Fact({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: c.onSurfaceVariant),
          const SizedBox(width: 4),
          Text(
            text,
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(color: c.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}

class _EntryTile extends ConsumerWidget {
  const _EntryTile({
    required this.entry,
    required this.track,
    required this.person,
    required this.mine,
    required this.showAuthor,
  });

  final Entry entry;
  final Track track;
  final Person? person;
  final bool mine;
  final bool showAuthor;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final c = theme.colorScheme;
    final subtitle = [
      relativeTime(entry.recordedAt),
      if (showAuthor) mine ? 'you' : personName(person),
      if (mine && entry.placeTown != null) entry.placeTown!,
      if (entry.note != null) entry.note!,
    ].join(' · ');

    final tile = ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 20),
      title: Text(
        '${Values.format(entry.value, track.valueType)}'
        '${track.valueType == ValueType.number && track.unit.isNotEmpty ? ' ${track.unit}' : ''}',
        style: theme.textTheme.titleMedium?.copyWith(
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
      subtitle: Text(subtitle, maxLines: 2, overflow: TextOverflow.ellipsis),
      trailing: entry.dirty
          ? Icon(
              Icons.cloud_upload_outlined,
              size: 18,
              color: c.onSurfaceVariant,
            )
          : mine
          ? null
          : ModerationMenu(
              personId: entry.recordedBy,
              personName: personName(person),
              entryId: entry.id,
              onBlocked: () {
                // Blocking the owner takes the whole track away.
                if (entry.recordedBy == track.ownerId && context.mounted) {
                  context.pop();
                }
              },
            ),
      onTap: mine
          ? () => showEntrySheet(context, ref, track, existing: entry)
          : null,
    );

    if (!mine) return tile;
    return Dismissible(
      key: ValueKey(entry.id),
      direction: DismissDirection.endToStart,
      background: Container(
        color: c.errorContainer,
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Icon(Icons.delete_outline_rounded, color: c.onErrorContainer),
      ),
      onDismissed: (_) async {
        final repo = ref.read(repositoryProvider);
        final messenger = ScaffoldMessenger.of(context);
        await repo.deleteEntry(entry);
        messenger.showSnackBar(
          SnackBar(
            content: const Text('Entry deleted'),
            action: SnackBarAction(
              label: 'Undo',
              onPressed: () => repo.recordEntry(
                trackId: entry.trackId,
                value: entry.value,
                recordedAt: entry.recordedAt,
                note: entry.note,
              ),
            ),
          ),
        );
      },
      child: tile,
    );
  }
}
