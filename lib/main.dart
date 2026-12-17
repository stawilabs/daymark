import 'dart:async';

import 'package:antinvestor_auth_runtime/antinvestor_auth_runtime.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/app.dart';
import 'core/auth.dart';
import 'sync/background_sync.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final runtime = buildAuthRuntime();
  unawaited(runtime.prefetchDiscovery().catchError((_) {}));
  unawaited(BackgroundSync.register().catchError((_) {}));

  runApp(
    ProviderScope(
      overrides: [authRuntimeProvider.overrideWithValue(runtime)],
      child: const DaymarkApp(),
    ),
  );
}
