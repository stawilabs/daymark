import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../data/database.dart';
import '../../shared/widgets.dart';

/// Everyone the user has blocked, with a way back.
class BlockedPeopleScreen extends ConsumerWidget {
  const BlockedPeopleScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final blocked =
        ref.watch(blockedPeopleProvider).value ?? const <BlockedPerson>[];
    return Scaffold(
      appBar: AppBar(title: const Text('Blocked people')),
      body: blocked.isEmpty
          ? const Center(
              child: EmptyState(
                icon: Icons.block_rounded,
                title: 'Nobody is blocked',
                message: 'You can block someone from their track or from one of their entries.',
              ),
            )
          : ListView.builder(
              itemCount: blocked.length,
              itemBuilder: (_, i) => ListTile(
                title: Text(blocked[i].name),
                trailing: TextButton(
                  onPressed: () =>
                      ref.read(repositoryProvider).unblock(blocked[i].userId),
                  child: const Text('Unblock'),
                ),
              ),
            ),
    );
  }
}
