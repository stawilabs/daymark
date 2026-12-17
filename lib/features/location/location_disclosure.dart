import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../location/location_capture.dart';

enum _Choice { allow, notNow }

/// Asks once whether to save where entries are recorded. Does nothing
/// unless the setting is still undecided. Dismissing the sheet leaves it
/// undecided, so it is asked again next time.
///
/// Pass [capture] when [ref] may be disposed by the time this runs.
Future<void> maybeAskForLocation(
  BuildContext context,
  WidgetRef ref, {
  LocationCapture? capture,
}) async {
  final LocationCapture cap = capture ?? ref.read(locationCaptureProvider);
  try {
    if (await cap.setting() != LocationSetting.undecided) return;
    if (!context.mounted) return;
    final choice = await showModalBottomSheet<_Choice>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      builder: (_) => const _DisclosureSheet(),
    );
    switch (choice) {
      case _Choice.allow:
        final granted = await cap.requestPermission();
        await cap.setSetting(
          granted ? LocationSetting.on : LocationSetting.off,
        );
      case _Choice.notNow:
        await cap.setSetting(LocationSetting.off);
      case null:
        break;
    }
  } catch (_) {
    // Location is optional; never surface a failure here.
  }
}

class _DisclosureSheet extends StatelessWidget {
  const _DisclosureSheet();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Save where you record?', style: theme.textTheme.headlineSmall),
          const SizedBox(height: 12),
          Text(
            'Daymark can save your location each time you record. Your exact '
            "position is sent to Stawi's location service with a random ID "
            'for this phone, kept for 90 days and visible only to you. Your '
            'town and country are kept with the entry for your places '
            'timeline and anonymous rankings. You can turn this off in '
            'Profile.',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 20),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(_Choice.allow),
            child: const Text('Allow'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(_Choice.notNow),
            child: const Text('Not now'),
          ),
        ],
      ),
    );
  }
}
