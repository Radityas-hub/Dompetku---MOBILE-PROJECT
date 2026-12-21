# Dompetku (Dompet Pribadi Multi Mata Uang)

Aplikasi mobile pencatatan keuangan pribadi multi mata uang berbasis **Flutter** untuk tugas **UAS Pemrograman Mobile**, dirancang dengan sistem visual **Clean Lime Bento Fintech** (Bahasa Indonesia).

![Dompetku App Showcase](docs/screenshots/dompetku_showcase.jpg)

## Identitas Mahasiswa
- **Nama:** I Made Sutha Raditya
- **NIM:** 2401020046
- **Judul Aplikasi:** Dompetku (Dompet Pribadi Multi Mata Uang)
- **Video Demo Aplikasi (Loom):** [Tonton Demo Dompetku di Loom](https://www.loom.com/share/32f9459c026d42339f5a3a3ddb610361)

## Fitur Utama
1. **Splash Screen & Onboarding Interaktif (4 Slide)**
   - Splash screen beranimasi *spring scale* dan *ambient lime glow* sembari memuat database SQLite lokal serta cache kurs.
   - Onboarding 4 slide pure Flutter: Orbit Multi Mata Uang interaktif (`USD`, `SGD`, `EUR`, `JPY` terhadap `IDR`), Mockup Notifikasi & izin listener Android, Demo Live Status Anggaran (`Aman` / `Hampir Habis` / `Melebihi`), dan personalisasi nama panggilan (`shared_preferences`).
2. **Beranda (`Ringkasan Bulan Ini`)**
   - Kartu saldo bersih bulanan dengan ringkasan total pemasukan dan pengeluaran.
   - Aksi cepat **Scan Struk**, strip **Aman Dipakai Hari Ini** berdasarkan sisa anggaran dan sisa hari bulan berjalan, serta kartu **Perlu Perhatian** dengan mini progress ring (`fl_chart`).
   - Sheet **Transaksi Terbaru** adaptif (tidak menimpa kartu atas) yang dapat ditarik ke layar penuh, plus badge **`Offline · Kurs [tanggal]`** saat perangkat tidak terhubung ke internet.
   - Tombol **Kotak Masuk Notifikasi** dengan badge jumlah antrean yang seragam di pojok kanan header seluruh tab utama.
3. **Riwayat Transaksi & Ekspor CSV (Fitur Bonus)**
   - Pencarian transaksi berdasarkan catatan, merchant, kategori, atau kode mata uang.
   - Filter cepat (`Semua`, `Pengeluaran`, `Pemasukan`, `USD / Asing`, dan filter per bulan) serta pengelompokan daftar per tanggal dengan CRUD lengkap (Tambah, Edit, Hapus).
   - **Ekspor Transaksi ke CSV:** tombol ekspor sejajar search bar membuka bottom sheet pilihan cakupan data (**Bulan Ini**, **Semua Transaksi**, atau **Sesuai Filter Riwayat**), mendukung **Simpan ke Perangkat** (langsung ke folder `Download/` via Android `MediaStore`) dan **Bagikan File CSV** (format UTF-8 BOM siap Excel & Google Sheets).
4. **Catat & Edit Transaksi**
   - Satu pintu untuk input manual, hasil **Scan Struk OCR** (`image_picker` + `google_mlkit_text_recognition` + contoh demo OCR lewat tombol kamera di dalam kartu nominal), dan konfirmasi notifikasi pembayaran.
   - Format nominal Rupiah real-time (`14.000`, `114.890`) dengan prefiks mata uang otomatis, dropdown multi mata uang (`IDR`, `USD`, `SGD`, `EUR`, `JPY`), pratinjau konversi live ke IDR beserta tanggal kursnya, dan snapshot kurs permanen per transaksi.
   - **Live Budget Impact Preview** sebelum menyimpan serta validasi form yang jelas.
5. **Anggaran & Kategori**
   - Kartu ringkasan **Total Anggaran Terpakai** yang dihitung dinamis dari database lokal.
   - Tombol Electric Lime **+ Tambah Kategori** dan CRUD kategori/batas anggaran bulanan (nama, nominal, warna pastel, ikon).
   - Indikator status otomatis: `Aman`, `Hampir Habis`, `Melebihi`, serta `Tanpa anggaran` (tanpa status/bar) untuk kategori tanpa batas.
6. **Analitik Bulanan**
   - Grafik lingkaran (*Donut Chart*) interaktif pengeluaran per kategori menggunakan `fl_chart` dengan pemilih periode bulan inline langsung di kartu **Distribusi Pengeluaran**.
   - Legenda pill pastel interaktif dan daftar **Rincian per Kategori** dengan porsi persentase serta perbandingan terhadap bulan sebelumnya.
7. **Kurs & Pengaturan**
   - Kurs referensi publik dari **Frankfurter API** (`USD`, `SGD`, `EUR`, `JPY` terhadap `IDR`) dengan cache SQLite lokal dan fallback offline otomatis.
   - Kalkulator konversi mata uang cepat, toggle listener notifikasi Android (`notification_listener_service`) + **Simulasi Notifikasi Masuk**, **Putar Ulang Onboarding**, dan pengelolaan data demo.

## Aturan Bisnis
- **Ambang Status Anggaran** (`lib/logic/budget_calculator.dart`):
  - `Aman`: pemakaian `< 80%` anggaran (contoh: `Rp790.000 / Rp1.000.000`).
  - `Hampir Habis`: pemakaian `80%` sampai `< 100%` anggaran (contoh: `Rp800.000 / Rp1.000.000`).
  - `Melebihi`: pemakaian `>= 100%` anggaran (contoh: `Rp1.050.000 / Rp1.000.000`).
  - Kategori tanpa anggaran (`null` atau `<= 0`) tidak diberi status.
- **Konversi & Fallback Offline** (`lib/logic/currency_converter.dart` & `lib/services/exchange_rate_service.dart`):
  - Kurs terbaru dari Frankfurter API disimpan di SQLite perangkat beserta tanggal pembaruannya.
  - Saat tidak ada internet, aplikasi memakai kurs terakhir tersimpan dan menampilkan tanggal kurs beserta label `Offline`.
- **Safe-to-Spend Harian:** `(totalAnggaran - totalTerpakai) / sisaHariBulanIni`, dijepit ke `Rp0` jika negatif.

## Arsitektur & Tech Stack
- **Framework:** Flutter (stable) & Dart 3
- **State Management:** `provider` (`ChangeNotifier`)
- **Database & Preferensi Lokal:** `sqflite`, `shared_preferences`
- **HTTP & API Kurs:** `http` -> `https://api.frankfurter.dev/v1/latest?base=USD&symbols=IDR,SGD,EUR,JPY`
- **Grafik, Font, & Format:** `fl_chart`, `google_fonts` (`Plus Jakarta Sans`), `intl`
- **OCR, Notifikasi, & Ekspor CSV:** `image_picker`, `google_mlkit_text_recognition`, `notification_listener_service`, `path_provider`, `share_plus`, Android `MediaStore.Downloads`

```text
lib/
  models/       # Model data lengkap (fromMap/toMap & fromJson/toJson)
  logic/        # Aturan bisnis pure Dart tanpa import widget Flutter
  services/     # SQLite database, Frankfurter API, OCR, & notification listener
  providers/    # WalletProvider & ExchangeRateProvider (ChangeNotifier)
  screens/      # Splash, Onboarding, Beranda, Riwayat, Catat, Anggaran, Analitik, Pengaturan
  widgets/      # Navigasi bawah, tombol notifikasi header, sheet ekspor CSV, inbox sheet, state views
  theme/        # Sistem desain Clean Lime Bento Fintech
  main.dart
test/
  business_rules_test.dart
  ui_verification_test.dart
```

## Cara Menjalankan Proyek
### Prasyarat
- Flutter SDK versi stable terbaru (`flutter --version`)
- Android Studio / Android SDK atau emulator/perangkat Android dengan USB Debugging aktif

### Langkah Menjalankan
1. Clone repositori ini:
   ```bash
   git clone https://github.com/Radityas-hub/Dompetku---MOBILE-PROJECT.git
   cd Dompetku---MOBILE-PROJECT
   ```
2. Unduh seluruh dependensi:
   ```bash
   flutter pub get
   ```
3. Jalankan aplikasi di perangkat Android / emulator:
   ```bash
   flutter run
   ```
4. Jalankan analisis statis dan seluruh unit & widget test:
   ```bash
   flutter analyze
   flutter test
   ```
5. Membuat file APK Release:
   ```bash
   flutter build apk --release
   ```
   File APK hasil build tersedia di `build/app/outputs/flutter-apk/app-release.apk`.

## Screenshot Aplikasi

| 1. Onboarding Multi Mata Uang | 2. Catat Transaksi & Live Dampak | 3. Beranda (Ringkasan Bulan Ini) |
| :---: | :---: | :---: |
| ![Onboarding Multi Mata Uang](docs/screenshots/01_onboarding.jpg) | ![Catat Transaksi](docs/screenshots/02_catat_transaksi.jpg) | ![Beranda](docs/screenshots/03_beranda.jpg) |

| 4. Kotak Masuk Notifikasi | 5. Anggaran & Status Kategori | 6. Analitik & Ekspor CSV |
| :---: | :---: | :---: |
| ![Kotak Masuk Notifikasi](docs/screenshots/04_notifikasi.jpg) | ![Anggaran dan Kategori](docs/screenshots/05_anggaran.jpg) | ![Analitik dan Ekspor CSV](docs/screenshots/06_analitik_csv.jpg) |
