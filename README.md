# Undian Lomba Tutur Kitab Suci

Aplikasi web statis (GitHub Pages) + database Supabase.
Peserta mengundi dari HP masing-masing, panitia memantau dan mengelola dari `admin.html`.

## Cara kerja
- Data peserta dan materi (cerita, perikop, kuota) ada di Google Sheet.
- Panitia menekan **Sinkronkan dari Google Sheet** di `admin.html`. Data disalin ke Supabase.
- Peserta membuka `index.html`, memilih nama, menekan **Undi Sekarang**.
- Undian berjalan di database (fungsi `draw_story`): satu peserta satu kali, kuota tiap cerita (kolom JUMLAH PESERTA) tidak akan terlewati, dan setiap slot yang masih tersisa berpeluang sama.

## Langkah pemasangan

### 1. Supabase
1. Buka project Supabase, menu **SQL Editor**, lalu **New query**.
2. Tempel seluruh isi `supabase.sql`, lalu **Run**.
3. Menu **Authentication > Users > Add user**: buat akun panitia (email + kata sandi), centang *Auto Confirm User*.
4. Menu **Authentication > Sign In / Providers**: matikan pendaftaran mandiri (*Allow new users to sign up*), supaya hanya akun buatan Anda yang bisa masuk ke panel admin.
5. Menu **Project Settings > API**: salin **Project URL** dan **anon public key**.

### 2. Google Sheet
- Tab harus bernama persis `MATERI` dan `PESERTA`.
- Bagikan dengan **Siapa saja yang memiliki link: Viewer**.
- Kolom MATERI: `NO. CERITA | JUDUL | PERIKOP BACAAN | JUMLAH PESERTA`
- Kolom PESERTA: `No. | NAMA PESERTA | LINGKUNGAN`
- Nomor di kolom pertama harus angka. Baris judul atau baris kosong diabaikan otomatis.

### 3. Konfigurasi
Edit `config.js`: isi `SUPABASE_URL` dan `SUPABASE_ANON_KEY`. Jangan memakai `service_role` key.

### 4. GitHub Pages
1. Buat repositori baru di GitHub, unggah semua file di folder ini.
2. **Settings > Pages > Build and deployment**: Source = *Deploy from a branch*, Branch = `main`, folder `/ (root)`.
3. Alamatnya: `https://NAMA-AKUN.github.io/NAMA-REPO/` (peserta) dan `.../admin.html` (panitia).

## Hari acara
1. Buka `admin.html`, masuk, tekan **Sinkronkan dari Google Sheet**, cek ringkasan (total kuota harus ≥ jumlah peserta).
2. Bagikan link peserta (bisa dibuat QR code). Undian masih **DITUTUP** sehingga peserta belum bisa mengundi.
3. Saat siap, tekan **Buka undian**.
4. Pantau hasil secara langsung. Tombol **Reset** menghapus hasil satu peserta bila perlu mengundi ulang.
5. Setelah selesai, **Tutup undian** dan **Unduh hasil (CSV)**.

## Catatan
- Jika Sheet diubah, tekan sinkron lagi. Baris yang dihapus dari Sheet tidak otomatis terhapus di database.
- Peserta memilih nama dari daftar tanpa PIN. Peserta yang sudah mengundi bisa membuka kembali hasilnya dengan memilih namanya lagi. Jika ingin lebih ketat, bisa ditambah PIN per peserta.
- Jika Sheet gagal terbaca saat sinkron, pastikan pengaturan berbagi dan nama tab sudah benar.
