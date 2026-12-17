import 'dart:convert';
import 'dart:typed_data';

import 'package:antinvestor_auth_runtime/antinvestor_auth_runtime.dart';
import 'package:daymark/core/supabase_auth.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeRuntime implements AuthRuntime {
  bool signedIn = true;
  int exchanges = 0;
  int expiresIn = 900;
  DateTime now = DateTime(2026, 12, 10, 12);

  @override
  bool get isAuthenticated => signedIn;

  @override
  Future<ApiResponse> fetch(
    String path, {
    String method = 'GET',
    Map<String, String>? headers,
    Object? body,
    Duration? timeout,
  }) async {
    exchanges++;
    expect(path, endsWith('/functions/v1/exchange-token'));
    expect(method, 'POST');
    await Future<void>.delayed(const Duration(milliseconds: 5));
    final exp =
        now.add(Duration(seconds: expiresIn)).millisecondsSinceEpoch ~/ 1000;
    return ApiResponse(
      status: 200,
      headers: const {},
      body: Uint8List.fromList(
        utf8.encode(
          jsonEncode({'access_token': 'token-$exchanges', 'expires_at': exp}),
        ),
      ),
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late _FakeRuntime runtime;
  late SupabaseTokenSource source;

  setUp(() {
    runtime = _FakeRuntime();
    source = SupabaseTokenSource(runtime, clock: () => runtime.now);
  });

  test('exchanges once and caches until close to expiry', () async {
    expect(await source.token(), 'token-1');
    expect(await source.token(), 'token-1');
    runtime.now = runtime.now.add(const Duration(minutes: 14, seconds: 30));
    expect(await source.token(), 'token-2');
    expect(runtime.exchanges, 2);
  });

  test('concurrent callers share one exchange', () async {
    final tokens = await Future.wait([
      source.token(),
      source.token(),
      source.token(),
    ]);
    expect(tokens.toSet(), {'token-1'});
    expect(runtime.exchanges, 1);
  });

  test('clear forces a new exchange', () async {
    await source.token();
    source.clear();
    expect(await source.token(), 'token-2');
  });

  test(
    'without a session it fails instead of falling back to anonymous access',
    () async {
      runtime.signedIn = false;
      expect(source.token(), throwsA(isA<AuthError>()));
      expect(runtime.exchanges, 0);
    },
  );
}
