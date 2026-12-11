# 🌸 WALKELAS — Wali Kelas Digital

Aplikasi administrasi kelas berbasis online untuk wali kelas: kelola data siswa, absensi, nilai, catatan perkembangan, pengumuman, jadwal, pesan dengan orang tua, administrasi, dan laporan — semuanya tersimpan permanen di database cloud **Supabase**, dengan desain **Elegant Soft Pink Aesthetic** dan tampilan responsif untuk HP maupun komputer.

Semua panduan di bawah ini bisa dijalankan **dari browser HP Android/iPhone**, tanpa komputer dan tanpa aplikasi tambahan.

---

## 📑 Daftar Isi

1. [Yang Anda butuhkan](#1--yang-anda-butuhkan)
2. [Bikin database Supabase (10 menit)](#2--bikin-database-supabase)
3. [Jalankan skema & keamanan database](#3--jalankan-skema--keamanan-database)
4. [Buat akun wali kelas](#4--buat-akun-wali-kelas)
5. [Unggah website ke GitHub Pages](#5--unggah-website-ke-github-pages)
6. [Sambungkan website ke Supabase](#6--sambungkan-website-ke-supabase)
7. [Uji coba](#7--uji-coba)
8. [Panduan penggunaan harian](#8--panduan-penggunaan-harian)
9. [Perbarui website setelah ada perubahan](#9--perbarui-website-setelah-ada-perubahan)
10. [Struktur file](#10--struktur-file)
11. [Keamanan data](#11--keamanan-data)
12. [Jika terjadi masalah](#12--jika-terjadi-masalah)

---

## 1️⃣ Yang Anda Butuhkan

- **HP atau komputer** dengan browser modern (Chrome/Safari).
- **Email aktif** untuk: akun GitHub, akun Supabase, dan akun wali kelas.
- Koneksi internet.
- File proyek WALKELAS ini (folder `walkelas`).

---

## 2️⃣ Bikin Database Supabase

> Supabase adalah "server" aplikasi ini: menyimpan data, akun login, dan file. Paket gratisnya cukup untuk satu kelas.

### Langkah 2.1 — Daftar

1. Buka **https://supabase.com** di browser.
2. Ketuk **Start your project** → **Sign up** → daftar dengan GitHub atau email.
3. Buka email Anda, klik tautan konfirmasi dari Supabase.

### Langkah 2.2 — Buat Project

1. Setelah masuk, ketuk **New project**.
2. Isi:
   - **Name**: `walkelas` (atau nama apa pun)
   - **Database Password**: buat password kuat, **catat dan simpan** di catatan HP Anda (ini password database, bukan password akun Anda).
   - **Region**: pilih yang terdekat, misal `Southeast Asia (Singapore)`.
3. Ketuk **Create new project** dan tunggu ± 2 menit sampai muncul tulisan berwarna hijau.

### Langkah 2.3 — Matikan konfirmasi email supaya mudah

Akun siswa/orang tua dibuat oleh wali kelas, jadi konfirmasi email tambahan tidak perlu:

1. Di panel kiri Supabase, buka **Authentication → Providers → Email**.
2. Matikan (off) saklar **Confirm email**.
3. Klik **Save**.

> Jika Anda ingin tetap mengaktifkan konfirmasi email, boleh — akun baru harus klik tautan verifikasi di email mereka sebelum bisa masuk.

---

## 3️⃣ Jalankan Skema & Keamanan Database

Di sinilah "otak" aplikasi dibuat: tabel-tabel, relasi, dan keamanan akses.

1. Di panel kiri Supabase, klik ikon **SQL Editor** (gambar terminal) → **New query**.
2. Buka file **`supabase/schema.sql`** dari folder proyek ini di HP Anda (bisa dengan aplikasi File Manager atau teks editor seperti **Acode** / **Quick Edit**; di komputer cukup buka dengan Notepad).
3. **Salin seluruh isinya** (Ctrl+A → Ctrl+C / di HP: tekan lama → Pilih semua → Salin).
4. **Tempel** ke kotak SQL Editor Supabase.
5. Klik **Run** ( tombol ▶ ). Tunggu sampai muncul tulisan **Success. No rows returned**.
6. Klik **New query** lagi.
7. Buka file **`supabase/rls-policies.sql`**, salin seluruh isinya, tempel, klik **Run** lagi.

> ✅ Kalau dua-duanya sukses, database Anda sudah punya 23 tabel + kebijakan keamanan (RLS) yang memastikan setiap kelas dan keluarga hanya bisa melihat datanya sendiri.

### ⚠️ PENTING: ganti kode undangan

Skema tadi membuat satu kode undangan default untuk membuat akun **wali kelas pertama**:

```
WALKELAS-SETUP-2024
```

Setelah akun wali kelas Anda jadi (langkah 4), **ganti kode ini** agar orang lain tidak bisa membuat akun wali kelas:

1. Di Supabase buka **Table Editor → app_settings**.
2. Baris `teacher_setup_invite_code` → pada kolom **value**, ganti nilainya dengan kode rahasia baru Anda (misal kombinasi acak seperti `KELAS8A-XYZ-9931`).
3. Jangan lupa tekan **Enter/simpan**. Simpan kode itu di tempat aman.

---

## 4️⃣ Buat Akun Wali Kelas

WALKELAS sengaja **tidak menyediakan pendaftaran bebas** — kalau bebas, siapa pun bisa mendaftar sebagai admin kelas. Akun wali kelas dibuat dengan **kode undangan**.

1. Saat website sudah online (setelah langkah 5–6), buka halaman **`daftar-wali.html`** (contoh: `https://username.github.io/walkelas/daftar-wali.html`).
   - Saat belum online, Anda bisa menguji dari HP dengan buka file `daftar-wali.html` langsung di browser (Chrome) — tapi konfigurasi Supabase (langkah 6) harus sudah diisi dulu.
2. Isi form: **kode undangan**, nama lengkap Anda, email, password (min. 6 karakter), no. HP.
3. Klik **Buat Akun Wali Kelas**.
4. Setelah sukses, masuk lewat **login.html** dengan email & password tadi.

Akun **siswa** dan **orang tua** TIDAK perlu didaftarkan sendiri: Anda membuatnya nanti dari menu **Data Siswa** (tombol 🔑 pada siswa = akun siswa; tombol **Hubungkan Orang Tua** = akun orang tua sekaligus terverifikasi dengan anaknya).

---

## 5️⃣ Unggah Website ke GitHub Pages

GitHub Pages membuat website Anda bisa diakses dunia lewat URL seperti `https://username.github.io/walkelas/`.

### Langkah 5.1 — Bikin akun & repository

1. Buka **https://github.com** → **Sign up** → daftar dengan email.
2. Setelah masuk, ketuk ikon **+** (pojok kanan atas) → **New repository**.
3. Isi:
   - **Repository name**: `walkelas` (huruf kecil semua, tanpa spasi)
   - Visibilitas: **Public** (syarat GitHub Pages gratis)
4. Klik **Create repository**.

### Langkah 5.2 — Unggah file (dari browser HP — tanpa aplikasi git)

1. Di halaman repository baru Anda, klik tautan **uploading an existing file**.
2. **Penting**: file di dalam folder `assets` dan `supabase` harus masuk ke folder dengan nama sama. Cara termudah dari HP:
   1. Zip semua isi folder proyek ini di file manager HP Anda (tahan lama folder → Zip), lalu di GitHub upload area pilih **drag files** — GitHub versi web tidak bisa mengekstrak zip, jadi ekstrak dulu di HP lalu unggah per folder.
   2. Atau di komputer: seret seluruh isi folder `walkelas` ke area upload.
   - Struktur yang benar di repository:

     ```
     index.html
     login.html
     ... (file html lainnya)
     assets/
       css/style.css
       js/lib.js
       js/app.js
       images/
     supabase/
       config.js
       schema.sql
       rls-policies.sql
     README.md
     ```

3. Setelah semua terunggah, tulis pesan commit singkat (misal `versi pertama`) → klik **Commit changes**.

> 💡 Untuk membuat subfolder `assets/css` dsb. langsung di GitHub: klik **Add file → Create new file**, ketik `assets/css/style.css` — GitHub otomatis membuat foldernya; tempel isi file, lalu **Commit**. Ulangi untuk setiap file.

### Langkah 5.3 — Aktifkan GitHub Pages

1. Di repository Anda, buka tab **Settings**.
2. Menu kiri pilih **Pages**.
3. Pada bagian **Build and deployment**:
   - **Source**: `Deploy from a branch`
   - **Branch**: `main` — folder `/ (root)` → **Save**.
4. Tunggu 1–5 menit, lalu muat ulang halaman Settings → muncul kotak hijau bertuliskan:
   **"Your site is live at https://username.github.io/walkelas/"** ← ini alamat website Anda! 🎉

> URL mengikuti nama repository; tidak perlu pengaturan base path tambahan karena semua tautan di kode ditulis relatif (mis. `assets/css/style.css`), yang berfungsi otomatis di subfolder mana pun.

---

## 6️⃣ Sambungkan Website ke Supabase

1. Di dashboard Supabase Anda, buka **Settings (⚙) → API**.
2. Salin dua nilai:
   - **Project URL** — bentuknya `https://abcdxxxx.supabase.co`
   - **anon public** key — panjang, diawali `eyJ...`
3. Edit file **`supabase/config.js`** di repository GitHub Anda:
   - Buka file di GitHub → ikon pensil (✏) **Edit this file**.
   - Ganti:

     ```js
     const SUPABASE_URL = 'PASTE_URL_SUPABASE_ANDA_DISINI';
     const SUPABASE_ANON_KEY = 'PASTE_ANON_KEY_ANDA_DISINI';
     ```

     menjadi (contoh):

     ```js
     const SUPABASE_URL = 'https://abcdxxxx.supabase.co';
     const SUPABASE_ANON_KEY = 'eyJhbGciOi...';
     ```

   - **Commit changes**.
4. Tunggu ± 1 menit (GitHub Pages akan memperbarui situs), buka website Anda, dan login.

> 🔒 **Keamanan**: anon key memang dirancang untuk dipasang di frontend — aksesnya dibatasi oleh kebijakan RLS yang sudah Anda pasang. **JANGAN PERNAH** menaruh `service_role` key di config.js atau tempat frontend mana pun.

---

## 7️⃣ Uji Coba

Lakukan berurutan; jika ada langkah gagal, lihat [Bagian 12](#12--jika-terjadi-masalah).

1. ✅ Buka `https://username.github.io/walkelas/` → landing page pink WALKELAS tampil.
2. ✅ Buka `daftar-wali.html` → buat akun wali kelas dengan kode undangan.
3. ✅ Login → masuk ke **Dashboard Wali Kelas**.
4. ✅ Menu **Profil & Setelan** → buat profil kelas (misal `VIII-A`).
5. ✅ Menu **Data Siswa** → tambah 1–2 siswa percobaan (jangan pakai data siswa asli dulu).
6. ✅ Pada baris siswa, ketuk 🔑 → buat akun login untuk siswa → coba login sebagai siswa (dashboard siswa tampil, tanpa menu mengelola).
7. ✅ Ketuk **Hubungkan Orang Tua** → buat akun orang tua → login sebagai orang tua → dashboard anak tampil.
8. ✅ Menu **Absensi** → buka/buat sesi hari ini → tandai hadir → **Simpan** → cek di akun siswa/orang tua: kehadiran terlihat.
9. ✅ Menu **Nilai** → buat komponen → input nilai → **publikasikan** → cek akun siswa/orang tua: nilai muncul. (Sebelum dipublikasikan: tidak muncul.)
10. ✅ Menu **Pengumuman** → buat pengumuman → cek notifikasi 🔔 di akun siswa/orang tua.
11. ✅ Menu **Pesan** → kirim pesan ke orang tua → balas dari akun orang tua → status dibaca muncul.
12. ✅ Menu **Laporan** → pilih jenis → tampilkan → cetak/PDF.
13. ✅ Uji keamanan: dari akun siswa, coba buka `dashboard-wali.html` → otomatis ditolak dan dialihkan; tambahkan siswa di kelas lain (buat kelas kedua via akun wali kelas lain) → siswa kelas A tidak bisa melihat kelas B (dijamin RLS).

Setelah semua lolos: **hapus data siswa percobaan**, lalu baru masukkan data siswa asli (bisa lewat form atau Import CSV).

---

## 8️⃣ Panduan Penggunaan Harian

### 👩‍🏫 Wali Kelas
- **Dashboard**: angka & grafik kehadiran otomatis dari database.
- **Data Siswa**: tambah/edit/hapus, cari, filter, foto, Import CSV (kolom: `nis;nama;jenis_kelamin;tempat_lahir;tanggal_lahir;agama;alamat;nisn;no_hp;email;nama_ayah;nama_ibu;nama_wali;hp_orang_tua;alamat_orang_tua`), Export CSV, cetak.
- **Absensi**: pilih tanggal → tandai semua hadir dengan 1 tombol → ubah yang berbeda → simpan. Rekap bulanan + grafik tersedia di tab kedua.
- **Nilai**: buat komponen per mapel/semester dengan bobot → input nilai seluruh kelas sekaligus → **publikasikan** bila siap dibaca siswa/ortu.
- **Catatan Siswa**: 9 kategori; pilih visibilitas per catatan: 🔒 pribadi / 🎒 siswa / 👨‍👩‍👧 orang tua / keduanya.
- **Pengumuman & Pesan**: lampiran dokumen didukung; pesan 2 arah dengan orang tua, ada status dibaca.
- **Jadwal & Agenda**: jadwal pelajaran per hari, agenda bergambar kalender, piket.
- **Administrasi**: pengurus, prestasi, pelanggaran, inventaris, mutasi siswa, arsip surat, daftar kontak, buku induk.
- **Laporan**: 8 jenis laporan difilter per periode → cetak / simpan PDF / export CSV (Excel).

### 🎒 Siswa (read-only)
Melihat profil, teman sekelas, jadwal hari ini, kehadiran pribadi, nilai yang sudah dipublikasikan, pengumuman, agenda, piket, prestasi pribadi, dan catatan yang dibagikan.

### 👨‍👩‍👧 Orang Tua (read-only + kirim pesan)
Melihat data anak (bisa >1 anak, pilih lewat dropdown), kehadiran, nilai terpublikasi, catatan yang dibagikan, pengumuman, agenda, serta berkirim pesan ke wali kelas.

---

## 9️⃣ Perbarui Website Setelah Ada Perubahan

Mengubah kode/isi website: edit file di repository GitHub (ikon ✏ Edit) → **Commit changes** → GitHub Pages otomatis memperbarui situs dalam 1–2 menit. Perubahan data (siswa, absensi, dst.) tidak perlu langkah ini — langsung tersimpan di Supabase.

---

## 🔟 Struktur File

```
walkelas/
├── index.html               Landing page (deskripsi + tombol masuk)
├── login.html               Login 3 peran + pengalihan otomatis
├── daftar-wali.html         Aktivasi akun wali kelas (kode undangan)
├── reset-password.html       Lupa password + set password baru
├── dashboard-wali.html      Dashboard wali kelas (statistik, grafik)
├── dashboard-siswa.html     Dashboard siswa
├── dashboard-orangtua.html  Dashboard orang tua (multi-anak)
├── siswa.html               CRUD siswa, foto, import/export CSV, buat akun
├── absensi.html             Absensi harian + rekap + grafik (3 peran)
├── nilai.html               Komponen, bobot, input, publikasi (3 peran)
├── catatan-siswa.html       Catatan + 4 tingkat visibilitas (3 peran)
├── pengumuman.html          Pengumuman + lampiran (3 peran)
├── pesan.html               Pesan wali kelas ↔ orang tua
├── jadwal.html              Jadwal pelajaran, kalender agenda, piket
├── administrasi.html        Pengurus, prestasi, pelanggaran, inventaris,
│                            mutasi, arsip, kontak, buku induk
├── laporan.html             8 laporan: filter, cetak, PDF, CSV
├── profil.html              Profil, foto, ganti password, profil kelas
├── assets/
│   ├── css/style.css        Tema Elegant Soft Pink, responsif
│   └── js/lib.js             Helper (toast, modal, format, upload, CSV)
│   └── js/app.js             Shell: sidebar per peran, guard, notifikasi
├── supabase/
│   ├── config.js            URL + anon key (satu-satunya yang diedit)
│   ├── schema.sql           23 tabel, index, trigger, RPC, bucket
│   └── rls-policies.sql      Row Level Security semua tabel + storage
└── README.md                Panduan ini
```

---

## 1️⃣1️⃣ Keamanan Data

Ditegakkan di database (bukan sekadar disembunyikan dari tampilan):

- **RLS aktif di semua 23 tabel**: wali kelas hanya kelasnya; siswa hanya data dirinya; orang tua hanya anak terverifikasi; tanpa akses silang antar kelas.
- **Nilai & absensi** hanya bisa ditulis wali kelas; siswa/orang tua hanya membaca.
- **Catatan privat** wali kelas ditolak database bila diakses siswa/orang tua.
- **Pendaftaran wali kelas** memakai kode undangan (RPC `validate_setup_invite_code`); tidak ada pendaftaran publik untuk peran admin.
- **Akun siswa & orang tua** dibuat via RPC `security definer` yang memeriksa kepemilikan kelas terlebih dahulu.
- **Nilai siswa/ortu** hanya tampil bila komponen penilaian **dipublikasikan**.
- **anon key saja** di frontend; `service_role` tidak pernah diekspos.
- **Notifikasi & pesan** hanya bisa dibaca penerima yang berhak.
- **audit_logs & app_settings** tidak bisa dibaca klien sama sekali.
- Saran tambahan: di Supabase **Authentication → Providers → Email** matikan pendaftaran bebas (sudah default aman karena aplikasi tidak menyediakan form signup publik selain aktivasi wali kelas berkode).

---

## 1️⃣2️⃣ Jika Terjadi Masalah

| Gejala | Sebab & Solusi |
|---|---|
| Halaman menampilkan banner "Supabase belum dikonfigurasi" | `supabase/config.js` belum diisi URL & anon key (lihat langkah 6), atau cache browser — coba segarkan halaman. |
| Login gagal: "Email atau password salah" | Pastikan email/password benar; jika akun baru dibuat dan konfirmasi email aktif, klik dulu tautan verifikasi di email. |
| Login gagal: "Profil tidak ditemukan" | `schema.sql` belum dijalankan, atau akun dibuat tanpa lewat `daftar-wali.html`/modul yang benar. Jalankan ulang langkah 3. |
| Tombol "Buka/Buat Sesi" absensi error | RLS belum terpasang → jalankan `rls-policies.sql`. |
| Gagal membuat akun siswa/ortu ("Siswa tidak ditemukan di kelas Anda") | Anda login sebagai wali kelas yang bukan pemilik kelas siswa tsb, atau belum membuat profil kelas. |
| Upload foto/dokumen gagal | Jalankan ulang bagian bucket `schema.sql` (bagian 16) — bucket `student-photos` & `class-documents` harus ada. Ukuran maks wajar 2–5MB. |
| Grafik tidak tampil | Koneksi lambat saat memuat Chart.js dari CDN; coba muat ulang dengan wifi. |
| Website tidak bisa dibuka setelah commit | Cek **Settings → Pages**: branch harus `main`, folder `/ (root)`; tunggu 2–5 menit. |
| Ingin mulai dari awal (hapus semua data) | Di Supabase: **SQL Editor** jalankan `drop schema public cascade; create schema public;` lalu ulangi langkah 3. ⚠️ Semua data hilang. |
| Lupa password wali kelas | Gunakan tautan **Lupa password?** di halaman login. |

---

## 📄 Lisensi & Catatan

Proyek ini dibuat untuk keperluan administrasi wali kelas. Aplikasi **tidak mengirim data ke pihak ketiga mana pun selain Supabase milik Anda sendiri**. Anda memegang penuh kendali atas data: akun Supabase, database, dan file hosting semuanya atas nama Anda.

**Jangan pernah mengisi data siswa palsu di produksi**, gunakan data asli setelah semua fitur teruji. Foto siswa bersifat opsional — jika sekolah/ortu tidak mengizinkan foto, cukup kosongkan.
