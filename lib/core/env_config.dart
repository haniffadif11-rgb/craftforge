/// Compile-time environment configuration injected via `--dart-define`.
///
/// Secrets are never hardcoded in source code or exposed in the app UI.
class EnvConfig {
  EnvConfig._();

  static const String curseForgeApiKey = String.fromEnvironment(
    'CURSEFORGE_API_KEY',
    defaultValue: '',
  );

  static const String githubOAuthClientId = String.fromEnvironment(
    'GITHUB_OAUTH_CLIENT_ID',
    defaultValue: '',
  );

  static const String discordOAuthClientId = String.fromEnvironment(
    'DISCORD_OAUTH_CLIENT_ID',
    defaultValue: '',
  );

  static const String oauthTokenExchangeUrl = String.fromEnvironment(
    'OAUTH_TOKEN_EXCHANGE_URL',
    defaultValue: '',
  );

  static const String otpApiBaseUrl = String.fromEnvironment(
    'OTP_API_BASE_URL',
    defaultValue: '',
  );

  static const String googleServerClientId = String.fromEnvironment(
    'GOOGLE_SERVER_CLIENT_ID',
    defaultValue:
        '233080036000-o3ov29qf7r25213o0ke56v144vukak76.apps.googleusercontent.com',
  );

  static const String firestoreDatabaseId = String.fromEnvironment(
    'FIRESTORE_DATABASE_ID',
    defaultValue: 'craftforge-db',
  );

  static bool get hasCurseForgeKey => curseForgeApiKey.trim().isNotEmpty;
  static bool get hasGithubOAuth => githubOAuthClientId.trim().isNotEmpty;
  static bool get hasDiscordOAuth => discordOAuthClientId.trim().isNotEmpty;
  static bool get hasOtpBackend => otpApiBaseUrl.trim().isNotEmpty;
}
