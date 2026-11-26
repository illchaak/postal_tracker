/// Параметри підключення до проєкту Supabase (Project Settings → API).
/// anon / publishable key є публічним ключем: доступ обмежують політики
/// бакета (Storage Policies). Секретний service_role key у застосунку
/// зберігати не можна.
class SupabaseConfig {
  SupabaseConfig._();

  static const String url = 'SUPABASE_URL';
  static const String anonKey = 'SUPABASE_ANON_KEY';

  /// Назва бакета для фото посилок і профілю.
  static const String bucket = 'postal-tracker';
}
