/// Параметри підключення до проєкту Supabase (Project Settings → API).
/// anon / publishable key є публічним ключем: доступ обмежують політики
/// бакета (Storage Policies). Секретний service_role key у застосунку
/// зберігати не можна.
class SupabaseConfig {
  SupabaseConfig._();

  static const String url = 'https://uhvjqwsmmepquvpqvbta.supabase.co';
  static const String anonKey =
      'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6InVodmpxd3NtbWVwcXV2cHF2YnRhIiwicm9sZSI6ImFub24iLCJpYXQiOjE3OTYzMzc2MzAsImV4cCI6MjExMTkxMzYzMH0.1V7xYeeLo24P8j-gemRITxxAYjMc4asLY-pSLCgpdoE';

  /// Назва бакета для фото посилок і профілю.
  static const String bucket = 'postal-tracker';
}
