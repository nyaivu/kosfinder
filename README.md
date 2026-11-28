# KosFinder (v0.1.0)

Aplikasi mobile Android untuk mencari dan mengelola informasi kos secara cepat dan terstruktur, dibangun menggunakan **Flutter**, **Provider**, dan **Supabase**.

## Fitur Utama

### Pencari Kos (Tanpa Login)
- **Daftar Kos Publik:** Melihat daftar kos yang tersedia langsung dari beranda tanpa perlu login, lengkap dengan badge status ketersediaan (`Tersedia` / `Penuh`).
- **Pencarian & Filter:** Mencari kos berdasarkan nama atau area/wilayah, serta menyaring berdasarkan batas harga maksimal dan fasilitas utama (`AC`, `Wi-Fi`, `Kamar Mandi Dalam`, `Parkir`), lengkap dengan tombol reset filter.
- **Detail Kos:** Melihat informasi lengkap kos (nama, area, harga per bulan, fasilitas utama, status ketersediaan kamar, dan keterangan).
- **Penanganan Kondisi Luring:** Menampilkan status kosong dan pesan galat koneksi beserta tombol **Coba Lagi** tanpa crash.

### Pemilik Kos (Terautentikasi via Supabase Auth)
- **Daftar Akun, Login & Logout:** Autentikasi pemilik kos menggunakan email dan kata sandi.
- **Kelola Kos Milik Sendiri:** Menambah kos baru, mengubah data kos, dan menghapus kos (dengan dialog konfirmasi).
- **Ubah Cepat Ketersediaan Kamar:** Toggle langsung status `Tersedia` / `Penuh` dari halaman **Kelola Kos Saya** yang otomatis tersinkron ke daftar dan detail publik.
- **Proteksi RLS (Row Level Security):** Hak akses `INSERT`, `UPDATE`, dan `DELETE` ditegakkan di Supabase RLS berdasarkan `owner_id`.

### Lainnya
- **Halaman About:** Menampilkan informasi aplikasi dan identitas pengembang (`2455011013 - Marvello Adwitya Nyahu`).

## Cara Menjalankan

1. **Siapkan konfigurasi Supabase:**
   Salin file `.env.example` menjadi `.env` di root proyek, lalu isi dengan kredensial proyek Supabase Anda:
   ```env
   SUPABASE_URL=<url-proyek-supabase-anda>
   SUPABASE_ANON_KEY=<anon-publishable-key-anda>
   ```
   > **Keamanan:** Jangan pernah memasukkan file `.env` ke repository dan jangan pernah menggunakan `service_role` key di aplikasi.
2. **Unduh dependencies:**
   ```bash
   flutter pub get
   ```
3. **Jalankan aplikasi di emulator/device Android:**
   ```bash
   flutter run
   ```
4. **Verifikasi kualitas kode dan unit/widget test:**
   ```bash
   flutter analyze
   flutter test
   ```
5. **Build APK:**
   ```bash
   flutter build apk --release
   ```
   *(Jika konfigurasi signing release belum tersedia, gunakan `flutter build apk --debug` untuk build pengujian.)*

## Batasan Versi 1

Fitur-fitur berikut **belum termasuk** dalam rilis versi 1 (`v0.1.0`):
- Pembayaran atau transaksi sewa online.
- Chat / pesan langsung antara pencari dan pemilik kos.
- Ulasan dan rating kos.
- Rekomendasi berbasis AI.
- Verifikasi KTP / identitas pemilik kos.
- Upload foto kos dari galeri atau kamera.
- Peta interaktif lokasi kos.
