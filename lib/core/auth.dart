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
Future<AuthState> settledState(
  AuthRuntime runtime, {
  Duration timeout = const Duration(seconds: 10),
}) async {
  bool settled(AuthState s) =>
      s != AuthState.initializing && s != AuthState.refreshing;
  if (settled(runtime.state)) return runtime.state;
  return runtime.authStateStream
      .firstWhere(settled)
      .timeout(timeout, onTimeout: () => runtime.state);
}
