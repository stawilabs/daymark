import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../data/database.dart';
import '../../domain/track_types.dart';
import '../../domain/values.dart';
import '../location/location_disclosure.dart';

/// Records a new entry, or corrects [existing]. Saves locally and closes
/// at once; syncing happens in the background.
///
/// Once the sheet has closed, a newly recorded entry may prompt for the
/// location setting (first time only) and then gets its place captured in
/// the background. Neither delays or can fail the save.
Future<void> showEntrySheet(
  BuildContext context,
  WidgetRef ref,
  Track track, {
  Entry? existing,
}) async {
  // Read before any await: the caller may be gone once the sheet closes.
  final capture = ref.read(locationCaptureProvider);
  final recorded = await showModalBottomSheet<Entry>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => EntrySheet(track: track, existing: existing),
  );
  if (recorded == null || !context.mounted) return;
  await maybeAskForLocation(context, ref, capture: capture);
  unawaited(capture.captureFor(recorded));
}

class EntrySheet extends ConsumerStatefulWidget {
  const EntrySheet({super.key, required this.track, this.existing});

  final Track track;
  final Entry? existing;

  @override
  ConsumerState<EntrySheet> createState() => _EntrySheetState();
}

class _EntrySheetState extends ConsumerState<EntrySheet> {
  late final TextEditingController _number;
  late final TextEditingController _hours;
  late final TextEditingController _minutes;
  late final TextEditingController _note;
  late bool _yes;
  late DateTime _when;
  String? _error;

  /// The server rejects entry values beyond this.
  static const _maxValue = 1e12;

  ValueType get _type => widget.track.valueType;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    final v = e?.value;
    _number = TextEditingController(
      text: v != null && _type == ValueType.number ? _plain(v) : '',
    );
    final d = Duration(seconds: (v ?? 0).round());
    _hours = TextEditingController(
      text: e != null && _type == ValueType.duration && d.inHours > 0
          ? '${d.inHours}'
          : '',
    );
    _minutes = TextEditingController(
      text: e != null && _type == ValueType.duration
          ? '${d.inMinutes.remainder(60)}'
          : '',
    );
    _note = TextEditingController(text: e?.note ?? '');
    _yes = v == null ? true : v >= 0.5;
    _when = e?.recordedAt.toLocal() ?? DateTime.now();
  }

  @override
  void dispose() {
    _number.dispose();
    _hours.dispose();
    _minutes.dispose();
    _note.dispose();
    super.dispose();
  }

  static String _plain(double v) =>
      v == v.roundToDouble() ? v.toInt().toString() : v.toString();

  double? _value() {
    switch (_type) {
      case ValueType.number:
        return double.tryParse(_number.text.trim().replaceAll(',', '.'));
      case ValueType.boolean:
        return Values.fromBool(_yes);
      case ValueType.duration:
        final h = int.tryParse(
          _hours.text.trim().isEmpty ? '0' : _hours.text.trim(),
        );
        final m = int.tryParse(
          _minutes.text.trim().isEmpty ? '0' : _minutes.text.trim(),
        );
        if (h == null || m == null || (h == 0 && m == 0)) return null;
        return Values.fromDuration(Duration(hours: h, minutes: m));
    }
  }

  Future<void> _save() async {
    final value = _value();
    if (value == null) {
      setState(
        () => _error = _type == ValueType.duration
            ? 'Enter hours or minutes'
            : 'Enter a number',
      );
      return;
    }
    if (!value.isFinite || value.abs() > _maxValue) {
      setState(() => _error = 'That number is too large');
      return;
    }
    final repo = ref.read(repositoryProvider);
    final existing = widget.existing;
    Entry? recorded;
    if (existing == null) {
      recorded = await repo.recordEntry(
        trackId: widget.track.id,
        value: value,
        recordedAt: _when,
        note: _note.text,
      );
    } else {
      await repo.correctEntry(
        existing,
        value: value,
        recordedAt: _when,
        note: _note.text,
      );
    }
    if (mounted) Navigator.of(context).pop(recorded);
  }

  Future<void> _pickWhen() async {
    final now = DateTime.now();
    final date = await showDatePicker(
      context: context,
      initialDate: _when,
      firstDate: DateTime(now.year - 10),
      lastDate: now,
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_when),
    );
    if (!mounted) return;
    setState(() {
      _when = DateTime(
        date.year,
        date.month,
        date.day,
        time?.hour ?? _when.hour,
        time?.minute ?? _when.minute,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = theme.colorScheme;
    final isEdit = widget.existing != null;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        0,
        20,
        20 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            isEdit ? 'Correct entry' : widget.track.name,
            style: theme.textTheme.headlineSmall,
          ),
          if (!isEdit && widget.track.description.isNotEmpty)
            Text(
              widget.track.description,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: c.onSurfaceVariant,
              ),
            ),
          const SizedBox(height: 20),
          switch (_type) {
            ValueType.number => TextField(
              controller: _number,
              autofocus: true,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
                signed: true,
              ),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[-0-9.,]')),
              ],
              style: theme.textTheme.displaySmall,
              decoration: InputDecoration(
                hintText: '0',
                suffixText: widget.track.unit,
                errorText: _error,
              ),
              onSubmitted: (_) => _save(),
            ),
            ValueType.boolean => SegmentedButton<bool>(
              segments: const [
                ButtonSegment(
                  value: true,
                  label: Text('Yes'),
                  icon: Icon(Icons.check_rounded),
                ),
                ButtonSegment(
                  value: false,
                  label: Text('No'),
                  icon: Icon(Icons.close_rounded),
                ),
              ],
              selected: {_yes},
              onSelectionChanged: (s) => setState(() => _yes = s.first),
              style: SegmentedButton.styleFrom(
                minimumSize: const Size.fromHeight(56),
              ),
            ),
            ValueType.duration => Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _hours,
                    autofocus: true,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    style: theme.textTheme.headlineMedium,
                    decoration: const InputDecoration(
                      hintText: '0',
                      suffixText: 'h',
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextField(
                    controller: _minutes,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    style: theme.textTheme.headlineMedium,
                    decoration: InputDecoration(
                      hintText: '0',
                      suffixText: 'min',
                      errorText: _error,
                    ),
                  ),
                ),
              ],
            ),
          },
          const SizedBox(height: 12),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.schedule_rounded),
            title: const Text('When'),
            subtitle: Text(DateFormat('EEE d MMM, HH:mm').format(_when)),
            trailing: const Icon(Icons.edit_calendar_outlined),
            onTap: _pickWhen,
          ),
          TextField(
            controller: _note,
            minLines: 1,
            maxLines: 3,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(hintText: 'Note (optional)'),
          ),
          const SizedBox(height: 20),
          FilledButton(
            onPressed: _save,
            child: Text(isEdit ? 'Save correction' : 'Record'),
          ),
        ],
      ),
    );
  }
}
