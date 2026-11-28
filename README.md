# KosFinder

Aplikasi mobile Android pencari dan pengelola informasi kos menggunakan Flutter, Provider, dan Supabase.

## Cara Menjalankan

1. Salin file `.env.example` menjadi `.env` di root proyek:
   - `SUPABASE_URL=<url-proyek-supabase-anda>`
   - `SUPABASE_ANON_KEY=<anon-publishable-key-anda>`
   *(Jangan commit file `.env` dan jangan pernah menggunakan `service_role` key di aplikasi.)*
2. Unduh dependencies:
   ```bash
   flutter pub get
   ```
3. Jalankan aplikasi di emulator/device Android:
   ```bash
   flutter run
   ```
4. Verifikasi kualitas kode dan test:
   ```bash
   flutter analyze
   flutter test
   ```
