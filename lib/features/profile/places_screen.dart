import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../data/track_repository.dart';
import '../../domain/values.dart';
import '../../shared/widgets.dart';

String _town(PlacedEntry p) => p.entry.placeTown ?? p.entry.placeCountry ?? '';

String _where(PlacedEntry p) => [
  if (p.entry.placeTown != null) p.entry.placeTown!,
  if (p.entry.placeCountry != null) p.entry.placeCountry!,
].join(', ');

/// Where my entries were recorded, newest first, by local day.
class PlacesScreen extends ConsumerWidget {
  const PlacesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final items = ref.watch(placedEntriesProvider).value ?? const [];

    final children = <Widget>[];
    // Entries are newest first; a travel line goes between two day groups,
    // reading older -> newer.
    final groups = <DateTime, List<PlacedEntry>>{};
    for (final p in items) {
      final l = p.entry.recordedAt.toLocal();
      (groups[DateTime(l.year, l.month, l.day)] ??= []).add(p);
    }
    final days = groups.keys.toList();
    for (var i = 0; i < days.length; i++) {
      final day = days[i];
      final rows = groups[day]!;
      children.add(SectionLabel(DateFormat.MMMEd().format(day)));
      for (final p in rows) {
        children.add(
          ListTile(
            title: Text(
              '${_where(p)} · ${p.track.name} '
              '${Values.format(p.entry.value, p.track.valueType)} · '
              '${DateFormat.Hm().format(p.entry.recordedAt.toLocal())}',
            ),
          ),
        );
      }
      if (i + 1 < days.length) {
        // Older day's latest place to this day's earliest.
        final from = _town(groups[days[i + 1]]!.first);
        final to = _town(rows.last);
        if (from != to && from.isNotEmpty && to.isNotEmpty) {
          children.add(
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
              child: Text(
                '$from → $to',
                style: theme.textTheme.labelMedium?.copyWith(
                  color: theme.colorScheme.primary,
                ),
              ),
            ),
          );
        }
      }
    }

    return Scaffold(
      appBar: AppBar(title: const Text('My places')),
      body: items.isEmpty
          ? const EmptyState(
              icon: Icons.place_outlined,
              title: 'No places yet',
              message: 'Entries you record with location on will appear here.',
            )
          : ListView(children: children),
    );
  }
}
