import 'dart:async';

import 'package:antinvestor_auth_runtime/antinvestor_auth_runtime.dart';
import 'package:daymark/app/providers.dart';
import 'package:daymark/core/auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/wire_runtime.dart';

class _FakeRuntime extends WireRuntime {
  _FakeRuntime(this._state) : super((_, _) async => throw UnimplementedError());

  AuthState _state;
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

  test(
    'SessionController throws on restore error instead of signing out',
    () async {
      final runtime = _FakeRuntime(AuthState.error);
      addTearDown(runtime.dispose);
      final container = ProviderContainer(
        overrides: [authRuntimeProvider.overrideWithValue(runtime)],
      );
      addTearDown(container.dispose);

      await expectLater(
        container.read(sessionProvider.future),
        throwsA(isA<StateError>()),
      );
    },
  );
}
