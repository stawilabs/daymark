import 'dart:async';

import 'package:antinvestor_auth_runtime/antinvestor_auth_runtime.dart';
import 'package:antinvestor_ui_profile/my_profile.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'app/app.dart';
import 'app/providers.dart';
import 'core/auth.dart';
import 'sync/background_sync.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final runtime = buildAuthRuntime();
  unawaited(runtime.prefetchDiscovery().catchError((_) {}));
  unawaited(BackgroundSync.register().catchError((_) {}));

  runApp(
    ProviderScope(
      overrides: [
        authRuntimeProvider.overrideWithValue(runtime),
        myProfileRepositoryProvider.overrideWith(
          (ref) => ref.watch(ownProfileEditorProvider),
        ),
      ],
      child: const DaymarkApp(),
    ),
  );
}
