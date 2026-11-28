import 'package:flutter_dotenv/flutter_dotenv.dart';

/// Konfigurasi lingkungan aplikasi yang dibaca dari file `.env`.
class AppConfig {
  final String supabaseUrl;
  final String supabaseAnonKey;

  const AppConfig({
    required this.supabaseUrl,
    required this.supabaseAnonKey,
  });

  /// Membaca konfigurasi dari instance [dotenv] yang sudah dimuat.
  factory AppConfig.fromDotenv() {
    if (!dotenv.isInitialized) {
      throw StateError(
        'File .env belum dimuat. Pastikan file .env tersedia di root proyek '
        'dan berisi SUPABASE_URL serta SUPABASE_ANON_KEY.',
      );
    }
    return AppConfig.fromMap(dotenv.env);
  }

  /// Membaca konfigurasi dari peta key-value lingkungan.
  factory AppConfig.fromMap(Map<String, String> env) {
    return AppConfig(
      supabaseUrl: env['SUPABASE_URL'] ?? '',
      supabaseAnonKey: env['SUPABASE_ANON_KEY'] ?? '',
    );
  }

  /// Memastikan `SUPABASE_URL` dan `SUPABASE_ANON_KEY` terisi dan valid.
  void ensureValid() {
    final trimmedUrl = supabaseUrl.trim();
    final trimmedKey = supabaseAnonKey.trim();

    if (trimmedUrl.isEmpty || trimmedKey.isEmpty) {
      throw StateError(
        'Konfigurasi Supabase di file .env belum diisi. '
        'Salin .env.example menjadi .env lalu isi SUPABASE_URL dan '
        'SUPABASE_ANON_KEY.',
      );
    }

    final uri = Uri.tryParse(trimmedUrl);
    final hasValidScheme =
        uri != null && (uri.scheme == 'http' || uri.scheme == 'https');
    if (!hasValidScheme || uri.host.isEmpty) {
      throw StateError(
        'SUPABASE_URL tidak valid: "$trimmedUrl". '
        'Gunakan URL http atau https yang valid.',
      );
    }
  }
}
