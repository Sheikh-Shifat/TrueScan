/// Supabase configuration for TrueScan.
///
/// Supports `--dart-define=SUPABASE_URL=...` and either
/// `--dart-define=SUPABASE_ANON_KEY=...` or
/// `--dart-define=SUPABASE_PUBLISHABLE_KEY=...` during `flutter build web`.
abstract final class SupabaseConfig {
  static const String _defaultUrl = 'https://ecfcblkddcphckygfgjo.supabase.co';
  static const String _defaultPublishableKey =
      'sb_publishable_5dpnTp8dU1TAeXzXXMQphg_mtzhfNAm';

  static const String _envUrl = String.fromEnvironment('SUPABASE_URL');
  static const String _envAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');
  static const String _envPublishableKey = String.fromEnvironment(
    'SUPABASE_PUBLISHABLE_KEY',
  );

  static String get url => _envUrl.isNotEmpty ? _envUrl : _defaultUrl;

  static String get publishableKey => _envAnonKey.isNotEmpty
      ? _envAnonKey
      : (_envPublishableKey.isNotEmpty
            ? _envPublishableKey
            : _defaultPublishableKey);

  static bool get isConfigured =>
      url.startsWith('https://') && publishableKey.isNotEmpty;

  static const String webOAuthRedirectUrl =
      'https://sheikh-shifat.github.io/TrueScan/';

  static const String mobileOAuthRedirectUrl =
      'io.supabase.truescan://login-callback/';
}
