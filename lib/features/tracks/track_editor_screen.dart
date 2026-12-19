import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../data/database.dart';
import '../../domain/activity_x.dart';
import '../../domain/track_types.dart';
import '../activities/activity_picker.dart';

const defaultVisibilityKey = 'default_visibility';

/// Create a track, or edit one the user owns ([trackId] set).
class TrackEditorScreen extends ConsumerStatefulWidget {
  const TrackEditorScreen({super.key, this.trackId});

  final String? trackId;

  @override
  ConsumerState<TrackEditorScreen> createState() => _TrackEditorScreenState();
}

class _TrackEditorScreenState extends ConsumerState<TrackEditorScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _description = TextEditingController();
  final _unit = TextEditingController();
  ValueType _type = ValueType.number;
  Frequency _frequency = Frequency.daily;
  TrackVisibility _visibility = TrackVisibility.personal;
  Aggregation _aggregation = Aggregation.sum;
  Activity? _activity;
  bool _inRankings = true;
  bool _cleared = false;
  bool _aggChosen = false;
  Track? _original;
  bool _loaded = false;

  bool get _isEdit => widget.trackId != null;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final db = ref.read(databaseProvider);
    if (_isEdit) {
      final t = await (db.select(
        db.tracks,
      )..where((t) => t.id.equals(widget.trackId!))).getSingleOrNull();
      if (t != null) {
        _original = t;
        _name.text = t.name;
        _description.text = t.description;
        _unit.text = t.unit;
        _type = t.valueType;
        _frequency = t.frequency;
        _visibility = t.visibility;
        _aggregation = t.aggregation;
        _inRankings = t.inRankings;
        _aggChosen = true;
        _activity = await ref
            .read(repositoryProvider)
            .activityFor(t.activityId);
      }
    } else {
      final saved = await db.readValue(defaultVisibilityKey);
      if (saved != null) _visibility = TrackVisibility.fromCode(saved);
    }
    if (mounted) setState(() => _loaded = true);
  }

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    _unit.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final repo = ref.read(repositoryProvider);
    final original = _original;
    if (original == null) {
      final track = await repo.createTrack(
        name: _name.text,
        description: _description.text,
        valueType: _type,
        unit: _type == ValueType.number ? _unit.text : '',
        frequency: _frequency,
        visibility: _visibility,
        aggregation: _aggregation,
        activityId: _activity?.id,
        inRankings: _inRankings,
      );
      if (mounted) context.pushReplacement('/track/${track.id}');
    } else {
      await repo.updateTrack(
        original.copyWith(
          name: _name.text.trim(),
          description: _description.text.trim(),
          unit: _type == ValueType.number ? _unit.text.trim() : '',
          frequency: _frequency,
          visibility: _visibility,
          aggregation: _aggregation,
          activityId: Value(
            _cleared ? null : (_activity?.id ?? original.activityId),
          ),
          inRankings: _inRankings,
        ),
      );
      if (mounted) context.pop();
    }
  }

  bool _compatible(Activity a) =>
      !_isEdit ||
      (ValueType.fromCode(a.valueType) == _type &&
          (_type != ValueType.number ||
              a.unit.trim().toLowerCase() == _unit.text.trim().toLowerCase()));

  Future<void> _pickActivity() async {
    final picked = await showActivityPicker(
      context,
      ref,
      compatible: _compatible,
      mismatch: (a) => ValueType.fromCode(a.valueType) == _type
          ? 'Different unit'
          : 'Different type',
    );
    if (picked == null || !mounted) return;
    setState(() {
      _activity = picked;
      _type = ValueType.fromCode(picked.valueType);
      _unit.text = picked.unit;
      _cleared = false;
      final allowed = allowedAggregations(_type, picked);
      if (!_aggChosen || !allowed.contains(_aggregation)) {
        _aggregation = allowed.first;
      }
    });
  }

  void _clearActivity() => setState(() {
    _activity = null;
    _cleared = true;
    final allowed = allowedAggregations(_type, null);
    if (!allowed.contains(_aggregation)) {
      _aggregation = Aggregation.defaultFor(_type);
    }
  });

  Future<void> _delete() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete this track?'),
        content: const Text(
          'Its history is removed for you and for everyone following it.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await ref.read(repositoryProvider).deleteTrack(widget.trackId!);
    if (mounted) context.go('/tracks');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = theme.colorScheme;
    if (!_loaded)
      return const Scaffold(body: Center(child: CircularProgressIndicator()));

    Widget label(String text) => Padding(
      padding: const EdgeInsets.only(top: 24, bottom: 8),
      child: Text(
        text.toUpperCase(),
        style: theme.textTheme.labelSmall?.copyWith(color: c.onSurfaceVariant),
      ),
    );

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEdit ? 'Edit track' : 'New track'),
        actions: [
          if (_isEdit)
            IconButton(
              tooltip: 'Delete track',
              icon: const Icon(Icons.delete_outline_rounded),
              onPressed: _delete,
            ),
        ],
      ),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 120),
          children: [
            TextFormField(
              controller: _name,
              autofocus: !_isEdit,
              textCapitalization: TextCapitalization.sentences,
              style: theme.textTheme.titleLarge,
              decoration: const InputDecoration(
                hintText: 'What are you tracking?',
              ),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Give it a name' : null,
            ),
            label('What are you tracking?'),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.flag_outlined),
              title: Text(_activity?.name ?? 'None (personal)'),
              trailing: _activity == null
                  ? const Icon(Icons.chevron_right_rounded)
                  : IconButton(
                      tooltip: 'Clear activity',
                      icon: const Icon(Icons.close_rounded),
                      onPressed: _clearActivity,
                    ),
              onTap: _pickActivity,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _description,
              textCapitalization: TextCapitalization.sentences,
              maxLines: 2,
              minLines: 1,
              decoration: const InputDecoration(
                hintText: 'Description (optional)',
              ),
            ),
            label('Measured as'),
            SegmentedButton<ValueType>(
              segments: [
                for (final t in ValueType.values)
                  ButtonSegment(value: t, label: Text(t.label)),
              ],
              selected: {_type},
              onSelectionChanged: _isEdit || _activity != null
                  ? null
                  : (s) => setState(() {
                      _type = s.first;
                      if (!Aggregation.allowedFor(_type)
                          .contains(_aggregation)) {
                        _aggregation = Aggregation.defaultFor(_type);
                      }
                    }),
            ),
            if (_isEdit && _activity == null)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  'The value type cannot change once a track exists.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: c.onSurfaceVariant,
                  ),
                ),
              ),
            if (_type == ValueType.number) ...[
              const SizedBox(height: 12),
              TextFormField(
                controller: _unit,
                enabled: _activity == null,
                decoration: const InputDecoration(
                  hintText: 'Unit, e.g. km, repetitions, litres',
                ),
              ),
            ],
            label('How often'),
            SegmentedButton<Frequency>(
              segments: [
                for (final f in Frequency.values)
                  ButtonSegment(value: f, label: Text(f.label)),
              ],
              selected: {_frequency},
              onSelectionChanged: (s) => setState(() => _frequency = s.first),
            ),
            label('Summarise each ${_frequency.periodNoun} as'),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final a in allowedAggregations(_type, _activity))
                  ChoiceChip(
                    label: Text(_aggregationLabel(a)),
                    selected: _aggregation == a,
                    onSelected: (_) => setState(() {
                      _aggregation = a;
                      _aggChosen = true;
                    }),
                  ),
              ],
            ),
            if (_activity != null)
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Include in anonymous rankings'),
                value: _inRankings,
                onChanged: (v) => setState(() => _inRankings = v),
              ),
            label('Who can see it'),
            RadioGroup<TrackVisibility>(
              groupValue: _visibility,
              onChanged: (v) => setState(() => _visibility = v ?? _visibility),
              child: Column(
                children: [
                  for (final v in TrackVisibility.values)
                    RadioListTile<TrackVisibility>(
                      value: v,
                      contentPadding: EdgeInsets.zero,
                      title: Text(v.label),
                      subtitle: Text(v.description),
                    ),
                ],
              ),
            ),
            if (_original != null &&
                _original!.visibility != TrackVisibility.personal &&
                _visibility == TrackVisibility.personal)
              Text(
                'Followers will lose access when you make this personal.',
                style: theme.textTheme.bodySmall?.copyWith(color: c.error),
              ),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
          child: FilledButton(
            onPressed: _save,
            child: Text(_isEdit ? 'Save changes' : 'Create track'),
          ),
        ),
      ),
    );
  }

  String _aggregationLabel(Aggregation a) => switch ((a, _type)) {
    (Aggregation.count, ValueType.boolean) => 'Times done',
    (Aggregation.average, ValueType.boolean) => 'Completion rate',
    (Aggregation.count, _) => 'Number of entries',
    _ => a.label,
  };
}
