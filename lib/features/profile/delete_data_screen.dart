import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../shared/widgets.dart';
import '../../sync/remote_api.dart';

/// Erases a chosen part of the user's data and keeps the account.
class DeleteDataScreen extends ConsumerStatefulWidget {
  const DeleteDataScreen({super.key});

  @override
  ConsumerState<DeleteDataScreen> createState() => _DeleteDataScreenState();
}

class _DeleteDataScreenState extends ConsumerState<DeleteDataScreen> {
  DeletableData _what = DeletableData.entries;
  String? _trackId;
  DateTimeRange? _period;
  bool _deleting = false;

  Future<void> _pickPeriod() async {
    final now = DateTime.now();
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2000),
      lastDate: DateTime(now.year, now.month, now.day),
      initialDateRange: _period,
    );
    if (picked != null && mounted) setState(() => _period = picked);
  }

  Future<void> _delete() async {
    final c = Theme.of(context).colorScheme;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          _what == DeletableData.entries
              ? 'Delete these entries?'
              : 'Delete these places?',
        ),
        content: const Text('This cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: c.error,
              foregroundColor: c.onError,
            ),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;

    setState(() => _deleting = true);
    final messenger = ScaffoldMessenger.of(context);
    final period = _period;
    String message;
    try {
      final count = await ref
          .read(syncEngineProvider)
          .deleteData(
            _what,
            trackId: _trackId,
            from: period?.start,
            // The last day is included.
            to: period == null
                ? null
                : DateTime(
                    period.end.year,
                    period.end.month,
                    period.end.day + 1,
                  ),
          );
      final noun = _what == DeletableData.entries
          ? (count == 1 ? 'entry' : 'entries')
          : (count == 1 ? 'place' : 'places');
      message = count == 0
          ? 'There was nothing to delete'
          : 'Deleted $count $noun';
    } on RemoteException catch (e) {
      message = e.offline
          ? 'You are offline. Connect and try again.'
          : 'That did not work. Please try again.';
    }
    if (mounted) setState(() => _deleting = false);
    messenger.showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    final tracks = [
      ...?ref.watch(myTracksProvider).value,
      ...?ref.watch(followedTracksProvider).value?.where((t) => t.canRecord),
    ];
    final period = _period;
    final day = DateFormat.yMMMd();
    return Scaffold(
      appBar: AppBar(title: const Text('Delete some data')),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 32),
        children: [
          const SectionLabel('What'),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: SegmentedButton<DeletableData>(
              segments: const [
                ButtonSegment(
                  value: DeletableData.entries,
                  label: Text('Entries'),
                ),
                ButtonSegment(
                  value: DeletableData.places,
                  label: Text('Only places'),
                ),
              ],
              selected: {_what},
              onSelectionChanged: (s) => setState(() => _what = s.first),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              _what == DeletableData.entries
                  ? 'Your entries, with their notes and places. Other '
                        'people’s entries stay. To delete a whole track, open '
                        'it and choose Edit.'
                  : 'Where your entries were recorded. The entries stay.',
            ),
          ),
          const SectionLabel('From which track'),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: DropdownButtonFormField<String?>(
              initialValue: _trackId,
              isExpanded: true,
              items: [
                const DropdownMenuItem(child: Text('All tracks')),
                for (final t in tracks)
                  DropdownMenuItem(
                    value: t.track.id,
                    child: Text(t.track.name, overflow: TextOverflow.ellipsis),
                  ),
              ],
              onChanged: (id) => setState(() => _trackId = id),
            ),
          ),
          const SectionLabel('Recorded when'),
          ListTile(
            leading: const Icon(Icons.date_range_outlined),
            title: Text(
              period == null
                  ? 'At any time'
                  : '${day.format(period.start)} – ${day.format(period.end)}',
            ),
            trailing: period == null
                ? const Icon(Icons.chevron_right)
                : IconButton(
                    tooltip: 'Any time',
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => setState(() => _period = null),
                  ),
            onTap: _pickPeriod,
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: c.error,
                foregroundColor: c.onError,
              ),
              onPressed: _deleting ? null : _delete,
              child: Text(_deleting ? 'Deleting…' : 'Delete'),
            ),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16),
            child: Text(
              'It is erased now. Exact coordinates are kept by Stawi’s '
              'location service and are removed within 30 days.',
            ),
          ),
        ],
      ),
    );
  }
}
