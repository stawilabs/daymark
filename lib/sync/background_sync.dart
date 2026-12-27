import 'package:antinvestor_auth_runtime/antinvestor_auth_runtime.dart'
    show AuthState;
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:workmanager/workmanager.dart';

import '../core/auth.dart';
import '../core/env.dart';
import '../core/profile_service.dart';
import '../data/database.dart';
import 'daymark_remote.dart';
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
    try {
      final restored = await settledState(runtime);
      if (restored != AuthState.authenticated &&
          restored != AuthState.refreshing) {
        // Signed out: nothing to do. Restore error: retry on the next run.
        return restored != AuthState.error;
      }
      final me = (await runtime.getUserClaims()).sub;
      if (me == null) return true;
      final engine = SyncEngine(
        db: db,
        remote: DaymarkRemote(runtime),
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
      await db.close();
      await runtime.dispose();
    }
  });
}
