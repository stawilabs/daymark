import 'dart:async';

import 'package:antinvestor_auth_runtime/antinvestor_auth_runtime.dart';

import 'env.dart';

/// Accounts are Antinvestor accounts: sign-in goes through the shared auth
/// runtime, and the JWT `sub` is the user's profile id.
final AuthConfig daymarkAuthConfig = AuthConfig(
  clientId: Env.oauth2ClientId,
  idpBaseUrl: Env.oauth2IssuerUrl,
  apiBaseUrl: Env.apiBaseUrl,
  redirectScheme: Env.redirectScheme,
  redirectUri: Env.redirectUri,
  scopes: const ['openid', 'profile', 'offline_access'],
  audiences: Env.audiences.isEmpty ? null : Env.audiences,
);

AuthRuntime buildAuthRuntime() => createAuthRuntime(daymarkAuthConfig);

/// Waits for the runtime to finish restoring a stored session.
///
/// A transient background refresh (`refreshing`) is not a settled answer:
/// the runtime keeps the existing session while it runs. `error` is settled
/// only in the sense that restore gave up for now; callers must not treat it
/// as a sign-out.
Future<AuthState> settledState(
  AuthRuntime runtime, {
  Duration timeout = const Duration(seconds: 10),
}) async {
  bool settled(AuthState s) =>
      s == AuthState.authenticated ||
      s == AuthState.unauthenticated ||
      s == AuthState.error;
  if (settled(runtime.state)) return runtime.state;
  return runtime.authStateStream
      .firstWhere(settled)
      .timeout(timeout, onTimeout: () => runtime.state);
}
