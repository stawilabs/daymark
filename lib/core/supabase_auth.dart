import 'dart:async';
import 'dart:convert';

import 'package:antinvestor_auth_runtime/antinvestor_auth_runtime.dart';

import 'env.dart';

/// Supplies Supabase access tokens obtained from the exchange-token edge
/// function. The Antinvestor token never leaves the auth runtime: the
/// runtime attaches it to the exchange request itself.
class SupabaseTokenSource {
  SupabaseTokenSource(this._runtime, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  final AuthRuntime _runtime;
  final DateTime Function() _clock;

  String? _token;
  DateTime? _expiresAt;
  Future<String?>? _inFlight;

  static const _refreshMargin = Duration(seconds: 60);

  /// A valid token. Throws [AuthError] when there is no session or the
  /// exchange fails. Concurrent callers share one exchange.
  Future<String?> token() {
    final exp = _expiresAt;
    if (_token != null &&
        exp != null &&
        _clock().isBefore(exp.subtract(_refreshMargin))) {
      return Future.value(_token);
    }
    return _inFlight ??= _exchange().whenComplete(() => _inFlight = null);
  }

  void clear() {
    _token = null;
    _expiresAt = null;
  }

  Future<String?> _exchange() async {
    // Never fall back to the anon key: RLS would reject queued changes as
    // if they were forbidden. A missing session is a retryable failure.
    if (!_runtime.isAuthenticated) {
      throw AuthError(AuthErrorCode.tokenExpired, 'No active session');
    }
    final res = await _runtime.fetch(
      '${Env.supabaseUrl}/functions/v1/exchange-token',
      method: 'POST',
      headers: {'apikey': Env.supabaseAnonKey},
      body: '{}',
      timeout: const Duration(seconds: 20),
    );
    if (res.status != 200) {
      throw StateError('Token exchange failed (${res.status})');
    }
    final body = jsonDecode(utf8.decode(res.body)) as Map<String, dynamic>;
    _token = body['access_token'] as String;
    _expiresAt = DateTime.fromMillisecondsSinceEpoch(
      (body['expires_at'] as int) * 1000,
    );
    return _token;
  }
}
