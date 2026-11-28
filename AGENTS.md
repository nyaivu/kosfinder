# AGENTS.md — Aturan Kerja Agen AI

Dokumen ini menjadi pedoman wajib bagi agen AI saat mengerjakan proyek **KosFinder** (aplikasi mobile Android pencari dan pengelola kos).

## 1. Konteks Proyek & Dokumen Acuan

Selalu pelajari dan ikuti dokumen acuan proyek sebelum merencanakan atau menulis kode:
- `docs/PRD.md` — kebutuhan produk, scope versi 1, NFR, user stories, dan acceptance criteria.
- `docs/ARCHITECTURE.md` — rancangan arsitektur, struktur folder, alur data, dan skema backend.
- `docs/TASKS.md` — daftar task terpecah beserta ID task dan urutannya.

Jangan mengimplementasikan fitur di luar scope pada `docs/PRD.md` tanpa persetujuan pengguna.

## 2. Cara Kerja

- **Satu task per permintaan:** Kerjakan hanya satu task (sesuai ID di `docs/TASKS.md`) pada setiap permintaan.
- **Batasi ruang lingkup perubahan:** Jangan mengubah, memformat ulang, atau menghapus file di luar cakupan task yang diminta.
- **Rencanakan dulu untuk perubahan besar:** Jika task melibatkan perubahan struktur/arsitektur atau banyak file, buat rencana ringkas terlebih dahulu dan tunggu persetujuan sebelum menulis kode.
- **Pilih solusi paling sederhana:** Gunakan pendekatan paling ringkas, jelas, dan mudah dipelihara yang memenuhi kebutuhan task tanpa over-engineering.
- **Jangan menambah package tanpa persetujuan pengguna:** Dilarang menambahkan dependency baru di `pubspec.yaml` sebelum mendapat izin eksplisit dari pengguna.

## 3. Teknologi

- **Framework:** Flutter (target utama Android).
- **State Management:** Provider.
- **Backend & Auth:** Supabase.

## 4. Keamanan

- **Tidak ada key atau password di kode:** Dilarang menuliskan API key, password, token, atau kredensial apa pun secara hardcode di source code (gunakan konfigurasi lingkungan seperti `.env` yang sudah tercantum di `.gitignore` atau `--dart-define`).
- **`service_role` key dilarang keras di aplikasi:** Aplikasi Flutter hanya boleh menggunakan `anon`/publishable key yang aman untuk sisi klien; `service_role` key tidak pernah boleh dimasukkan atau dipakai di kode aplikasi.
- **Otorisasi di Supabase RLS:** Seluruh hak akses baca/tulis/ubah/hapus data wajib ditegakkan melalui **Row Level Security (RLS)** di Supabase (bukan hanya validasi di UI).

## 5. Aturan Git

- **Satu task satu commit:** Setiap task yang selesai dibuatkan tepat satu commit tersendiri.
- **Format pesan commit:** Pesan commit wajib mencantumkan ID task terkait (contoh: `feat(T01): ...` atau `[T01] ...`).

## 6. Definition of Done (DoD)

Sebuah task baru dianggap selesai apabila seluruh poin berikut terpenuhi dan dilaporkan secara jujur:
1. `flutter analyze` bersih (tanpa error maupun warning).
2. `flutter test` lulus seluruhnya.
3. Aplikasi berhasil dijalankan dan diverifikasi pada device/emulator.
4. Laporkan secara eksplisit apa saja bagian, skenario, atau pengujian yang **belum diuji**.

## 7. Identitas Halaman About

Pada halaman **About** aplikasi, wajib menampilkan NIM dan Nama pengembang berikut:
- `2455011013 - Marvello Adwitya Nyahu`
