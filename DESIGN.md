# DESIGN.md: Dompetku (Clean Lime Bento Fintech)

Design Read: Aplikasi mobile keuangan pribadi multi mata uang untuk mahasiswa dan pengguna harian Indonesia, bergaya **Clean Lime Bento Fintech** berdasarkan acuan prompt dan 5 layar Figma, dial **ENERGY 2 / RHYTHM 2 / MOTION 1**.

## 1. Identitas & Jiwa Visual
- **Nama Produk:** Dompetku (Dompet Pribadi Multi Mata Uang)
- **Kepribadian:** Tegas, bersih, langsung pada keputusan finansial harian (berapa saldo bersih, berapa aman dipakai hari ini, kategori mana yang hampir habis).
- **Identity Motif:** Kartu gelap `#1B1F24` dengan garis busur konsentris halus di Beranda, berpasangan dengan aksen Electric Lime `#B6F03C` pada aksi utama dan navigasi floating pill putih yang seragam di seluruh tab.

## 2. Sistem Warna & Alasan Desain (R-01, R-25, R-29, R-31)
- **Kanvas Utama (`#F5F6F8`):** Off-white dingin untuk memberi kontras bersih bagi kartu putih tanpa silau.
- **Permukaan Kartu (`#FFFFFF`, border `1px #ECEEF2`):** Memisahkan kelompok data finansial tanpa bayangan tebal yang membuat layar terasa melayang.
- **Dark Accent / Hero (`#1B1F24`):** Digunakan secara selektif pada kartu Saldo Bersih dan tombol primer `Simpan Transaksi` untuk menciptakan satu titik fokus kuat per layar.
- **Primary Accent (`#B6F03C`, teks `#1B1F24`):** Satu warna aksen sadar-kontras untuk CTA utama (`Scan Struk`, tombol `+` tengah, chip aktif, toggle aktif) agar hirarki aksi langsung terbaca.
- **Teks Sekunder (`#59606B`):** Dipilih agar rasio kontras di atas `#FFFFFF` dan `#F5F6F8` tetap lolos WCAG AA (>= 4.5:1), menghindari abu-abu pudar yang sulit dibaca.
- **Warna Semantik Anggaran (selalu dipasangkan dengan label teks, tidak pernah warna saja):**
  - `Aman`: latar `#EEFBD1`, teks `#3F6212`, bar `#99D91F`
  - `Hampir Habis`: latar `#FFF4DF`, teks `#9A4707`, bar `#F5A623`
  - `Melebihi`: latar `#FDE8E8`, teks `#B91C1C`, bar `#F05252`
- **Pastel Grafik & Ikon Kategori (`fl_chart`):** Pink `#FF9EE8`, Sky Blue `#5EC8FF`, Peach `#FFC599`, Electric Lime `#B6F03C`, Slate `#D9DCE2`.

## 3. Tipografi (R-06)
- **Font:** `Plus Jakarta Sans` via `google_fonts` (dengan fallback sans-serif sistem saat offline penuh) karena angka tabular-nya bersih dan ramah dibaca untuk nominal Rupiah besar (`Rp4.850.000`).
- **Skala Mobile:**
  - Nominal Hero: `36sp`, Bold, tracking `-1.0`
  - Judul Halaman Top Bar (`pageTitleStyle`): `22sp`, Bold (`w700`), tracking `-0.4` (seragam di Beranda, Riwayat, Anggaran, Analitik)
  - Judul Bagian (`sectionTitleStyle`): `16.5sp`, Bold (`w700`)
  - Isi / Judul Transaksi: `15sp`, SemiBold
  - Label Sekunder / Meta: `12-13sp`, Medium (`#59606B`)

## 4. Bentuk, Elevasi, & Ritme (R-05, R-11, R-12)
- **Variasi Radius Terstruktur (menghindari pola serba pill 999px):**
  - Kartu utama & hero: `22-24px`
  - Lembar transaksi bawah (Beranda): `28px` sudut atas
  - Input form, tombol aksi utama, & kotak konten dalam: `14-16px`
  - Chip filter, pilihan kategori, & tombol sekunder: `12px`
  - Tag mikro status, badge sumber (`Manual`/`Struk`/`Notif`), & kode mata uang: `7-8px`
  - Navigasi floating bottom bar: `999px` (satu-satunya kapsul besar yang mengambang)
- **Elevasi Selektif:** Kartu statis duduk datar dengan border `1px #ECEEF2` tanpa bayangan; bayangan hanya dipakai pada `FloatingBottomNav` agar elevasi bermakna.
- **Ritme (`RHYTHM 2`):** Setiap layar punya satu fokus utama yang berbeda (Beranda: kartu gelap + strip harian + ring perhatian; Riwayat: pencarian + daftar per tanggal; Anggaran: ringkasan progres + kartu status; Analitik: donut chart interaktif + rincian delta; Catat Transaksi: input nominal besar + pratinjau dampak anggaran; Pengaturan: grid kurs 2x2 + konverter + otomasi).

## 5. Navigasi, Aksesibilitas, & Gerak (R-03, R-19, R-24, R-26, R-27, R-32)
- **Navigasi Seragam:** Floating white pill bar di 4 tab (`Beranda`, `Riwayat`, `Anggaran`, `Analitik`) dengan tombol bulat tengah `+` ke `Catat Transaksi`. Setiap layar menyediakan padding bawah >= `116px` agar item terakhir tidak pernah tertutup nav bar.
- **Target Sentuh:** Semua tombol, chip, dan kontrol interaktif minimal `44x44dp` dengan jarak aman antar target.
- **State Lengkap:** Setiap layar berbasis data memiliki state Loading (penjelas konteks), Empty (alasan + tombol aksi), dan Error (pesan kesalahan + tombol `Coba Lagi`).
- **Gerak (`MOTION 1`):** Transisi halus singkat (`180-220ms`) pada pergantian tab, pilihan filter, dan sorotan grafik; tanpa animasi loop tanpa henti.
