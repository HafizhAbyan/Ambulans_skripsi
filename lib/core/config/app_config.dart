enum BackendMode {
  mock,
  supabase;

  static BackendMode fromEnvironmentValue(String value) {
    final normalized = value.trim().toLowerCase();
    return switch (normalized) {
      'supabase' => BackendMode.supabase,
      _ => BackendMode.mock,
    };
  }
}

/// Runtime backend configuration injected via `--dart-define` or
/// `--dart-define-from-file=.env`.
class AppConfig {
  const AppConfig({
    required this.backendMode,
    this.supabaseUrl = '',
    this.supabaseAnonKey = '',
  });

  const AppConfig.mock()
      : backendMode = BackendMode.mock,
        supabaseUrl = '',
        supabaseAnonKey = '';

  factory AppConfig.fromEnvironment() {
    const rawMode = String.fromEnvironment(
      'BACKEND_MODE',
      defaultValue: 'mock',
    );
    const rawUrl = String.fromEnvironment(
      'SUPABASE_URL',
      defaultValue: '',
    );
    const rawAnonKey = String.fromEnvironment(
      'SUPABASE_ANON_KEY',
      defaultValue: '',
    );

    return AppConfig(
      backendMode: BackendMode.fromEnvironmentValue(rawMode),
      supabaseUrl: rawUrl.trim(),
      supabaseAnonKey: rawAnonKey.trim(),
    );
  }

  final BackendMode backendMode;
  final String supabaseUrl;
  final String supabaseAnonKey;

  bool get isSupabaseConfigured =>
      backendMode == BackendMode.supabase &&
      supabaseUrl.trim().isNotEmpty &&
      supabaseAnonKey.trim().isNotEmpty;

  String get modeLabel =>
      isSupabaseConfigured ? 'Cloud Demo (Supabase)' : 'Mock Lokal (Offline)';
}
