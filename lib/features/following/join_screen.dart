import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../data/database.dart';
import '../../domain/track_types.dart';
import '../../shared/widgets.dart';
import '../../sync/remote_api.dart';

final _previewProvider = FutureProvider.autoDispose
    .family<InvitationPreview, String>(
      (ref, code) => ref.watch(remoteApiProvider).previewInvitation(code),
      // The screen has its own Try again.
      retry: (_, _) => null,
    );

/// Where a share link lands: who invites the user to what, and one button to
/// accept. Needs a connection: the track is not on this device until the
/// server confirms access.
class JoinScreen extends ConsumerStatefulWidget {
  const JoinScreen({super.key, required this.code});

  final String code;

  @override
  ConsumerState<JoinScreen> createState() => _JoinScreenState();
}

class _JoinScreenState extends ConsumerState<JoinScreen> {
  bool _busy = false;
  String? _error;

  void _leave() => context.canPop() ? context.pop() : context.go('/following');

  /// Opens the track above the list it is in, so Back goes somewhere useful
  /// when the link started the app.
  void _open(InvitationPreview invitation) {
    final router = GoRouter.of(context);
    router.go(
      invitation.role == MemberRole.follower ? '/following' : '/tracks',
    );
    router.push('/track/${invitation.trackId}');
  }

  Future<void> _accept(InvitationPreview invitation) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      if (!invitation.joined) {
        await ref.read(remoteApiProvider).redeemInvitation(widget.code);
      }
      await ref.read(syncEngineProvider).sync();
      if (mounted) _open(invitation);
    } on RemoteException catch (e) {
      if (mounted) setState(() => _error = _explain(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  static String _explain(Object e) => switch (e) {
    RemoteException(offline: true) =>
      'You are offline. Connect to the internet and try again.',
    RemoteException(permanent: true) =>
      'It may have expired. Ask for a new link.',
    _ => 'Something went wrong. Try again.',
  };

  @override
  Widget build(BuildContext context) {
    final preview = ref.watch(_previewProvider(widget.code));
    return Scaffold(
      appBar: AppBar(leading: CloseButton(onPressed: _leave)),
      body: Center(
        child: SingleChildScrollView(
          child: preview.when(
            skipLoadingOnRefresh: false,
            loading: () => const CircularProgressIndicator(),
            error: (e, _) {
              final ended = e is RemoteException && e.permanent;
              return EmptyState(
                icon: ended ? Icons.link_off_rounded : Icons.cloud_off_rounded,
                title: ended
                    ? 'This invitation no longer works'
                    : 'Could not open the invitation',
                message: _explain(e),
                action: ended
                    ? FilledButton(
                        onPressed: _leave,
                        child: const Text('Close'),
                      )
                    : FilledButton(
                        onPressed: () =>
                            ref.invalidate(_previewProvider(widget.code)),
                        child: const Text('Try again'),
                      ),
              );
            },
            data: _invitation,
          ),
        ),
      ),
    );
  }

  Widget _invitation(InvitationPreview invitation) {
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodyLarge?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final owner = Person(
      id: invitation.ownerId,
      displayName: invitation.ownerName,
      avatarUrl: invitation.ownerAvatarUrl,
    );
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(child: PersonAvatar(person: owner, size: 72)),
          const SizedBox(height: 20),
          Text(
            invitation.joined
                ? 'You already have'
                : '${personName(owner)} invited you to',
            style: muted,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 4),
          Text(
            invitation.trackName,
            style: theme.textTheme.headlineMedium,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 12),
          Text(
            invitation.role == MemberRole.contributor
                ? 'You can see it and add your own entries. Others in the '
                      'track will see your name and what you add.'
                : 'You will see new entries as they are added.',
            style: muted,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 28),
          if (_error case final error?) ...[
            Text(
              error,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.error,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
          ],
          FilledButton(
            onPressed: _busy ? null : () => _accept(invitation),
            child: _busy
                ? const SizedBox.square(
                    dimension: 22,
                    child: CircularProgressIndicator(),
                  )
                : Text(invitation.joined ? 'Open track' : 'Accept'),
          ),
          if (!invitation.joined)
            TextButton(
              onPressed: _busy ? null : _leave,
              child: const Text('Not now'),
            ),
        ],
      ),
    );
  }
}
