/// Build-time configuration, passed with --dart-define (see README).
abstract final class Env {
  /// Antinvestor OAuth2 issuer (Hydra).
  static const oauth2IssuerUrl = String.fromEnvironment(
    'OAUTH2_ISSUER_URL',
    defaultValue: 'https://oauth2.stawi.org',
  );

  /// OAuth2 client registered for Daymark. Required.
  static const oauth2ClientId = String.fromEnvironment('OAUTH2_CLIENT_ID');

  /// Comma-separated audiences to request, if the client needs them.
  static const oauth2Audiences = String.fromEnvironment('OAUTH2_AUDIENCES');

  /// Unified Antinvestor API origin used by the auth runtime.
  static const apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://api.stawi.org',
  );

  /// Antinvestor profile service (accounts).
  static const profileUrl = String.fromEnvironment(
    'PROFILE_URL',
    defaultValue: 'https://api.stawi.org/profile',
  );

  /// Antinvestor files service (profile photos).
  static const filesUrl = String.fromEnvironment(
    'FILES_URL',
    defaultValue: 'https://api.stawi.org/files',
  );

  /// Antinvestor geolocation service (location points).
  static const geolocationUrl = String.fromEnvironment(
    'GEOLOCATION_URL',
    defaultValue: 'https://api.stawi.org/geolocation',
  );

  /// Daymark service: tracks, entries, sharing and rankings.
  static const daymarkApiUrl = String.fromEnvironment(
    'DAYMARK_API_URL',
    defaultValue: 'https://api.stawi.org/daymark',
  );

  /// Base of share links: `$shareLinkBase/join/<code>`.
  static const shareLinkBase = String.fromEnvironment(
    'SHARE_LINK_BASE',
    defaultValue: 'https://daymark.stawi.org',
  );

  static const redirectScheme = 'org.stawi.daymark';
  static const redirectUri = '$redirectScheme://sso/redirect';

  static List<String> get audiences => [
    for (final a in oauth2Audiences.split(','))
      if (a.trim().isNotEmpty) a.trim(),
  ];

  /// Settings that must be provided for the app to talk to its backends.
  static List<String> get missing => [
    if (oauth2ClientId.isEmpty) 'OAUTH2_CLIENT_ID',
  ];
}
