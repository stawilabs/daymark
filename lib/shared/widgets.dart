import 'package:antinvestor_ui_profile/my_profile.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../app/providers.dart';
import '../core/env.dart';
import '../data/database.dart';
import '../sync/sync_engine.dart';

/// Small upper-case label that heads a section.
class SectionLabel extends StatelessWidget {
  const SectionLabel(this.text, {super.key, this.trailing});

  final String text;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 24, 12, 10),
      child: Row(
        children: [
          Expanded(
            child: Text(
              text.toUpperCase(),
              style: theme.textTheme.labelSmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}

/// A big figure with a caption, for overview rows.
class StatTile extends StatelessWidget {
  const StatTile({super.key, required this.label, required this.value});

  final String label;
  final int value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value.toString().padLeft(2, '0'),
          style: theme.textTheme.displaySmall,
        ),
      ],
    );
  }
}

class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.action,
  });

  final IconData icon;
  final String title;
  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 40),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 40, color: theme.colorScheme.onSurfaceVariant),
          const SizedBox(height: 16),
          Text(
            title,
            style: theme.textTheme.titleMedium,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 6),
          Text(
            message,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          if (action != null) ...[const SizedBox(height: 20), action!],
        ],
      ),
    );
  }
}

/// A person's photo, or their initials without one.
///
/// People choose their own photo address, so only Stawi's is loaded: any other
/// could be used to see who looks at a track.
class PersonAvatar extends StatelessWidget {
  const PersonAvatar({super.key, this.person, this.size = 36});

  final Person? person;
  final double size;

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    return CachedProfileAvatar(
      name: person?.displayName ?? person?.username,
      imageUrl: photoOf(person),
      radius: size / 2,
      backgroundColor: c.surfaceContainerHigh,
      foregroundColor: c.onSurface,
    );
  }

  static String? photoOf(Person? p) {
    final url = p?.avatarUrl;
    return PublicImages.mediaId(Env.filesUrl, url) == null ? null : url;
  }
}

String personName(Person? p, {String fallback = 'Someone'}) =>
    p?.displayName ?? (p?.username != null ? '@${p!.username}' : fallback);

/// "just now", "5m ago", "Yesterday 14:05", "Mon 9 Dec".
String relativeTime(DateTime t, {DateTime? now}) {
  final n = now ?? DateTime.now();
  final local = t.toLocal();
  final diff = n.difference(local);
  if (diff.inSeconds < 60 && !diff.isNegative) return 'just now';
  if (diff.inMinutes < 60 && !diff.isNegative) return '${diff.inMinutes}m ago';
  final today = DateTime(n.year, n.month, n.day);
  final day = DateTime(local.year, local.month, local.day);
  final time = DateFormat.Hm().format(local);
  if (day == today) return 'Today $time';
  if (day == today.subtract(const Duration(days: 1))) return 'Yesterday $time';
  if (local.year == n.year) return DateFormat('EEE d MMM').format(local);
  return DateFormat.yMMMd().format(local);
}

/// Cloud icon showing whether local changes have reached the server.
class SyncIndicator extends ConsumerWidget {
  const SyncIndicator({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final status = ref.watch(syncStatusProvider).value;
    final pending = ref.watch(pendingChangesProvider).value ?? 0;
    final failed = ref.watch(failedChangesProvider).value?.length ?? 0;
    final c = Theme.of(context).colorScheme;

    final (IconData icon, String tip, Color color) = switch (status) {
      _ when failed > 0 => (
        Icons.sync_problem_rounded,
        '$failed change${failed == 1 ? '' : 's'} could not be saved',
        c.error,
      ),
      SyncStatus(signInRequired: true) => (
        Icons.sync_problem_rounded,
        'Sign in again to sync. Your data is safe on this device.',
        c.error,
      ),
      SyncStatus(online: false) => (
        Icons.cloud_off_rounded,
        pending > 0
            ? 'Offline · $pending waiting to sync'
            : 'Offline · saved on this device',
        c.onSurfaceVariant,
      ),
      SyncStatus(syncing: true) => (
        Icons.sync_rounded,
        'Syncing…',
        c.onSurfaceVariant,
      ),
      _ when pending > 0 => (
        Icons.cloud_upload_outlined,
        '$pending waiting to sync',
        c.onSurfaceVariant,
      ),
      _ => (
        Icons.cloud_done_outlined,
        'Everything is synced',
        c.onSurfaceVariant,
      ),
    };

    return IconButton(
      tooltip: tip,
      icon: Icon(icon, color: color),
      onPressed: () {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(tip),
              action: status?.signInRequired ?? false
                  ? SnackBarAction(
                      label: 'Sign in',
                      onPressed: () =>
                          ref.read(sessionProvider.notifier).endSession(),
                    )
                  : null,
            ),
          );
        ref.read(syncEngineProvider).sync();
      },
    );
  }
}
