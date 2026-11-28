# PRD: KosFinder (Versi 1)

## 1. Masalah dan Tujuan Terukur

**Masalah:** Info kos tersebar di media sosial, grup WhatsApp, dan spanduk. Pencari kos sulit membandingkan harga bulanan, area, dan fasilitas secara cepat; pemilik kos sulit memperbarui ketersediaan kamar secara langsung.

**Tujuan Terukur:**
- Pencari kos dapat mencari, memfilter (harga maksimal & fasilitas utama), dan membuka detail kos dalam **≤ 3 langkah** tanpa login.
- Pemilik kos terautentikasi dapat menambah, mengubah, atau menghapus data kos miliknya dan tersinkron ke daftar publik dalam **≤ 5 detik**.
- Aplikasi menangani gagal jaringan tanpa crash pada **100%** skenario uji luring.

## 2. Pengguna

- **Pencari Kos:** Mahasiswa/masyarakat umum pencari kos di sekitar kampus (akses baca publik, tanpa login).
- **Pemilik Kos:** Pemilik/pengelola kos yang mempublikasikan dan mengelola data kos **miliknya sendiri** (wajib daftar & login via Supabase).

## 3. Scope Versi 1

**Masuk (In Scope):**
- Aplikasi mobile Android (**Flutter** + **Supabase**).
- **Pencari Kos:** lihat daftar kos, cari (nama atau area/wilayah), filter (batas harga maksimal & fasilitas utama), lihat halaman detail kos.
- **Pemilik Kos:** daftar akun, login, tambah data kos, ubah dan hapus data kos miliknya sendiri.

**TIDAK Masuk (Out of Scope):**
- Pembayaran online, chat/pesan langsung, ulasan & rating, rekomendasi AI, verifikasi KTP/identitas pemilik, upload foto dari galeri/kamera, dan peta interaktif.

## 4. Non-Functional Requirements (NFR)

- **Keamanan:** Supabase RLS membatasi `INSERT/UPDATE/DELETE` hanya untuk Pemilik Kos terautentikasi pada data dengan `owner_id` miliknya. *Uji:* coba `UPDATE/DELETE` kos milik akun lain via token berbeda → ditolak.
- **Keandalan:** Aplikasi tidak crash saat koneksi gagal, timeout, atau data kosong, dan selalu menampilkan pesan status + tombol coba lagi. *Uji:* matikan jaringan saat muat daftar dan simpan data.
- **Kemudahan Pakai:** Pencarian/filter dapat diakses ≤ 2 ketukan dari beranda; seluruh label dan pesan galat berbahasa Indonesia. *Uji:* walkthrough skenario pengguna baru.
- **Performa:** Muat daftar awal, hasil cari/filter, dan halaman detail selesai ≤ 3 detik pada koneksi 4G. *Uji:* ukur waktu respons API hingga render UI di Android.
- **Privasi:** Pencari kos tidak diminta data pribadi; kredensial dan token Pemilik Kos tidak dicatat di log maupun disimpan plaintext. *Uji:* inspeksi payload jaringan dan log debug.

## 5. User Stories

- **US01:** Sebagai Pencari Kos, saya ingin melihat daftar kos tersedia tanpa login, agar dapat langsung meninjau pilihan kos.
- **US02:** Sebagai Pencari Kos, saya ingin mencari kos berdasarkan nama/area serta menyaring harga maksimal dan fasilitas utama, agar cepat membandingkan kos sesuai kebutuhan.
- **US03:** Sebagai Pencari Kos, saya ingin membuka halaman detail kos, agar melihat rincian harga bulanan, area, fasilitas, dan status ketersediaan kamar.
- **US04:** Sebagai Pemilik Kos, saya ingin mendaftar akun dan login, agar dapat mengakses pengelolaan data kos milik saya.
- **US05:** Sebagai Pemilik Kos, saya ingin menambahkan data kos baru, agar kos saya terpublikasi di daftar pencari kos.
- **US06:** Sebagai Pemilik Kos, saya ingin mengubah data kos milik saya sendiri, agar harga, fasilitas, dan status kamar selalu akurat.
- **US07:** Sebagai Pemilik Kos, saya ingin menghapus data kos milik saya sendiri, agar kos yang sudah tidak disewakan tidak lagi tampil.

## 6. Acceptance Criteria

- **US01-AC1:** *Given* Pencari Kos belum login dan data kos tersedia, *When* beranda dibuka, *Then* sistem menampilkan daftar kos tanpa meminta login.
- **US01-AC2 (Data Kosong):** *Given* belum ada data kos di server, *When* beranda dibuka, *Then* sistem menampilkan pesan kosong informatif ("Belum ada kos tersedia") tanpa error.
- **US01-AC3 (Koneksi Gagal):** *Given* perangkat luring, *When* aplikasi memuat daftar kos, *Then* sistem menampilkan pesan gagal koneksi dan tombol coba lagi tanpa crash.
- **US02-AC1:** *Given* Pencari Kos di daftar kos, *When* mengisi kata kunci nama/area, batas harga maksimal, atau fasilitas utama, *Then* daftar hanya menampilkan kos yang memenuhi semua kriteria.
- **US02-AC2 (Data Kosong):** *Given* Pencari Kos menerapkan pencarian/filter, *When* tidak ada kos yang cocok, *Then* sistem menampilkan pesan hasil kosong dan opsi reset filter.
- **US03-AC1:** *Given* Pencari Kos di daftar kos, *When* memilih satu kos, *Then* sistem membuka detail kos berisi nama, harga bulanan, area, fasilitas utama, dan status kamar.
- **US03-AC2 (Koneksi Gagal):** *Given* perangkat luring saat membuka detail kos, *When* pengambilan detail gagal, *Then* sistem menampilkan pesan gagal memuat dan tombol coba lagi.
- **US04-AC1:** *Given* Pemilik Kos di layar autentikasi, *When* mendaftar akun valid lalu login, *Then* Supabase mengautentikasi sesi dan mengarahkan ke daftar kos miliknya.
- **US04-AC2 (Kredensial Salah / Koneksi Gagal):** *Given* email/kata sandi salah atau perangkat luring, *When* Pemilik Kos menekan login, *Then* akses ditolak, pesan galat tampil, dan tetap di layar login.
- **US05-AC1:** *Given* Pemilik Kos sudah login dan mengisi seluruh kolom wajib valid, *When* menekan simpan, *Then* data kos tersimpan di Supabase dengan `owner_id` miliknya dan muncul di daftar.
- **US05-AC2 (Validasi / Koneksi Gagal):** *Given* kolom wajib kosong, harga tidak valid, atau perangkat luring, *When* menekan simpan, *Then* penyimpanan dibatalkan, pesan galat tampil, dan isian formulir tetap terjaga.
- **US06-AC1:** *Given* Pemilik Kos sudah login di detail kos miliknya, *When* mengubah data (harga/fasilitas/status kamar) dan menyimpan, *Then* perubahan tersimpan di Supabase dan langsung tampil di katalog publik.
- **US06-AC2 (Ubah Kos Milik Orang Lain):** *Given* Pemilik Kos A mencoba mengubah data kos milik Pemilik Kos B (via UI atau API), *When* permintaan diproses, *Then* Supabase RLS menolak permintaan, data Pemilik B tidak berubah, dan pesan akses ditolak tampil.
- **US07-AC1:** *Given* Pemilik Kos sudah login dan memilih kos miliknya, *When* mengonfirmasi hapus, *Then* data terhapus dari Supabase dan hilang dari daftar publik maupun daftar pemilik.
- **US07-AC2 (Hapus Milik Orang Lain / Koneksi Gagal):** *Given* Pemilik Kos A mencoba menghapus kos Pemilik B atau perangkat luring saat menghapus kos sendiri, *When* aksi dijalankan, *Then* data tetap utuh di server dan pesan akses ditolak/koneksi gagal tampil.

## 7. Daftar Pertanyaan (Hal yang Masih Ambigu)

1. **Skema data & fasilitas tetap:** Apa saja kolom wajib kos (alamat teks, tipe putra/putri/campur, jumlah kamar vs status tersedia/penuh) dan daftar tetap "fasilitas utama" untuk filter?
2. **Kontak pemilik:** Karena chat tidak masuk versi 1, apakah detail kos menampilkan nomor HP/WhatsApp pemilik atau tanpa kontak sama sekali?
3. **Visibilitas kos penuh:** Apakah kos berstatus penuh tetap tampil di daftar publik dengan label "Penuh" atau disembunyikan otomatis?
4. **Alur autentikasi pemilik:** Apakah registrasi cukup email + kata sandi tanpa verifikasi email, dan apakah lupa kata sandi/logout masuk versi 1?
5. **Tampilan tanpa foto:** Karena upload foto tidak masuk versi 1, apakah daftar/detail kos tampil tanpa gambar atau memakai placeholder bawaan?
6. **Cakupan area & target angka:** Apakah area/wilayah memakai daftar tetap sekitar kampus tertentu atau teks bebas, serta apakah ada target jumlah kos/pengguna awal?
