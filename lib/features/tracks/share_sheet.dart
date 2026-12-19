import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../../app/providers.dart';
import '../../core/env.dart';
import '../../data/database.dart';
import '../../domain/track_types.dart';
import '../../shared/widgets.dart';
import '../../sync/remote_api.dart';
import '../moderation/moderation_actions.dart';

Future<void> showShareSheet(BuildContext context, Track track) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => ShareSheet(track: track),
    );

/// The owner decides who sees a track: a link for followers or
/// contributors, or adding people by name.
class ShareSheet extends ConsumerStatefulWidget {
  const ShareSheet({super.key, required this.track});

  final Track track;

  @override
  ConsumerState<ShareSheet> createState() => _ShareSheetState();
}

class _ShareSheetState extends ConsumerState<ShareSheet> {
  MemberRole _role = MemberRole.follower;
  final _search = TextEditingController();
  List<PersonResult> _results = const [];
  String? _searchError;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _makeShared() async {
    final repo = ref.read(repositoryProvider);
    await repo.updateTrack(
      widget.track.copyWith(visibility: TrackVisibility.shared),
    );
  }

  Future<void> _shareLink(Track track) async {
    final invitation = await ref
        .read(repositoryProvider)
        .createInvitation(track.id, role: _role);
    final link = '${Env.shareLinkBase}/join/${invitation.inviteCode}';
    final verb = _role == MemberRole.contributor ? 'Track with me' : 'Follow';
    final text =
        '$verb "${track.name}" on Daymark: $link\n'
        'Or enter code ${invitation.inviteCode} in the app.';
    if (!mounted) return;
    final box = context.findRenderObject() as RenderBox?;
    final result = await SharePlus.instance.share(
      ShareParams(
        text: text,
        subject: track.name,
        sharePositionOrigin: box == null
            ? null
            : box.localToGlobal(Offset.zero) & box.size,
      ),
    );
    if (result.status == ShareResultStatus.unavailable && mounted) {
      await Clipboard.setData(ClipboardData(text: text));
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Link copied')));
      }
    }
  }

  Future<void> _find(String query) async {
    try {
      final results = await ref.read(remoteApiProvider).searchPeople(query);
      final me = ref.read(meProvider);
      if (mounted) {
        setState(() {
          _results = results.where((p) => p.id != me).toList();
          _searchError = null;
        });
      }
    } on RemoteException catch (e) {
      if (mounted) {
        setState(
          () => _searchError = e.offline
              ? 'Searching needs a connection'
              : e.message,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = theme.colorScheme;
    final track =
        ref.watch(trackViewProvider(widget.track.id)).value?.track ??
        widget.track;
    final members =
        ref.watch(trackMembersProvider(track.id)).value ?? const <Member>[];
    final people = ref.watch(peopleProvider).value ?? const <String, Person>{};
    final others = members.where((m) => m.role != MemberRole.owner).toList();

    if (track.visibility == TrackVisibility.personal) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Share "${track.name}"', style: theme.textTheme.headlineSmall),
            const SizedBox(height: 8),
            Text(
              'This track is personal, so only you can see it. Make it shared '
              'to invite people with a link.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: c.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: _makeShared,
              child: const Text('Make it shared'),
            ),
          ],
        ),
      );
    }

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        children: [
          Text('Share "${track.name}"', style: theme.textTheme.headlineSmall),
          const SizedBox(height: 4),
          Text(
            track.visibility == TrackVisibility.public
                ? 'Public: anyone can find and follow it. Links can also invite contributors.'
                : 'Shared: only people you invite can see it.',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: c.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 20),
          SegmentedButton<MemberRole>(
            segments: const [
              ButtonSegment(
                value: MemberRole.follower,
                label: Text('Can follow'),
                icon: Icon(Icons.visibility_outlined),
              ),
              ButtonSegment(
                value: MemberRole.contributor,
                label: Text('Can contribute'),
                icon: Icon(Icons.group_add_outlined),
              ),
            ],
            selected: {_role},
            onSelectionChanged: (s) => setState(() => _role = s.first),
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: () => _shareLink(track),
            icon: const Icon(Icons.link_rounded),
            label: const Text('Share invite link'),
          ),
          const SizedBox(height: 6),
          Text(
            'Links expire after 14 days and work once you are back online.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: c.onSurfaceVariant,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),
          TextField(
            controller: _search,
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              hintText: 'Add someone by name or @handle',
              prefixIcon: const Icon(Icons.search_rounded),
              errorText: _searchError,
            ),
            onSubmitted: _find,
          ),
          for (final p in _results)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: PersonAvatar(
                person: Person(
                  id: p.id,
                  username: p.username,
                  displayName: p.displayName,
                ),
              ),
              title: Text(p.displayName ?? '@${p.username ?? p.id}'),
              subtitle: p.username == null ? null : Text('@${p.username}'),
              trailing: members.any((m) => m.userId == p.id)
                  ? const Icon(Icons.check_rounded)
                  : TextButton(
                      onPressed: () => ref
                          .read(repositoryProvider)
                          .addMember(track.id, p.id, _role),
                      child: const Text('Add'),
                    ),
            ),
          if (others.isNotEmpty) ...[
            const SizedBox(height: 16),
            Text(
              'PEOPLE',
              style: theme.textTheme.labelSmall?.copyWith(
                color: c.onSurfaceVariant,
              ),
            ),
            for (final m in others)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: PersonAvatar(person: people[m.userId]),
                title: Text(personName(people[m.userId])),
                subtitle: Text(
                  m.role == MemberRole.contributor ? 'Contributor' : 'Follower',
                ),
                trailing: ModerationMenu(
                  personId: m.userId,
                  personName: personName(people[m.userId]),
                ),
              ),
          ],
        ],
      ),
    );
  }
}
