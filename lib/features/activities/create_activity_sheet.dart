import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../data/database.dart';
import '../../domain/track_types.dart';
import '../../sync/remote_api.dart';

/// Collects what the server needs to create a shared activity. Pops the
/// created [Activity]; online only.
class CreateActivitySheet extends ConsumerStatefulWidget {
  const CreateActivitySheet({super.key, required this.name});

  final String name;

  @override
  ConsumerState<CreateActivitySheet> createState() =>
      _CreateActivitySheetState();
}

class _CreateActivitySheetState extends ConsumerState<CreateActivitySheet> {
  final _unit = TextEditingController();
  ValueType _type = ValueType.number;
  late Set<Aggregation> _aggs = _defaults(ValueType.number);
  Better _better = Better.higher;
  bool _busy = false;
  String? _error;

  static Set<Aggregation> _defaults(ValueType t) => t == ValueType.boolean
      ? {Aggregation.count}
      : {Aggregation.sum, Aggregation.average, Aggregation.max};

  @override
  void dispose() {
    _unit.dispose();
    super.dispose();
  }

  Future<void> _create() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    final repo = ref.read(repositoryProvider);
    String? error;
    Activity? created;
    try {
      created = await repo.createActivity(
        name: widget.name,
        valueType: _type,
        unit: _unit.text,
        aggregations: [
          for (final a in Aggregation.values)
            if (_aggs.contains(a)) a,
        ],
        better: _better,
      );
      if (created == null) {
        error =
            'Creating activities needs a connection. You can link it later.';
      }
    } on RemoteException catch (e) {
      error = e.permanent || e.code == '22023'
          ? 'An activity with that name already exists with a different unit.'
          : 'Could not create the activity. Try again.';
    }
    if (!mounted) return;
    if (created != null) {
      Navigator.of(context).pop(created);
    } else {
      setState(() {
        _busy = false;
        _error = error;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = theme.colorScheme;
    Widget label(String text) => Padding(
      padding: const EdgeInsets.only(top: 16, bottom: 8),
      child: Text(
        text.toUpperCase(),
        style: theme.textTheme.labelSmall?.copyWith(color: c.onSurfaceVariant),
      ),
    );
    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        16,
        20,
        16 + MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.name, style: theme.textTheme.titleLarge),
            label('Measured as'),
            SegmentedButton<ValueType>(
              segments: [
                for (final t in ValueType.values)
                  ButtonSegment(value: t, label: Text(t.label)),
              ],
              selected: {_type},
              onSelectionChanged: (s) => setState(() {
                _type = s.first;
                _aggs = _defaults(_type);
              }),
            ),
            if (_type == ValueType.number) ...[
              const SizedBox(height: 12),
              TextField(
                controller: _unit,
                decoration: const InputDecoration(
                  hintText: 'Unit, e.g. km, repetitions, litres',
                ),
              ),
            ],
            label('Ways of adding up'),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final a in Aggregation.allowedFor(_type))
                  FilterChip(
                    label: Text(a.label),
                    selected: _aggs.contains(a),
                    onSelected: (on) => setState(() {
                      final next = {..._aggs};
                      on ? next.add(a) : next.remove(a);
                      if (next.isNotEmpty) _aggs = next;
                    }),
                  ),
              ],
            ),
            label('Better is'),
            SegmentedButton<Better>(
              segments: const [
                ButtonSegment(value: Better.higher, label: Text('Higher')),
                ButtonSegment(value: Better.lower, label: Text('Lower')),
                ButtonSegment(value: Better.none, label: Text('Neither')),
              ],
              selected: {_better},
              onSelectionChanged: (s) => setState(() => _better = s.first),
            ),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Text(_error!, style: TextStyle(color: c.error)),
              ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _busy ? null : _create,
                child: const Text('Create activity'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
