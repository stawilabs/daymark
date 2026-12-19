import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../shared/legal_links.dart';

class SignInScreen extends ConsumerWidget {
  const SignInScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final c = theme.colorScheme;
    final session = ref.watch(sessionProvider);
    final busy = session.isLoading;

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(28, 24, 28, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const _Beacon(),
              const Spacer(),
              Text('Track.', style: theme.textTheme.displayMedium),
              Text('Share.', style: theme.textTheme.displayMedium),
              Text(
                'Follow.',
                style: theme.textTheme.displayMedium?.copyWith(
                  color: c.primary,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Measure anything that matters over time, and follow the numbers '
                'of the people you care about. Works offline.',
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: c.onSurfaceVariant,
                ),
              ),
              const Spacer(),
              if (session.hasError)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text(
                    'Sign-in did not complete. Please try again.',
                    style: theme.textTheme.bodyMedium?.copyWith(color: c.error),
                  ),
                ),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: busy
                      ? null
                      : () => ref.read(sessionProvider.notifier).signIn(),
                  child: busy
                      ? const SizedBox.square(
                          dimension: 22,
                          child: CircularProgressIndicator(),
                        )
                      : const Text('Continue with Stawi account'),
                ),
              ),
              const SizedBox(height: 10),
              Center(
                child: Text(
                  'One account across Stawi apps',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: c.onSurfaceVariant,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Center(
                child: Text(
                  'By continuing you agree to the terms of use, which do not '
                  'allow abusive content.',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: c.onSurfaceVariant,
                  ),
                ),
              ),
              const Center(child: LegalLinks()),
            ],
          ),
        ),
      ),
    );
  }
}

/// The mark: a daymark, a beacon you can see from far away.
class _Beacon extends StatelessWidget {
  const _Beacon();

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    return Row(
      children: [
        Container(
          width: 28,
          height: 28,
          decoration: BoxDecoration(
            color: c.primary,
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(14),
              topRight: Radius.circular(14),
              bottomLeft: Radius.circular(4),
              bottomRight: Radius.circular(4),
            ),
          ),
        ),
        const SizedBox(width: 10),
        Text('Daymark', style: Theme.of(context).textTheme.titleLarge),
      ],
    );
  }
}
