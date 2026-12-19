import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../data/database.dart';
import '../../domain/activity_x.dart';
import 'create_activity_sheet.dart';

/// Full-screen search over the shared activities. Returns the chosen (or
/// freshly created) activity, or null when dismissed.
///
/// Activities for which [compatible] is false are shown greyed out with
/// "Different unit" and cannot be chosen.
Future<Activity?> showActivityPicker(
  BuildContext context,
  WidgetRef ref, {
  String? initialQuery,
  bool Function(Activity)? compatible,
  String Function(Activity)? mismatch,
}) {
  return Navigator.of(context).push<Activity>(
    MaterialPageRoute(
      fullscreenDialog: true,
      builder: (_) => _ActivityPicker(
        initialQuery: initialQuery,
        compatible: compatible,
        mismatch: mismatch,
      ),
    ),
  );
}

class _ActivityPicker extends ConsumerStatefulWidget {
  const _ActivityPicker({this.initialQuery, this.compatible, this.mismatch});

  final String? initialQuery;
  final bool Function(Activity)? compatible;
  final String Function(Activity)? mismatch;

  @override
  ConsumerState<_ActivityPicker> createState() => _ActivityPickerState();
}

class _ActivityPickerState extends ConsumerState<_ActivityPicker> {
  late final _query = TextEditingController(text: widget.initialQuery ?? '');

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  Future<void> _create(String name) async {
    final created = await showModalBottomSheet<Activity>(
      context: context,
      isScrollControlled: true,
      builder: (_) => CreateActivitySheet(name: name),
    );
    if (created != null && mounted) Navigator.of(context).pop(created);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final stream = ref.watch(repositoryProvider).watchActivities();
    return Scaffold(
      appBar: AppBar(
        title: TextField(
          controller: _query,
          autofocus: true,
          decoration: const InputDecoration(
            hintText: 'Search activities',
            border: InputBorder.none,
          ),
          onChanged: (_) => setState(() {}),
        ),
      ),
      body: StreamBuilder<List<Activity>>(
        stream: stream,
        builder: (context, snap) {
          final all = snap.data ?? const <Activity>[];
          final query = _query.text.trim();
          final lower = query.toLowerCase();
          final key = activityNameKey(query);
          final matches = [
            for (final a in all)
              if (query.isEmpty ||
                  a.name.toLowerCase().contains(lower) ||
                  (key.isNotEmpty && a.nameKey.contains(key)))
                a,
          ];
          // Curated first; watchActivities already orders by name.
          final ordered = [
            ...matches.where((a) => a.status == 'curated'),
            ...matches.where((a) => a.status != 'curated'),
          ];
          final exact = query.isEmpty
              ? null
              : all.where((a) => a.nameKey == key).firstOrNull;

          return ListView(
            children: [
              if (exact != null &&
                  exact.name.toLowerCase() != lower &&
                  _usable(exact))
                ListTile(
                  leading: const Icon(Icons.lightbulb_outline_rounded),
                  title: Text('Did you mean ${exact.name}?'),
                  onTap: () => Navigator.of(context).pop(exact),
                ),
              for (final a in ordered) _tile(theme, a),
              if (query.isNotEmpty)
                ListTile(
                  leading: const Icon(Icons.add_rounded),
                  title: Text('Create "$query"'),
                  onTap: () => _create(query),
                ),
            ],
          );
        },
      ),
    );
  }

  bool _usable(Activity a) => widget.compatible?.call(a) ?? true;

  Widget _tile(ThemeData theme, Activity a) {
    final ok = _usable(a);
    final unit = a.unit.isEmpty ? '' : ' - ${a.unit}';
    return ListTile(
      enabled: ok,
      title: Text(a.name),
      subtitle: Text(
        ok
            ? '${a.status == 'curated' ? 'Curated' : 'Community'}$unit'
            : widget.mismatch?.call(a) ?? 'Different unit',
      ),
      onTap: ok ? () => Navigator.of(context).pop(a) : null,
    );
  }
}
