import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/database.dart';
import '../../data/track_repository.dart';
import '../../shared/widgets.dart';
import 'entry_sheet.dart';
import 'history_chart.dart';
import 'share_sheet.dart';
import 'track_summary.dart';

/// A track at a glance: what it is, its value for the current period,
/// and a one-tap way to record.
class TrackCard extends ConsumerWidget {
  const TrackCard({
    super.key,
    required this.view,
    required this.entries,
    this.owner,
  });

  final TrackView view;
  final List<Entry> entries;

  /// Shown for tracks the user follows rather than owns.
  final Person? owner;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final c = theme.colorScheme;
    final summary = TrackSummary(view.track, entries);
    final latest = summary.latest;
    final streak = summary.streakText;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => context.push('/track/${view.track.id}'),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 16, 10, 16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      view.track.name,
                      style: theme.textTheme.titleMedium,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      owner != null
                          ? '${personName(owner)} · ${summary.subtitle}'
                          : summary.subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: c.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Flexible(
                          child: Text(
                            summary.currentText,
                            style: theme.textTheme.displaySmall?.copyWith(
                              fontSize: 34,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.fade,
                            softWrap: false,
                          ),
                        ),
                        if (summary.current != null &&
                            summary.unitText.isNotEmpty) ...[
                          const SizedBox(width: 6),
                          Text(
                            summary.unitText,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: c.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ],
                    ),
                    Text(
                      latest == null
                          ? 'No entries yet'
                          : '${summary.periodCaption} · last ${relativeTime(latest.recordedAt).toLowerCase()}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: c.onSurfaceVariant,
                      ),
                    ),
                    if (streak != null) ...[
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Icon(
                            Icons.local_fire_department_rounded,
                            size: 16,
                            color: c.tertiary,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            streak,
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: c.tertiary,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (view.isOwner)
                        IconButton(
                          tooltip: 'Share ${view.track.name}',
                          onPressed: () => showShareSheet(context, view.track),
                          icon: const Icon(Icons.share_rounded),
                        ),
                      if (view.canRecord)
                        IconButton.filled(
                          tooltip: 'Record ${view.track.name}',
                          onPressed: () =>
                              showEntrySheet(context, ref, view.track),
                          icon: const Icon(Icons.add_rounded),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: Sparkline(series: summary.series()),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
