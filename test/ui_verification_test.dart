import 'package:dompetku/main.dart';
import 'package:dompetku/providers/exchange_rate_provider.dart';
import 'package:dompetku/providers/wallet_provider.dart';
import 'package:dompetku/services/database_service.dart';
import 'package:dompetku/services/exchange_rate_service.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  Future<void> pumpDompetku(
    WidgetTester tester, {
    Size viewport = const Size(390, 844),
  }) async {
    tester.view.physicalSize = viewport;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final db = DatabaseService.inMemory();
    final wallet = WalletProvider(databaseService: db);
    await wallet.loadAllData();

    final rateService = ExchangeRateService(databaseService: db);
    final rates = ExchangeRateProvider(service: rateService);
    await rateService.loadCachedOrDefaultRates();

    await tester.pumpWidget(
      DompetkuApp(
        walletProvider: wallet,
        exchangeRateProvider: rates,
        skipSplash: true,
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('Click-through lengkap 6 layar Dompetku di viewport mobile 390x844', (
    tester,
  ) async {
    await pumpDompetku(tester, viewport: const Size(390, 844));

    expect(find.text('Halo, Sutha'), findsOneWidget);
    expect(find.text('Ringkasan Bulan Ini'), findsOneWidget);
    expect(find.text('Rp4.850.000'), findsOneWidget);
    expect(find.text('Aman Dipakai Hari Ini'), findsOneWidget);
    expect(find.text('Perlu Perhatian'), findsOneWidget);
    expect(find.text('Transaksi Terbaru'), findsOneWidget);

    expect(find.byIcon(Icons.settings_outlined), findsNothing);

    // Adaptive Beranda sheet must not overlap the Perlu Perhatian card initially.
    final attentionBottom =
        tester.getBottomLeft(find.byKey(const ValueKey('home_attention_card'))).dy;
    final sheetTop =
        tester.getTopLeft(find.byKey(const ValueKey('home_recent_sheet'))).dy;
    expect(sheetTop, greaterThanOrEqualTo(attentionBottom));

    await tester.tap(find.byTooltip('Kotak Masuk Notifikasi'));
    await tester.pumpAndSettle();
    expect(find.text('Kotak Masuk Notifikasi'), findsOneWidget);
    expect(find.text('Warung Makan'), findsOneWidget);
    expect(find.text('Tinjau & Simpan'), findsNWidgets(2));
    await tester.tap(find.byTooltip('Tutup kotak masuk'));
    await tester.pumpAndSettle();

    // Mouse-wheel scroll inside collapsed sheet auto-expands it to full screen.
    final initialSheetTop = tester.getTopLeft(find.text('Transaksi Terbaru')).dy;
    final pointer = TestPointer(1, PointerDeviceKind.mouse);
    final sheetCenter = tester.getCenter(find.text('Warung Bu Ulan'));
    await tester.sendEventToBinding(pointer.hover(sheetCenter));
    await tester.sendEventToBinding(pointer.scroll(const Offset(0, 120)));
    await tester.pumpAndSettle();
    final expandedSheetTop =
        tester.getTopLeft(find.text('Transaksi Terbaru')).dy;
    expect(expandedSheetTop, lessThan(initialSheetTop - 250));

    // Scroll up at top collapses sheet back down cleanly.
    await tester.sendEventToBinding(pointer.scroll(const Offset(0, -120)));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Riwayat'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Kotak Masuk Notifikasi'), findsOneWidget);
    expect(find.text('Cari catatan atau merchant...'), findsOneWidget);
    expect(find.text('USD / Asing'), findsOneWidget);

    await tester.ensureVisible(find.text('USD / Asing'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('USD / Asing'));
    await tester.pumpAndSettle();
    expect(find.text('Langganan Cloud'), findsOneWidget);
    expect(find.text('Steam Game'), findsOneWidget);
    expect(find.text('GoRide Kampus'), findsNothing);

    // Export CSV bottom sheet on filtered Riwayat shows all 3 scopes & both actions.
    await tester.tap(find.byTooltip('Ekspor transaksi ke CSV'));
    await tester.pumpAndSettle();
    expect(find.text('Ekspor Transaksi ke CSV'), findsOneWidget);
    expect(find.text('Sesuai Filter Riwayat'), findsOneWidget);
    expect(find.text('Bulan Ini'), findsOneWidget);
    expect(find.text('Semua Transaksi'), findsOneWidget);
    expect(find.text('Simpan ke Perangkat'), findsOneWidget);
    expect(find.text('Bagikan File CSV'), findsOneWidget);

    await tester.tap(find.text('Semua Transaksi'));
    await tester.pumpAndSettle();
    expect(find.textContaining('dompetku_semua_'), findsOneWidget);

    await tester.tap(find.byTooltip('Tutup ekspor CSV'));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Semua'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Semua'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Anggaran'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Kotak Masuk Notifikasi'), findsOneWidget);
    expect(find.text('Total Anggaran Terpakai'), findsOneWidget);
    expect(find.text('Tambah Kategori'), findsOneWidget);
    expect(find.text('Melebihi'), findsOneWidget);
    expect(find.text('Hampir Habis'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Tanpa anggaran'),
      250,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text('Tanpa anggaran'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Tambah Kategori'),
      -250,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(find.text('Tambah Kategori'));
    await tester.pumpAndSettle();
    expect(find.text('Kategori Baru'), findsOneWidget);
    await tester.tap(find.byTooltip('Tutup form kategori'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Analitik'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Kotak Masuk Notifikasi'), findsOneWidget);
    expect(find.text('Distribusi Pengeluaran'), findsOneWidget);
    expect(find.byTooltip('Pilih periode bulan'), findsOneWidget);
    expect(find.byTooltip('Bulan sebelumnya'), findsNothing);
    expect(find.text('Total Keluar'), findsOneWidget);

    await tester.tap(find.byTooltip('Pilih periode bulan'));
    await tester.pumpAndSettle();
    expect(find.text('Pilih Periode Bulan'), findsOneWidget);
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('Rincian per Kategori'),
      250,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text('Rincian per Kategori'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.add_rounded));
    await tester.pumpAndSettle();
    expect(find.text('Catat Transaksi'), findsOneWidget);
    expect(find.byTooltip('Scan Struk OCR'), findsOneWidget);
    expect(find.text('Scan Struk'), findsNothing);
    expect(find.text('Rp'), findsOneWidget);

    await tester.drag(find.byType(SingleChildScrollView), const Offset(0, -300));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Simpan Transaksi'));
    await tester.pumpAndSettle();
    expect(
      find.text('Masukkan nominal yang valid lebih besar dari 0.'),
      findsOneWidget,
    );

    await tester.drag(find.byType(SingleChildScrollView), const Offset(0, 300));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, '50000');
    await tester.pumpAndSettle();
    expect(find.text('50.000'), findsOneWidget);
    expect(find.textContaining('Dampak Anggaran'), findsOneWidget);

    await tester.drag(find.byType(SingleChildScrollView), const Offset(0, -300));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Simpan Transaksi'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Beranda'));
    await tester.pumpAndSettle();
    expect(find.text('Scan Struk'), findsOneWidget);
    expect(find.text('Kurs'), findsNothing);
    await tester.tap(find.textContaining('Offline'));
    await tester.pumpAndSettle();

    expect(find.text('Kurs & Pengaturan'), findsOneWidget);
    expect(find.text('Kurs Referensi'), findsOneWidget);
    expect(find.text('Konversi Mata Uang'), findsOneWidget);

    final settingsScrollable = find
        .descendant(
          of: find.byType(ListView),
          matching: find.byType(Scrollable),
        )
        .first;
    await tester.scrollUntilVisible(
      find.text('Ekspor Transaksi ke CSV'),
      250,
      scrollable: settingsScrollable,
    );
    expect(find.text('Simulasi Notifikasi Masuk'), findsOneWidget);
    expect(find.text('Ekspor Transaksi ke CSV'), findsOneWidget);

    await tester.ensureVisible(find.text('Simulasi Notifikasi Masuk'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Simulasi Notifikasi Masuk'));
    await tester.pumpAndSettle();
    expect(find.text('Tinjau'), findsOneWidget);
  });

  testWidgets('Zero layout overflow pada layar sempit 360x780 di semua tab', (
    tester,
  ) async {
    await pumpDompetku(tester, viewport: const Size(360, 780));

    expect(tester.takeException(), isNull);
    final attentionBottom =
        tester.getBottomLeft(find.byKey(const ValueKey('home_attention_card'))).dy;
    final sheetTop =
        tester.getTopLeft(find.byKey(const ValueKey('home_recent_sheet'))).dy;
    expect(sheetTop, greaterThanOrEqualTo(attentionBottom));

    await tester.tap(find.byTooltip('Kotak Masuk Notifikasi'));
    await tester.pumpAndSettle();
    expect(find.text('Tinjau & Simpan'), findsNWidgets(2));
    expect(tester.takeException(), isNull);
    await tester.tap(find.byTooltip('Tutup kotak masuk'));
    await tester.pumpAndSettle();

    for (final tab in ['Riwayat', 'Anggaran', 'Analitik', 'Beranda']) {
      await tester.tap(find.text(tab));
      await tester.pumpAndSettle();
      final err = tester.takeException();
      expect(err, isNull, reason: 'Overflow pada tab $tab: $err');
      if (tab == 'Riwayat') {
        await tester.tap(find.byTooltip('Ekspor transaksi ke CSV'));
        await tester.pumpAndSettle();
        expect(find.text('Simpan ke Perangkat'), findsOneWidget);
        expect(find.text('Bagikan File CSV'), findsOneWidget);
        expect(tester.takeException(), isNull);
        await tester.tap(find.byTooltip('Tutup ekspor CSV'));
        await tester.pumpAndSettle();
      }
    }
  });

  testWidgets('Alur lengkap Splash -> Onboarding 4 slide -> Beranda dinamis', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    SharedPreferences.setMockInitialValues({
      'hasSeenOnboarding': false,
    });

    final db = DatabaseService.inMemory();
    final wallet = WalletProvider(databaseService: db);
    final rateService = ExchangeRateService(databaseService: db);
    final rates = ExchangeRateProvider(service: rateService);

    await tester.pumpWidget(
      DompetkuApp(
        walletProvider: wallet,
        exchangeRateProvider: rates,
        skipSplash: false,
      ),
    );

    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Dompetku'), findsOneWidget);
    expect(find.text('Kelola Multi Mata Uang Lebih Tenang'), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 1300));
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('Catat Asing, Otomatis Rupiah'), findsOneWidget);
    expect(find.text('1 USD ≈ Rp16.000'), findsOneWidget);

    await tester.tap(find.text('SGD'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('1 SGD ≈ Rp11.900'), findsOneWidget);

    await tester.tap(find.text('Lanjut'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Catat dari Notif & Struk'), findsOneWidget);
    expect(find.text('QRIS · BRImo'), findsOneWidget);
    expect(find.text('GoPay'), findsOneWidget);
    expect(find.text('Aktifkan Deteksi Notifikasi'), findsOneWidget);

    await tester.tap(find.byTooltip('Slide sebelumnya'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Catat Asing, Otomatis Rupiah'), findsOneWidget);

    await tester.tap(find.text('Lanjut'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Catat dari Notif & Struk'), findsOneWidget);

    await tester.tap(find.text('Lanjut'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Tahu Batas Sebelum Jebol'), findsOneWidget);
    expect(find.text('Makan & Minum'), findsOneWidget);

    await tester.tap(find.text('Lanjut'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Mau Dipanggil Siapa?'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'Adit');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 220));
    expect(find.text('Halo, Adit'), findsOneWidget);

    await tester.tap(find.text('Mulai Sekarang'));
    await tester.pump();
    await tester.pumpAndSettle();

    expect(find.text('Ringkasan Bulan Ini'), findsOneWidget);
    expect(find.text('Halo, Adit'), findsOneWidget);

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool('hasSeenOnboarding'), isTrue);
    expect(prefs.getString('userDisplayName'), 'Adit');
    expect(tester.takeException(), isNull);
  });

  testWidgets('Splash melewati Onboarding saat hasSeenOnboarding = true', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    SharedPreferences.setMockInitialValues({
      'hasSeenOnboarding': true,
      'userDisplayName': 'Raditya',
    });

    final db = DatabaseService.inMemory();
    final wallet = WalletProvider(databaseService: db);
    final rateService = ExchangeRateService(databaseService: db);
    final rates = ExchangeRateProvider(service: rateService);

    await tester.pumpWidget(
      DompetkuApp(
        walletProvider: wallet,
        exchangeRateProvider: rates,
        skipSplash: false,
      ),
    );

    await tester.pump(const Duration(milliseconds: 1600));
    await tester.pumpAndSettle();

    expect(find.text('Ringkasan Bulan Ini'), findsOneWidget);
    expect(find.text('Halo, Raditya'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
