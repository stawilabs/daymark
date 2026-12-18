import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/providers.dart';
import '../../data/database.dart';
import '../../data/track_repository.dart';
import '../../domain/track_types.dart';
import '../../location/location_capture.dart';
import '../../shared/legal_links.dart';
import '../../shared/widgets.dart';
import '../../sync/remote_api.dart';
import '../tracks/track_editor_screen.dart' show defaultVisibilityKey;

final _defaultVisibilityProvider = StreamProvider<TrackVisibility>(
  (ref) => ref
      .watch(databaseProvider)
      .watchValue(defaultVisibilityKey)
      .map(
        (v) =>
            v == null ? TrackVisibility.personal : TrackVisibility.fromCode(v),
      ),
);

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  Future<void> _editName(
    BuildContext context,
    WidgetRef ref,
    Person? me,
  ) async {
    final controller = TextEditingController(text: me?.displayName ?? '');
    final name = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Your name'),
        content: TextField(
          controller: controller,
          autofocus: true,
          textCapitalization: TextCapitalization.words,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, controller.text.trim()),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (name == null || name.isEmpty || me == null || !context.mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    try {
      // The profile service owns accounts; Daymark mirrors the result.
      await ref.read(profileServiceProvider).updateName(name);
      await ref
          .read(repositoryProvider)
          .saveOwnProfile(me.copyWith(displayName: Value(name)));
    } catch (_) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Could not update your name. Check your connection.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final c = theme.colorScheme;
    final meId = ref.watch(meProvider);
    final me = ref.watch(peopleProvider).value?[meId];
    final followers = ref.watch(followerCountProvider).value ?? 0;
    final following = ref.watch(followedTracksProvider).value?.length ?? 0;
    final tracks = ref.watch(myTracksProvider).value ?? const <TrackView>[];
    final status = ref.watch(syncStatusProvider).value;
    final needsSignIn = status?.signInRequired ?? false;
    final pending = ref.watch(pendingChangesProvider).value ?? 0;
    final failed = ref.watch(failedChangesProvider).value ?? const [];
    final defaultVisibility =
        ref.watch(_defaultVisibilityProvider).value ?? TrackVisibility.personal;

    final shared = tracks.where(
      (t) => t.isOwner && t.track.visibility != TrackVisibility.personal,
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Profile'),
        actions: const [SyncIndicator()],
      ),
      body: ListView(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
            child: Row(
              children: [
                PersonAvatar(person: me, size: 64),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        me?.displayName ?? 'Your profile',
                        style: theme.textTheme.headlineSmall,
                      ),
                      if (me?.username != null)
                        Text(
                          '@${me!.username}',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: c.onSurfaceVariant,
                          ),
                        ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Edit name',
                  icon: const Icon(Icons.edit_outlined),
                  onPressed: () => _editName(context, ref, me),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
            child: Row(
              children: [
                Expanded(
                  child: StatTile(label: 'Tracks', value: tracks.length),
                ),
                Expanded(
                  child: StatTile(label: 'Followers', value: followers),
                ),
                Expanded(
                  child: StatTile(label: 'Following', value: following),
                ),
              ],
            ),
          ),
          const SectionLabel('Privacy'),
          ListTile(
            title: const Text('New tracks are'),
            subtitle: Text(defaultVisibility.description),
            trailing: DropdownButton<TrackVisibility>(
              value: defaultVisibility,
              underline: const SizedBox.shrink(),
              items: [
                for (final v in TrackVisibility.values)
                  DropdownMenuItem(value: v, child: Text(v.label)),
              ],
              onChanged: (v) {
                if (v != null) {
                  ref
                      .read(databaseProvider)
                      .writeValue(defaultVisibilityKey, v.code);
                }
              },
            ),
          ),
          ListTile(
            title: const Text('Visible to others'),
            subtitle: Text(
              shared.isEmpty
                  ? 'All your tracks are personal.'
                  : shared
                        .map(
                          (t) =>
                              '${t.track.name} (${t.track.visibility.label.toLowerCase()})',
                        )
                        .join(', '),
            ),
          ),
          SwitchListTile(
            title: const Text('Save location with entries'),
            subtitle: const Text(
              'Saves where you record. Only you can see it.',
            ),
            value:
                ref.watch(locationSettingProvider).value == LocationSetting.on,
            onChanged: (on) async {
              final cap = ref.read(locationCaptureProvider);
              if (on) {
                final granted = await cap.requestPermission();
                await cap.setSetting(
                  granted ? LocationSetting.on : LocationSetting.off,
                );
              } else {
                await cap.setSetting(LocationSetting.off);
              }
              ref.invalidate(locationSettingProvider);
            },
          ),
          SwitchListTile(
            title: const Text('Include me in anonymous rankings'),
            value: ref.watch(inRankingsProvider).value ?? true,
            onChanged: (v) => ref.read(repositoryProvider).setInRankings(v),
          ),
          ListTile(
            leading: const Icon(Icons.place_outlined),
            title: const Text('My places'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.push('/places'),
          ),
          ListTile(
            leading: const Icon(Icons.block_rounded),
            title: const Text('Blocked people'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.push('/blocked'),
          ),
          const SectionLabel('Sync'),
          ListTile(
            leading: Icon(
              status?.online == false
                  ? Icons.cloud_off_rounded
                  : Icons.cloud_done_outlined,
            ),
            title: Text(
              needsSignIn
                  ? 'Sign in again to sync. Your data is safe on this device.'
                  : status?.online == false
                  ? 'Offline. Everything is saved on this device.'
                  : pending > 0
                  ? '$pending change${pending == 1 ? '' : 's'} waiting to sync'
                  : 'Up to date',
            ),
            subtitle: status?.lastSyncedAt == null
                ? null
                : Text(
                    'Last synced ${relativeTime(status!.lastSyncedAt!).toLowerCase()}',
                  ),
            trailing: TextButton(
              onPressed: needsSignIn
                  ? () => ref.read(sessionProvider.notifier).endSession()
                  : () => ref.read(syncEngineProvider).sync(),
              child: Text(needsSignIn ? 'Sign in' : 'Sync now'),
            ),
          ),
          if (failed.isNotEmpty)
            ListTile(
              leading: Icon(Icons.sync_problem_rounded, color: c.error),
              title: Text(
                '${failed.length} change${failed.length == 1 ? '' : 's'} rejected',
              ),
              subtitle: Text(failed.first.failedReason ?? ''),
              trailing: TextButton(
                onPressed: () => ref.read(repositoryProvider).discardFailed(),
                child: const Text('Dismiss'),
              ),
            ),
          const SectionLabel('Account'),
          ListTile(
            leading: const Icon(Icons.badge_outlined),
            title: const Text('Antinvestor account'),
            subtitle: const Text(
              'Your sign-in and profile are shared across Stawi apps.',
            ),
          ),
          ListTile(
            leading: Icon(Icons.logout_rounded, color: c.error),
            title: Text('Sign out', style: TextStyle(color: c.error)),
            subtitle: pending > 0
                ? Text(
                    '$pending unsynced change${pending == 1 ? '' : 's'} will be lost',
                  )
                : const Text('Removes your data from this device'),
            onTap: () async {
              final ok = await showDialog<bool>(
                context: context,
                builder: (context) => AlertDialog(
                  title: const Text('Sign out?'),
                  content: Text(
                    pending > 0
                        ? 'Some changes have not synced yet and will be lost.'
                        : 'Your tracks stay safe on the server.',
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(context, false),
                      child: const Text('Cancel'),
                    ),
                    FilledButton(
                      onPressed: () => Navigator.pop(context, true),
                      child: const Text('Sign out'),
                    ),
                  ],
                ),
              );
              if (ok == true)
                await ref.read(sessionProvider.notifier).signOut();
            },
          ),
          ListTile(
            leading: const Icon(Icons.delete_sweep_outlined),
            title: const Text('Delete some data'),
            subtitle: const Text('Entries or places you choose'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.push('/delete-data'),
          ),
          ListTile(
            leading: Icon(Icons.delete_forever_outlined, color: c.error),
            title: Text('Delete account', style: TextStyle(color: c.error)),
            subtitle: const Text('Remove your Daymark data for good'),
            onTap: () => showDialog<void>(
              context: context,
              barrierDismissible: false,
              builder: (_) => const _DeleteAccountDialog(),
            ),
          ),
          const SizedBox(height: 8),
          const Center(child: LegalLinks()),
          const SizedBox(height: 32),
        ],
      ),
    );
  }
}

class _DeleteAccountDialog extends ConsumerStatefulWidget {
  const _DeleteAccountDialog();

  @override
  ConsumerState<_DeleteAccountDialog> createState() =>
      _DeleteAccountDialogState();
}

class _DeleteAccountDialogState extends ConsumerState<_DeleteAccountDialog> {
  bool _deleting = false;
  String? _error;

  Future<void> _delete() async {
    setState(() {
      _deleting = true;
      _error = null;
    });
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref.read(deleteAccountProvider)();
    } on RemoteException catch (e) {
      if (!mounted) return;
      setState(() {
        _deleting = false;
        _error = e.offline
            ? 'You are offline. Connect and try again.'
            : 'That did not work. Please try again.';
      });
      return;
    }
    if (mounted) navigator.pop();
    messenger.showSnackBar(
      const SnackBar(content: Text('Your Daymark data was deleted')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    return PopScope(
      canPop: !_deleting,
      child: AlertDialog(
        scrollable: true,
        title: const Text('Delete your account?'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'This deletes your Daymark profile, your tracks with everything '
              'recorded in them, and your entries in other people\'s tracks. '
              'It happens now and cannot be undone.\n\n'
              'Your location history is removed within 30 days. Your Stawi '
              'account stays, because other apps use it.\n\n'
              'If you use Daymark on another phone, sign out there first.',
            ),
            if (_error != null) ...[
              const SizedBox(height: 16),
              Text(_error!, style: TextStyle(color: c.error)),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: _deleting ? null : () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: c.error,
              foregroundColor: c.onError,
            ),
            onPressed: _deleting ? null : _delete,
            child: Text(_deleting ? 'Deleting…' : 'Delete everything'),
          ),
        ],
      ),
    );
  }
}
