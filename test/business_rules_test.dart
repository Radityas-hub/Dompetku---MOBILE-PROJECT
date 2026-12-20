import 'package:dompetku/logic/budget_calculator.dart';
import 'package:dompetku/logic/csv_exporter.dart';
import 'package:dompetku/logic/currency_converter.dart';
import 'package:dompetku/logic/notification_parser.dart';
import 'package:dompetku/logic/receipt_parser.dart';
import 'package:dompetku/models/category_model.dart';
import 'package:dompetku/models/exchange_rate_model.dart';
import 'package:dompetku/models/transaction_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Aturan Status Anggaran Kategori', () {
    test('1. Anggaran Rp1.000.000, terpakai Rp790.000 menghasilkan status Aman', () {
      final status = BudgetCalculator.calculateBudgetStatus(
        spent: 790000,
        budgetLimit: 1000000,
      );

      expect(status, BudgetStatus.aman);
      expect(status?.label, 'Aman');
    });

    test('2. Anggaran Rp1.000.000, terpakai Rp800.000 menghasilkan status Hampir Habis', () {
      final status = BudgetCalculator.calculateBudgetStatus(
        spent: 800000,
        budgetLimit: 1000000,
      );

      expect(status, BudgetStatus.hampirHabis);
      expect(status?.label, 'Hampir Habis');
    });

    test('3. Anggaran Rp1.000.000, terpakai Rp1.050.000 menghasilkan status Melebihi', () {
      final status = BudgetCalculator.calculateBudgetStatus(
        spent: 1050000,
        budgetLimit: 1000000,
      );

      expect(status, BudgetStatus.melebihi);
      expect(status?.label, 'Melebihi');
    });

    test('4. Kategori tanpa anggaran (null atau 0) mengembalikan null tanpa status', () {
      final nullBudgetStatus = BudgetCalculator.calculateBudgetStatus(
        spent: 405000,
        budgetLimit: null,
      );
      final zeroBudgetStatus = BudgetCalculator.calculateBudgetStatus(
        spent: 405000,
        budgetLimit: 0,
      );

      expect(nullBudgetStatus, isNull);
      expect(zeroBudgetStatus, isNull);
    });

    test('Live Budget Impact Preview menghitung lonjakan persentase dan status', () {
      final impact = BudgetCalculator.calculateBudgetImpact(
        currentSpent: 740000,
        additionalAmount: 180000,
        budgetLimit: 1000000,
      );

      expect(impact, isNotNull);
      expect(impact!.beforePercent, 74);
      expect(impact.afterPercent, 92);
      expect(impact.beforeStatus, BudgetStatus.aman);
      expect(impact.afterStatus, BudgetStatus.hampirHabis);
    });
  });

  group('Konversi Mata Uang & Offline Fallback', () {
    test('5. Konversi mata uang asing ke IDR menggunakan kurs aktif dan fallback offline', () {
      final rateDate = DateTime(2026, 12, 19);
      final cachedRates = {
        'USD': ExchangeRateModel(
          currencyCode: 'USD',
          rateToIdr: 16000,
          lastUpdated: rateDate,
          isOfflineFallback: false,
        ),
        'SGD': ExchangeRateModel(
          currencyCode: 'SGD',
          rateToIdr: 11900,
          lastUpdated: rateDate,
          isOfflineFallback: true,
        ),
      };

      final usdOnline = CurrencyConverter.convertToIdr(
        amount: 20.0,
        currencyCode: 'USD',
        rates: cachedRates,
        isOffline: false,
      );
      expect(usdOnline.amountInIdr, 320000);
      expect(usdOnline.exchangeRateUsed, 16000);
      expect(usdOnline.isOfflineFallback, isFalse);

      // Saat offline dan mata uang belum ada di cache, fallback default digunakan.
      final eurOfflineFallback = CurrencyConverter.convertToIdr(
        amount: 10.0,
        currencyCode: 'EUR',
        rates: cachedRates,
        isOffline: true,
        fallbackDate: rateDate,
      );
      expect(eurOfflineFallback.exchangeRateUsed, 16850);
      expect(eurOfflineFallback.amountInIdr, 168500);
      expect(eurOfflineFallback.isOfflineFallback, isTrue);
    });

    test('Parser Frankfurter API mengubah base USD menjadi kurs terhadap IDR', () {
      final apiPayload = {
        'amount': 1.0,
        'base': 'USD',
        'date': '2026-12-18',
        'rates': {
          'IDR': 16000.0,
          'SGD': 1.3445,
          'EUR': 0.9495,
          'JPY': 153.846,
        },
      };

      final parsed = CurrencyConverter.parseFrankfurterResponse(apiPayload);
      expect(parsed['USD']?.rateToIdr, 16000.0);
      expect(parsed['SGD']?.rateToIdr, closeTo(11900.33, 1.0));
      expect(parsed['EUR']?.rateToIdr, closeTo(16850.97, 1.0));
      expect(parsed['JPY']?.rateToIdr, closeTo(104.0, 0.5));
      expect(parsed['USD']?.isOfflineFallback, isFalse);
    });
  });

  group('Safe-to-Spend Harian', () {
    test('6. Menghitung aman dipakai harian dan menjepit hasil negatif menjadi Rp0', () {
      final normalDaily = BudgetCalculator.calculateSafeToSpendDaily(
        totalBudget: 3500000,
        totalSpent: 2650000,
        remainingDaysInMonth: 10,
      );
      expect(normalDaily, 85000);

      final overspentDaily = BudgetCalculator.calculateSafeToSpendDaily(
        totalBudget: 2000000,
        totalSpent: 2450000,
        remainingDaysInMonth: 12,
      );
      expect(overspentDaily, 0);
    });
  });

  group('Parser Notifikasi & Struk OCR', () {
    test('7. Parser notifikasi meloloskan pembayaran valid dan menolak pesan promo', () {
      final expenseNotif = NotificationParser.parseNotification(
        appName: 'GoPay',
        title: 'Pembayaran QRIS Berhasil',
        body: 'Pembayaran Rp35.000 di Warung Makan berhasil dibayar.',
      );
      expect(expenseNotif, isNotNull);
      expect(expenseNotif!.detectedAmount, 35000);
      expect(expenseNotif.detectedType, TransactionType.expense);
      expect(expenseNotif.suggestedMerchant, 'Warung Makan');

      final incomeNotif = NotificationParser.parseNotification(
        appName: 'BCA Mobile',
        title: 'Transfer Masuk',
        body: 'Dana masuk sebesar Rp150.000 dari Patungan Proyek Kampus berhasil diterima.',
      );
      expect(incomeNotif, isNotNull);
      expect(incomeNotif!.detectedAmount, 150000);
      expect(incomeNotif.detectedType, TransactionType.income);

      final promoNotif = NotificationParser.parseNotification(
        appName: 'GoPay',
        title: 'Promo Cashback 50%',
        body: 'Dapatkan diskon hingga Rp50.000 dan menangkan hadiah menarik hari ini!',
      );
      expect(promoNotif, isNull);
    });

    test('Parser struk OCR mengekstrak nominal TOTAL, tanggal, dan merchant', () {
      const sampleReceipt = '''
WARUNG KOPI BALI
Tanggal: 19/12/2026
Americano         Rp22.000
Croissant         Rp28.000
SUBTOTAL          Rp50.000
TOTAL BAYAR       Rp50.000
''';

      final parsed = ReceiptParser.parseText(sampleReceipt);
      expect(parsed.amount, 50000);
      expect(parsed.currencyCode, 'IDR');
      expect(parsed.date, DateTime(2026, 12, 19));
      expect(parsed.merchantName, 'WARUNG KOPI BALI');
    });
  });

  group('Generator CSV Transaksi', () {
    test('8. Generator CSV membuat header wajib dan baris multi mata uang dengan benar', () {
      final categoriesById = {
        1: const CategoryModel(
          id: 1,
          name: 'Makan & Minum',
          type: TransactionType.expense,
          iconName: 'restaurant',
          colorValue: 0xFFFFC599,
        ),
        2: const CategoryModel(
          id: 2,
          name: 'Tagihan',
          type: TransactionType.expense,
          iconName: 'receipt_long',
          colorValue: 0xFF5EC8FF,
        ),
      };

      final transactions = [
        TransactionModel(
          id: 1,
          type: TransactionType.expense,
          categoryId: 1,
          originalAmount: 35000,
          currencyCode: 'IDR',
          exchangeRateUsed: 1,
          amountInIdr: 35000,
          date: DateTime(2026, 12, 19),
          note: 'Warung Makan, Nasi Campur',
          source: TransactionSource.notification,
        ),
        TransactionModel(
          id: 2,
          type: TransactionType.expense,
          categoryId: 2,
          originalAmount: 20.0,
          currencyCode: 'USD',
          exchangeRateUsed: 16000,
          amountInIdr: 320000,
          date: DateTime(2026, 12, 18),
          note: 'Langganan Cloud',
          source: TransactionSource.manual,
        ),
      ];

      final csv = CsvExporter.generateCsv(
        transactions: transactions,
        categoriesById: categoriesById,
      );
      final lines = csv.trim().split('\n');

      expect(
        lines.first,
        'Tanggal,Tipe,Kategori,NominalAsli,MataUang,Kurs,NominalIDR,Sumber,Catatan',
      );
      expect(
        lines[1],
        '2026-12-19,Pengeluaran,Makan & Minum,35000,IDR,1,35000,Notif,"Warung Makan, Nasi Campur"',
      );
      expect(
        lines[2],
        '2026-12-18,Pengeluaran,Tagihan,20,USD,16000,320000,Manual,Langganan Cloud',
      );
    });

    test('Helper UTF-8 BOM dan penamaan file CSV menghasilkan format bersih', () {
      const sample = 'A,B\n1,2\n';
      final withBom = CsvExporter.withUtf8Bom(sample);
      expect(withBom.startsWith('\uFEFF'), isTrue);
      expect(CsvExporter.withUtf8Bom(withBom), withBom);

      expect(
        CsvExporter.buildFileName(
          labelSlug: 'Desember 2026',
          includeDateStamp: false,
        ),
        'dompetku_desember_2026.csv',
      );
      expect(
        CsvExporter.buildFileName(
          labelSlug: 'semua',
          now: DateTime(2026, 12, 20),
        ),
        'dompetku_semua_20261220.csv',
      );
    });
  });
}
