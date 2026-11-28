# Arsitektur: KosFinder (Versi 1)

Dokumen ini merancang arsitektur paling sederhana untuk memenuhi [PRD.md](PRD.md) dan aturan pada [AGENTS.md](../AGENTS.md).

## 1. Komponen Aplikasi (Screen - Provider - Repository - Supabase)

Struktur kode di `lib/` dibagi dalam lapisan searah berikut:

| Lapisan & Komponen | Tugas Utama | Story Terkait |
| :--- | :--- | :--- |
| **Config (`AppConfig`)** | Membaca `SUPABASE_URL` & `SUPABASE_ANON_KEY` dari file `.env` (`flutter_dotenv`). | `US01`–`US07` |
| **Model (`Kos`)** | Representasi data kos & konversi JSON dari/ke Supabase. | `US01`–`US03`, `US05`–`US07` |
| **Repository (`KosRepository`)** | Query daftar, cari/filter, detail, tambah, ubah, dan hapus tabel `kos`; memetakan galat jaringan/RLS. | `US01`, `US02`, `US03`, `US05`, `US06`, `US07` |
| **Repository (`AuthRepository`)** | Register, login, logout, dan pembacaan sesi aktif via Supabase Auth. | `US04` (prasyarat `US05`–`US07`) |
| **Provider (`KosProvider`)** | Mengelola state daftar kos, kriteria cari/filter, loading/kosong/error, dan aksi CRUD pemilik. | `US01`, `US02`, `US03`, `US05`, `US06`, `US07` |
| **Provider (`AuthProvider`)** | Mengelola state autentikasi Pemilik Kos, status loading/error login & daftar. | `US04` (prasyarat `US05`–`US07`) |
| **Screen (UI)** | Merender state dari Provider, validasi form dasar, dan meneruskan aksi user. | `US01`–`US07`, `AGENTS.md` |

## 2. Daftar Layar dan Alur Navigasi

- **`KosListScreen` (`US01`, `US02`):** Beranda publik tanpa login; menampilkan daftar kos, pencarian nama/area, filter harga maksimal & fasilitas utama, status kosong/galat + coba lagi, serta akses ke menu Pemilik Kos dan About.
- **`KosDetailScreen` (`US03`):** Detail kos (nama, harga bulanan, area, fasilitas, status ketersediaan kamar, deskripsi).
- **`AuthScreen` (`US04`):** Form login dan daftar akun Pemilik Kos (email & kata sandi).
- **`OwnerKosListScreen` (`US05`, `US06`, `US07`):** Daftar kos milik pemilik yang login, tombol tambah, ubah, hapus (konfirmasi), dan logout.
- **`KosFormScreen` (`US05`, `US06`):** Form tambah/ubah data kos milik sendiri.
- **`AboutScreen` (`AGENTS.md`):** Halaman tentang aplikasi yang menampilkan `2455011013 - Marvello Adwitya Nyahu`.

**Alur Navigasi:**
1. `KosListScreen` → ketuk item → `KosDetailScreen`.
2. `KosListScreen` → ikon/menu About → `AboutScreen`.
3. `KosListScreen` → menu Pemilik Kos → jika belum login ke `AuthScreen` lalu masuk ke `OwnerKosListScreen`; jika sudah login langsung ke `OwnerKosListScreen`.
4. `OwnerKosListScreen` → tambah/ubah → `KosFormScreen` → simpan → kembali ke `OwnerKosListScreen`.

## 3. Rencana Database (Supabase PostgreSQL)

Skema didefinisikan pada `supabase/migrations/001_init.sql` dengan satu tabel utama `public.kos`:

- **Kolom `public.kos`:**
  - `id` (`uuid`, PK, `gen_random_uuid()`)
  - `owner_id` (`uuid`, `NOT NULL`, FK → `auth.users(id) ON DELETE CASCADE`, default `auth.uid()`)
  - `name` (`text`, `NOT NULL`)
  - `area` (`text`, `NOT NULL`)
  - `monthly_price` (`integer`, `NOT NULL`, `CHECK (monthly_price > 0)`) — bertipe angka
  - `facilities` (`text[]`, `NOT NULL`, default `'{}'`)
  - `is_available` (`boolean`, `NOT NULL`, default `true`)
  - `description` (`text`, `NOT NULL`, default `''`)
  - `created_at` & `updated_at` (`timestamptz`, `NOT NULL`, default `now()`)
- **Relasi:** Banyak baris `public.kos` berelasi ke satu akun pada `auth.users` melalui `owner_id`.
- **Aturan Akses (Row Level Security / RLS):**
  - **Melihat (`SELECT`):** `anon` dan `authenticated` boleh membaca semua baris (`USING (true)`).
  - **Menambah (`INSERT`):** Hanya `authenticated` dengan `WITH CHECK (auth.uid() = owner_id)`.
  - **Mengubah (`UPDATE`):** Hanya `authenticated` pemilik baris (`USING (auth.uid() = owner_id)` dan `WITH CHECK (auth.uid() = owner_id)`).
  - **Menghapus (`DELETE`):** Hanya `authenticated` pemilik baris (`USING (auth.uid() = owner_id)`).

## 4. Konfigurasi Lingkungan

- `SUPABASE_URL` dan `SUPABASE_ANON_KEY` tidak boleh ditulis hardcode di source code.
- Nilai disimpan pada file `.env` di root proyek (diabaikan oleh `.gitignore`, gunakan `.env.example` sebagai template) dan dimuat saat startup menggunakan `flutter_dotenv` oleh `AppConfig` (gagal-cepat dengan pesan jelas bila file/variabel kosong).
- `service_role` key dilarang keras dimasukkan ke kode aplikasi maupun file `.env`.

## 5. Cara Rilis (Build APK & GitHub Release)

1. Pastikan file `.env` berisi `SUPABASE_URL` dan `SUPABASE_ANON_KEY` yang valid, `flutter analyze` bersih, dan `flutter test` lulus.
2. Bangun APK rilis:
   `flutter build apk --release`
3. Hasil APK di `build/app/outputs/flutter-apk/app-release.apk` diuji di perangkat Android.
4. Buat tag versi (mis. `v1.0.0`) lalu unggah `app-release.apk` sebagai aset pada **GitHub Releases**.

## 6. Package yang Dibutuhkan

| Package | Alasan | Story Terkait |
| :--- | :--- | :--- |
| `provider` | State management sederhana (`ChangeNotifier`) untuk memisahkan UI (`Screen`) dan logika akses data (`Repository`). | `US01`–`US07` |
| `supabase_flutter` | Klien resmi Supabase untuk query/filter/mutasi tabel `kos` dan autentikasi + penyimpanan sesi Pemilik Kos. | `US01`–`US07` (`US04` untuk Auth) |
| `flutter_dotenv` | Memuat konfigurasi `SUPABASE_URL` dan `SUPABASE_ANON_KEY` dari file `.env` tanpa menuliskannya di source code. | `US01`–`US07` |

*Catatan: Penambahan package baru lainnya ke `pubspec.yaml` tetap memerlukan persetujuan pengguna.*
