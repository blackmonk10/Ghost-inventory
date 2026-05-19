class AppConfig {
  const AppConfig._();

  static const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const supabasePublishableKey = String.fromEnvironment(
    'SUPABASE_PUBLISHABLE_KEY',
  );
  static const authRedirectUrl = 'com.ghostinventory.app://login-callback';

  static bool get isSupabaseConfigured {
    return supabaseUrl.isNotEmpty && supabasePublishableKey.isNotEmpty;
  }

  /// Debug: Print environment config on startup
  static void debugPrintConfig() {
    print('=== Supabase Config ===');
    print('URL: ${supabaseUrl.isEmpty ? "❌ NOT SET" : supabaseUrl}');
    print('Key: ${supabasePublishableKey.isEmpty ? "❌ NOT SET" : "✅ SET (${supabasePublishableKey.length} chars)"}');
    print('Configured: $isSupabaseConfigured');
    print('=======================');
  }
}
