# Piposmart

Aplikasi Flutter untuk mengelola pesanan laundry. Pemilik outlet bisa membuat pesanan, memantau pembayaran, mencari nota dengan QR, dan melihat pesanan yang melewati estimasi.

Tangkapan layar menggunakan data contoh untuk menampilkan antarmuka tanpa membagikan data operasional.

[OpenAPI 3](docs/openapi.json) · [ERD dan skema data](docs/database.md) · [Kontribusi AI](docs/kontribusi.md)

| Beranda | Transaksi | Status | Akun |
| --- | --- | --- | --- |
| ![Beranda](docs/screens/home.png) | ![Transaksi](docs/screens/orders.png) | ![Status](docs/screens/status.png) | ![Akun](docs/screens/account.png) |

Halaman [notifikasi pesanan](docs/screens/notifications.png) menampilkan pesanan yang melewati estimasi berdasarkan data transaksi outlet.

## Mencoba aplikasi

Untuk instalasi lokal dengan seed, masuk dengan `owner@example.com` dan `PipoDemo!26`. Gunakan data fiktif. Akun ini disediakan khusus untuk penilaian. Jangan gunakan konfigurasi demo di produksi.

1. Di Beranda, periksa tab Keuangan, Ringkasan, dan Outlet. Penerimaan bersih dihitung dari transaksi yang sudah lunas dikurangi pengeluaran yang tercatat.
2. Tekan **+ Pesanan**, isi nama, pilih layanan, tentukan jumlah, harga, tanggal, dan status pembayaran. Simpan.
3. Pada Transaksi, cari nama atau nomor nota, gunakan filter pembayaran atau status proses. Urutkan berdasarkan waktu pembuatan atau estimasi. Navigasi halaman tersedia di bagian bawah daftar.
4. Tekan **Lihat Detail** untuk melihat QR, mengubah status, atau menghapus transaksi setelah konfirmasi.
5. Buka Status untuk melihat pesanan selesai, terlambat, dan yang masih harus diselesaikan. Buka Scan untuk membaca QR nota dari perangkat lain atau masukkan `TR/00001`.
6. Pilih Akun lalu **Keluar** untuk mencabut sesi.
7. Pilih Karyawan atau Pengeluaran untuk menambah, mengubah, atau menghapus data. Pilih Layanan atau Pelanggan untuk melihat ringkasan dari transaksi dan membuka daftar transaksi terkait.
8. Ketuk ikon lonceng di Beranda untuk membuka notifikasi pesanan yang melewati estimasi dan melihat detailnya.

## Menjalankan dengan Docker Compose

Prasyarat berupa Docker dengan Compose v2 dan koneksi internet saat build. Salin `.env.example` menjadi `.env`. Isi `DB_PASSWORD` dan `JWT_SECRET` dengan dua nilai acak berbeda. Contoh perintah PowerShell dari root repositori untuk membuat file baru pada instalasi pertama

```powershell
"DB_PASSWORD=$([guid]::NewGuid().ToString('N'))", "JWT_SECRET=$([guid]::NewGuid().ToString('N'))" | Set-Content .env -Encoding ascii
docker compose up --build
```

Buka [aplikasi lokal](http://127.0.0.1:8787). MySQL menjalankan migrasi dan seed saat volume baru diinisialisasi. Gunakan `docker compose down` untuk berhenti dan mempertahankan data. Jika port 8787 sudah dipakai demo lokal, ubah sisi kiri pemetaan port menjadi `127.0.0.1:8788:8787`, lalu gunakan port 8788 di browser.

Untuk volume database yang sudah dibuat oleh versi sebelumnya, jalankan isi `backend/db/migrations/002_operational.sql` dengan akun administrator pada database `piposmart` sebelum memulai API baru. Skrip inisialisasi Docker hanya berjalan pada volume baru.

## Menjalankan dari source

Lingkungan pengembangan menggunakan Flutter stable 3.50.3, Dart 3.14.3, Go 1.27.5, dan SQL yang kompatibel dengan MySQL 8.4. Contoh berikut menggunakan PowerShell. Gunakan database kosong dan akun aplikasi dengan hak SELECT, INSERT, UPDATE, DELETE untuk tabel di database ini.

### 1. Database

Di klien MySQL dari root proyek, gunakan akun administrator lokal untuk menjalankan perintah berikut. Ganti sandi contoh dengan nilai acak.

```sql
CREATE DATABASE piposmart CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE piposmart;
SOURCE backend/db/migrations/001_init.sql;
SOURCE backend/db/migrations/002_operational.sql;
SOURCE backend/db/seed.sql;
CREATE USER 'pipo'@'localhost' IDENTIFIED BY 'GANTI_SANDI';
GRANT SELECT, INSERT, UPDATE, DELETE ON piposmart.* TO 'pipo'@'localhost';
```

### 2. API

```powershell
cd backend
$env:DB_DSN='pipo:GANTI_SANDI@tcp(127.0.0.1:3306)/piposmart?timeout=5s'
$env:JWT_SECRET=[guid]::NewGuid().ToString('N')
$env:WEB_ORIGIN='http://localhost:8080'
go mod download
go run .
```

### 3. Flutter

Buka terminal kedua di root. Untuk menjalankan versi web

```powershell
cd frontend
flutter pub get
flutter run -d web-server --web-port 8080 --web-hostname localhost --dart-define=API_URL=http://127.0.0.1:8787
```

Buka [Flutter Web](http://localhost:8080). Untuk Android, siapkan Android SDK dan emulator, cek `flutter doctor` dan `flutter devices`, lalu jalankan `flutter run -d ID_EMULATOR --dart-define=API_URL=http://10.0.2.2:8787`. Gunakan ID yang muncul di daftar perangkat. HTTP diizinkan untuk build debug Android. Untuk perangkat fisik gunakan API HTTPS yang dapat dijangkau perangkat.

Untuk menyajikan frontend dari proses Go yang sama, jalankan `flutter build web --release --no-web-resources-cdn` di frontend. Dari backend, atur `$env:WEB_DIR='../frontend/build/web'` lalu jalankan kembali `go run .`. Web tanpa API_URL memakai origin halaman.

## Struktur dan pengujian

- `frontend/lib` berisi klien HTTP, login, navigasi, dashboard, daftar transaksi, editor, detail, dan pemindai. State memakai StatefulWidget, setState, dan FutureBuilder. Data bisnis diambil dari API.
- `backend/main.go` menangani HTTP, CORS, login bcrypt, JWT HS256 berdurasi 8 jam, dan pencabutan sesi saat logout. Token Flutter tersimpan di memori sehingga reload meminta login ulang.
- `backend/items.go` menangani validasi, ringkasan, CRUD, pencarian, filter, dan pagination delapan transaksi per halaman. Query membatasi data berdasarkan akun pemilik.
- `backend/db` memuat skema migrasi dan seed 20 transaksi dengan waktu relatif terhadap saat impor.
- `docs` berisi dokumentasi API, diagram, tangkapan layar, dan pengungkapan penggunaan AI.

Profil pemilik dan outlet dapat diubah di halaman Akun. Penggantian kata sandi memerlukan kata sandi lama, minimal 12 byte, dan akan mencabut seluruh sesi. API membatasi percobaan login per alamat IP pada setiap proses. Di belakang proxy, konfigurasi pembatasan harus disesuaikan pada lapisan proxy. Gunakan HTTPS dan pengelolaan rahasia yang layak sebelum digunakan di produksi.

Di folder frontend jalankan `flutter analyze`, lalu `flutter test`. Di backend gunakan `go test -v ./...`. Untuk menyertakan pengujian siklus transaksi, atur `TEST_DSN` ke database uji terpisah dengan seed yang sama, lalu jalankan `go test -count=1 -v ./...`. Tes membuat dan menghapus transaksi serta mencabut sesi akun demo.

## Batas cakupan

Fokus pengujian manual dan otomatis adalah Flutter Web dengan API Go serta MariaDB 10.4 dari XAMPP. Build APK, konfigurasi Docker dengan MySQL 8.4, dan kamera fisik belum diuji. Pemindai web memerlukan izin kamera, localhost atau HTTPS, dan akses ke pustaka pemindai web. Pencarian berdasarkan nomor tetap tersedia. Aplikasi mencatat pembayaran secara manual tanpa memproses uang. Data karyawan dan pengeluaran dapat ditambah, diubah, dan dihapus. Layanan dan pelanggan ditampilkan berdasarkan transaksi. Menu tambah outlet mengarah ke pengaturan outlet tunggal. Top Up hanya simulasi tanpa perubahan saldo. Promo hanya contoh ide, dan printer fisik serta ulasan Play Store belum terhubung.

Ilustrasi diambil dari paket aset tes. Logo Piposmart diambil dari [situs resmi Piposmart Laundry](https://www.piposmartlaundry.com/), karena logo dalam paket aset bertuliskan merek lain. Bentuk P diekstrak dari gambar resmi agar dapat diberi bayangan tanpa latar merah. Font Roboto disertakan bersama lisensinya. Pertahankan akses terbatas sesuai izin pemilik materi.
