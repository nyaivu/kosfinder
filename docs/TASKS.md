# Daftar Task: KosFinder (Versi 1)

Aturan pengerjaan mengikuti [AGENTS.md](../AGENTS.md): kerjakan **satu task per permintaan**, jangan ubah file di luar daftar task, pastikan `flutter analyze` bersih + `flutter test` lulus + aplikasi berjalan di device, lalu buat **1 commit** dengan ID task (mis. `feat(T01): ...`). Setiap slice berakhir dengan aplikasi yang dapat dijalankan.

## Slice 1 — Daftar dan Detail Kos (+ Fondasi & About)

| ID | Tujuan | Story & AC Terkait | File yang Boleh Diubah | Cara Menguji | Status |
| :--- | :--- | :--- | :--- | :--- | :--- |
| T01 | Setup `--dart-define` (`AppConfig`), tambah package `provider` & `supabase_flutter` (dengan izin pengguna), shell `main.dart`, dan `AboutScreen` (`2455011013 - Marvello Adwitya Nyahu`). | Fondasi `US01`–`US07`, `AGENTS.md` | `pubspec.yaml`, `lib/config/app_config.dart`, `lib/screens/about_screen.dart`, `lib/main.dart`, `test/app_config_test.dart` | `flutter analyze`, `flutter test`, jalankan di device dengan `--dart-define` dan buka `AboutScreen`. | TODO |
| T02 | Buat model `Kos` dan `KosRepository` (ambil daftar & detail kos dari Supabase beserta pemetaan galat koneksi). | `US01` (`US01-AC1`, `US01-AC2`, `US01-AC3`), `US03` (`US03-AC1`, `US03-AC2`) | `lib/models/kos.dart`, `lib/repositories/kos_repository.dart`, `test/kos_model_test.dart` | `flutter analyze`, `flutter test` (uji konversi JSON `Kos` & penanganan error). | TODO |
| T03 | Buat `KosProvider` dan `KosListScreen` tanpa login (tampil daftar kos, status kosong, dan pesan koneksi gagal + tombol coba lagi). | `US01` (`US01-AC1`, `US01-AC2`, `US01-AC3`) | `lib/providers/kos_provider.dart`, `lib/screens/kos_list_screen.dart`, `lib/main.dart`, `test/kos_list_screen_test.dart` | `flutter analyze`, `flutter test` (widget isi/kosong/error), jalankan di device dan cek daftar kos tanpa login. | TODO |
| T04 | Buat `KosDetailScreen` dan navigasi dari `KosListScreen` (nama, harga bulanan, area, fasilitas, status kamar, dan coba lagi saat gagal muat). | `US03` (`US03-AC1`, `US03-AC2`) | `lib/screens/kos_detail_screen.dart`, `lib/screens/kos_list_screen.dart`, `test/kos_detail_screen_test.dart` | `flutter analyze`, `flutter test`, jalankan di device, ketuk item kos untuk buka detail, dan uji mode luring. | TODO |

## Slice 2 — Pencarian dan Filter

| ID | Tujuan | Story & AC Terkait | File yang Boleh Diubah | Cara Menguji | Status |
| :--- | :--- | :--- | :--- | :--- | :--- |
| T05 | Tambah logika query pencarian (nama/area) serta filter batas harga maksimal & fasilitas utama di `KosRepository` dan `KosProvider`. | `US02` (`US02-AC1`, `US02-AC2`) | `lib/repositories/kos_repository.dart`, `lib/providers/kos_provider.dart`, `test/kos_provider_filter_test.dart` | `flutter analyze`, `flutter test` (uji kombinasi kata kunci, harga maksimal, fasilitas, dan hasil kosong). | TODO |
| T06 | Tambah UI pencarian, filter harga maksimal & fasilitas utama, pesan hasil kosong, dan tombol reset di `KosListScreen`. | `US02` (`US02-AC1`, `US02-AC2`) | `lib/screens/kos_list_screen.dart`, `test/kos_search_filter_widget_test.dart` | `flutter analyze`, `flutter test`, jalankan di device lalu uji cari nama/area, filter, hasil kosong, dan reset. | TODO |

## Slice 3 — Login Pemilik

| ID | Tujuan | Story & AC Terkait | File yang Boleh Diubah | Cara Menguji | Status |
| :--- | :--- | :--- | :--- | :--- | :--- |
| T07 | Buat `AuthRepository` dan `AuthProvider` untuk daftar akun, login, logout, serta membaca sesi aktif Supabase Auth. | `US04` (`US04-AC1`, `US04-AC2`) | `lib/repositories/auth_repository.dart`, `lib/providers/auth_provider.dart`, `lib/main.dart`, `test/auth_provider_test.dart` | `flutter analyze`, `flutter test` (uji login/daftar sukses, kredensial salah, dan koneksi gagal). | TODO |
| T08 | Buat `AuthScreen`, tautan menu Pemilik Kos di `KosListScreen`, dan kerangka `OwnerKosListScreen` dengan tombol logout. | `US04` (`US04-AC1`, `US04-AC2`) | `lib/screens/auth_screen.dart`, `lib/screens/owner_kos_list_screen.dart`, `lib/screens/kos_list_screen.dart`, `test/auth_screen_test.dart` | `flutter analyze`, `flutter test`, jalankan di device untuk daftar akun, uji login salah/benar, masuk halaman pemilik, dan logout. | TODO |

## Slice 4 — Tambah, Ubah, Hapus Kos Milik Sendiri

| ID | Tujuan | Story & AC Terkait | File yang Boleh Diubah | Cara Menguji | Status |
| :--- | :--- | :--- | :--- | :--- | :--- |
| T09 | Implementasi `fetchOwnerKos`, `createKos`, `updateKos`, dan `deleteKos` di `KosRepository` & `KosProvider` (termasuk deteksi penolakan RLS). | `US05` (`US05-AC1`, `US05-AC2`), `US06` (`US06-AC1`, `US06-AC2`), `US07` (`US07-AC1`, `US07-AC2`) | `lib/repositories/kos_repository.dart`, `lib/providers/kos_provider.dart`, `test/kos_crud_provider_test.dart` | `flutter analyze`, `flutter test` (uji tambah, ubah, hapus, koneksi gagal, dan penolakan saat ubah/hapus milik orang lain). | TODO |
| T10 | Buat `KosFormScreen` dan hubungkan tombol tambah kos di `OwnerKosListScreen` (validasi input wajib/harga dan jaga isian saat gagal simpan). | `US05` (`US05-AC1`, `US05-AC2`) | `lib/screens/kos_form_screen.dart`, `lib/screens/owner_kos_list_screen.dart`, `test/kos_form_screen_test.dart` | `flutter analyze`, `flutter test`, jalankan di device untuk tambah kos valid, uji kolom kosong, dan uji simpan saat luring. | TODO |
| T11 | Aktifkan mode ubah di `KosFormScreen` serta aksi hapus (dengan dialog konfirmasi) di `OwnerKosListScreen` dan verifikasi proteksi RLS antar-pemilik. | `US06` (`US06-AC1`, `US06-AC2`), `US07` (`US07-AC1`, `US07-AC2`) | `lib/screens/owner_kos_list_screen.dart`, `lib/screens/kos_form_screen.dart`, `test/owner_kos_actions_test.dart` | `flutter analyze`, `flutter test`, jalankan di device untuk ubah/hapus kos sendiri dan uji penolakan RLS jika akun B mencoba ubah/hapus kos akun A. | TODO |

## Slice 5 (Bonus) — Ketersediaan Kamar

| ID | Tujuan | Story & AC Terkait | File yang Boleh Diubah | Cara Menguji | Status |
| :--- | :--- | :--- | :--- | :--- | :--- |
| T12 | Tambah kontrol ubah cepat status ketersediaan kamar (Tersedia/Penuh) di `OwnerKosListScreen` dan badge status di `KosListScreen` & `KosDetailScreen`. | `US03` (`US03-AC1`), `US06` (`US06-AC1`, `US06-AC2`) | `lib/providers/kos_provider.dart`, `lib/screens/owner_kos_list_screen.dart`, `lib/screens/kos_list_screen.dart`, `lib/screens/kos_detail_screen.dart`, `test/kos_availability_test.dart` | `flutter analyze`, `flutter test`, jalankan di device, ubah status Tersedia/Penuh dari pemilik, dan cek pembaruan di daftar & detail publik. | TODO |
