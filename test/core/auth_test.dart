import 'dart:async';

import 'package:antinvestor_auth_runtime/antinvestor_auth_runtime.dart';
import 'package:daymark/app/providers.dart';
import 'package:daymark/core/auth.dart';
import 'package:daymark/data/database.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/wire_runtime.dart';

class _FakeRuntime extends WireRuntime {
  _FakeRuntime(
    this._state, {
    this.retryTo,
    this.sub = 'john',
    this.ensureFailures = 0,
  }) : super((_, _) async => throw UnimplementedError());

  AuthState _state;
  final AuthState? retryTo;
  final String sub;
  int ensureFailures;
  int logoutCalls = 0;
  final _controller = StreamController<AuthState>.broadcast();

  void emit(AuthState next) {
    _state = next;
    _controller.add(next);
  }

  @override
  AuthState get state => _state;

  @override
  Stream<AuthState> get authStateStream => _controller.stream;

  @override
  Future<UserClaims> getUserClaims() async {
    if (retryTo != null && _state != retryTo) emit(retryTo!);
    return UserClaims({'sub': sub});
  }

  @override
  Future<void> ensureAuthenticated() async {
    if (ensureFailures > 0) {
      ensureFailures--;
      throw AuthError(
        AuthErrorCode.storageUnavailable,
        'session restore failed; retry before signing in',
      );
    }
    emit(AuthState.authenticated);
  }

  @override
  Future<void> logout() async {
    logoutCalls++;
  }

  @override
  Future<void> dispose() async {
    await _controller.close();
  }
}

void main() {
  group('settledState', () {
    test('returns an already-authenticated snapshot immediately', () async {
      final runtime = _FakeRuntime(AuthState.authenticated);
      addTearDown(runtime.dispose);
      expect(await settledState(runtime), AuthState.authenticated);
    });

    test('waits through initializing until the session resolves', () async {
      final runtime = _FakeRuntime(AuthState.initializing);
      addTearDown(runtime.dispose);
      final result = settledState(runtime);
      runtime.emit(AuthState.authenticated);
      expect(await result, AuthState.authenticated);
    });

    test('does not settle on refreshing', () async {
      final runtime = _FakeRuntime(AuthState.refreshing);
      addTearDown(runtime.dispose);
      final result = settledState(runtime, timeout: const Duration(seconds: 1));
      runtime.emit(AuthState.authenticated);
      expect(await result, AuthState.authenticated);
    });

    test('surfaces restore error as settled error, not signed out', () async {
      final runtime = _FakeRuntime(AuthState.error);
      addTearDown(runtime.dispose);
      expect(await settledState(runtime), AuthState.error);
    });
  });

  test('SessionController throws on a persistent restore error', () async {
    final runtime = _FakeRuntime(AuthState.error);
    addTearDown(runtime.dispose);
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final container = ProviderContainer(
      overrides: [
        authRuntimeProvider.overrideWithValue(runtime),
        databaseProvider.overrideWithValue(db),
      ],
    );
    addTearDown(container.dispose);

    await expectLater(
      container.read(sessionProvider.future),
      throwsA(isA<StateError>()),
    );
  });

  test('SessionController recovers when a restore retry succeeds', () async {
    final runtime = _FakeRuntime(
      AuthState.error,
      retryTo: AuthState.authenticated,
      sub: 'john',
    );
    addTearDown(runtime.dispose);
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final container = ProviderContainer(
      overrides: [
        authRuntimeProvider.overrideWithValue(runtime),
        databaseProvider.overrideWithValue(db),
      ],
    );
    addTearDown(container.dispose);

    final session = await container.read(sessionProvider.future);
    expect(session?.profileId, 'john');
  });

  test('signIn clears an unreadable stored session and retries once', () async {
    final runtime = _FakeRuntime(AuthState.unauthenticated, ensureFailures: 1);
    addTearDown(runtime.dispose);
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final container = ProviderContainer(
      overrides: [
        authRuntimeProvider.overrideWithValue(runtime),
        databaseProvider.overrideWithValue(db),
      ],
    );
    addTearDown(container.dispose);

    expect(await container.read(sessionProvider.future), isNull);
    await container.read(sessionProvider.notifier).signIn();
    expect(runtime.logoutCalls, 1);
    expect(container.read(sessionProvider).value?.profileId, 'john');
  });
}
