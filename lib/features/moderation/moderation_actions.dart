import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../domain/report_reason.dart';

/// The menu on anything another person made: report it, or block them.
class ModerationMenu extends ConsumerWidget {
  const ModerationMenu({
    super.key,
    required this.personId,
    required this.personName,
    this.trackId,
    this.entryId,
    this.onBlocked,
    this.actions = const [],
  });

  final String personId;
  final String personName;

  /// What is reported: the entry, else the track, else the person.
  final String? trackId;
  final String? entryId;

  /// Called after the person is blocked, when the screen may have to close.
  final VoidCallback? onBlocked;

  /// Other things to do here, listed first.
  final List<PopupMenuEntry<VoidCallback>> actions;

  String get _what => entryId != null
      ? 'entry'
      : trackId != null
      ? 'track'
      : 'person';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return PopupMenuButton<VoidCallback>(
      tooltip: 'More',
      icon: const Icon(Icons.more_vert_rounded),
      onSelected: (action) => action(),
      itemBuilder: (_) => [
        ...actions,
        if (actions.isNotEmpty) const PopupMenuDivider(),
        PopupMenuItem(
          value: () => showReportSheet(
            context,
            what: _what,
            personId: personId,
            personName: personName,
            trackId: entryId == null ? trackId : null,
            entryId: entryId,
            onBlocked: onBlocked,
          ),
          child: Text('Report $_what'),
        ),
        PopupMenuItem(
          value: () => confirmBlock(
            context,
            ref,
            personId,
            personName,
            onBlocked: onBlocked,
          ),
          child: Text('Block $personName'),
        ),
      ],
    );
  }
}

Future<void> confirmBlock(
  BuildContext context,
  WidgetRef ref,
  String personId,
  String personName, {
  VoidCallback? onBlocked,
}) async {
  final repo = ref.read(repositoryProvider);
  final messenger = ScaffoldMessenger.of(context);
  final ok = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text('Block $personName?'),
      content: const Text(
        'You will not see each other\'s tracks or be able to follow or invite '
        'each other. In groups you are both in, their entries are hidden from '
        'you. They are not told.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, true),
          child: const Text('Block'),
        ),
      ],
    ),
  );
  if (ok != true) return;
  await repo.block(personId, personName);
  messenger.showSnackBar(SnackBar(content: Text('$personName is blocked')));
  onBlocked?.call();
}

Future<void> showReportSheet(
  BuildContext context, {
  required String what,
  required String personId,
  required String personName,
  String? trackId,
  String? entryId,
  VoidCallback? onBlocked,
}) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  showDragHandle: true,
  builder: (_) => _ReportSheet(
    what: what,
    personId: personId,
    personName: personName,
    trackId: trackId,
    entryId: entryId,
    onBlocked: onBlocked,
  ),
);

class _ReportSheet extends ConsumerStatefulWidget {
  const _ReportSheet({
    required this.what,
    required this.personId,
    required this.personName,
    this.trackId,
    this.entryId,
    this.onBlocked,
  });

  final String what;
  final String personId;
  final String personName;
  final String? trackId;
  final String? entryId;
  final VoidCallback? onBlocked;

  @override
  ConsumerState<_ReportSheet> createState() => _ReportSheetState();
}

class _ReportSheetState extends ConsumerState<_ReportSheet> {
  final _details = TextEditingController();
  ReportReason? _reason;
  bool _block = false;

  @override
  void dispose() {
    _details.dispose();
    super.dispose();
  }

  Future<void> _send(ReportReason reason) async {
    final repo = ref.read(repositoryProvider);
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    await repo.report(
      trackId: widget.trackId,
      entryId: widget.entryId,
      userId: widget.trackId == null && widget.entryId == null
          ? widget.personId
          : null,
      reason: reason,
      details: _details.text,
    );
    if (_block) await repo.block(widget.personId, widget.personName);
    navigator.pop();
    messenger.showSnackBar(
      const SnackBar(content: Text('Thank you. We will review your report.')),
    );
    if (_block) widget.onBlocked?.call();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final reason = _reason;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        children: [
          Text(
            'Report this ${widget.what}',
            style: theme.textTheme.headlineSmall,
          ),
          const SizedBox(height: 4),
          Text(
            'Our team sees what you report. ${widget.personName} is not told who reported it.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 8),
          RadioGroup<ReportReason>(
            groupValue: reason,
            onChanged: (r) => setState(() => _reason = r),
            child: Column(
              children: [
                for (final r in ReportReason.values)
                  RadioListTile(
                    contentPadding: EdgeInsets.zero,
                    dense: true,
                    value: r,
                    title: Text(r.label),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _details,
            maxLength: 1000,
            maxLines: 3,
            minLines: 1,
            decoration: const InputDecoration(
              hintText: 'Anything we should know? (optional)',
            ),
          ),
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            title: Text('Also block ${widget.personName}'),
            value: _block,
            onChanged: (v) => setState(() => _block = v ?? false),
          ),
          const SizedBox(height: 8),
          FilledButton(
            onPressed: reason == null ? null : () => _send(reason),
            child: const Text('Send report'),
          ),
        ],
      ),
    );
  }
}
