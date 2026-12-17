import 'package:antinvestor_auth_runtime/antinvestor_auth_runtime.dart'
    show AuthState;
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:supabase/supabase.dart' show SupabaseClient;
import 'package:workmanager/workmanager.dart';

import '../core/auth.dart';
import '../core/env.dart';
import '../core/profile_service.dart';
import '../core/supabase_auth.dart';
import '../data/database.dart';
import 'supabase_remote.dart';
import 'sync_engine.dart';

const _periodicTask = 'daymark.periodic-sync';

/// Periodic sync while the app is closed, so recorded entries reach
/// followers and followed tracks stay fresh. Android and iOS only.
abstract final class BackgroundSync {
  static bool get _supported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  static Future<void> register() async {
    if (!_supported) return;
    await Workmanager().initialize(backgroundSyncDispatcher);
    await Workmanager().registerPeriodicTask(
      _periodicTask,
      _periodicTask,
      frequency: const Duration(minutes: 30),
      existingWorkPolicy: ExistingPeriodicWorkPolicy.keep,
      constraints: Constraints(networkType: NetworkType.connected),
      backoffPolicy: BackoffPolicy.exponential,
    );
  }

  static Future<void> cancel() async {
    if (_supported) await Workmanager().cancelAll();
  }
}

@pragma('vm:entry-point')
void backgroundSyncDispatcher() {
  Workmanager().executeTask((task, _) async {
    WidgetsFlutterBinding.ensureInitialized();
    if (Env.missing.isNotEmpty) return true;

    // A fresh runtime per run: runtimes are not shared across isolates.
    final runtime = buildAuthRuntime();
    final db = AppDatabase();
    SupabaseClient? client;
    try {
      if (await settledState(runtime) != AuthState.authenticated) return true;
      final me = (await runtime.getUserClaims()).sub;
      if (me == null) return true;
      final tokens = SupabaseTokenSource(runtime);
      client = SupabaseClient(
        Env.supabaseUrl,
        Env.supabaseAnonKey,
        accessToken: tokens.token,
      );
      final engine = SyncEngine(
        db: db,
        remote: SupabaseRemote(client, onUnauthorized: tokens.clear),
        me: me,
        loadProfile: ProfileService(runtime).me,
      );
      await engine.sync();
      final ok = engine.currentStatus.lastError == null;
      engine.dispose();
      return ok;
    } catch (_) {
      return false;
    } finally {
      await client?.dispose();
      await db.close();
      await runtime.dispose();
    }
  });
}
