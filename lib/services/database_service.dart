import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../logic/currency_converter.dart';
import '../models/budget_model.dart';
import '../models/category_model.dart';
import '../models/detected_notification_model.dart';
import '../models/exchange_rate_model.dart';
import '../models/transaction_model.dart';

class DatabaseService {
  DatabaseService._({bool forceInMemory = false})
      : _useInMemory = forceInMemory || kIsWeb;

  /// Creates an isolated in-memory database for widget tests or web preview.
  factory DatabaseService.inMemory() {
    final service = DatabaseService._(forceInMemory: true);
    service._seedInMemory();
    return service;
  }

  static final DatabaseService instance = DatabaseService._();
  static const String _dbName = 'dompetku.db';
  static const int _dbVersion = 1;

  final bool _useInMemory;
  Database? _database;

  bool _inMemoryInitialized = false;
  int _nextCategoryId = 1;
  int _nextBudgetId = 1;
  int _nextTransactionId = 1;
  int _nextNotificationId = 1;
  final List<CategoryModel> _memCategories = [];
  final List<BudgetModel> _memBudgets = [];
  final List<TransactionModel> _memTransactions = [];
  final Map<String, ExchangeRateModel> _memRates = {};
  final List<DetectedNotificationModel> _memNotifications = [];

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final fullPath = p.join(dbPath, _dbName);

    return openDatabase(
      fullPath,
      version: _dbVersion,
      onCreate: (db, version) async {
        await _createTables(db);
        await _seedInitialData(db);
      },
    );
  }

  Future<void> _createTables(Database db) async {
    await db.execute('''
      CREATE TABLE categories (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        type TEXT NOT NULL,
        icon_name TEXT NOT NULL,
        color_value INTEGER NOT NULL,
        default_monthly_budget REAL
      )
    ''');

    await db.execute('''
      CREATE TABLE budgets (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        category_id INTEGER NOT NULL,
        year INTEGER NOT NULL,
        month INTEGER NOT NULL,
        limit_amount REAL NOT NULL,
        UNIQUE(category_id, year, month)
      )
    ''');

    await db.execute('''
      CREATE TABLE transactions (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        type TEXT NOT NULL,
        category_id INTEGER NOT NULL,
        original_amount REAL NOT NULL,
        currency_code TEXT NOT NULL,
        exchange_rate_used REAL NOT NULL,
        amount_in_idr REAL NOT NULL,
        date TEXT NOT NULL,
        note TEXT NOT NULL,
        source TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE exchange_rates (
        currency_code TEXT PRIMARY KEY,
        rate_to_idr REAL NOT NULL,
        last_updated TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE detected_notifications (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        app_name TEXT NOT NULL,
        title TEXT NOT NULL,
        raw_message TEXT NOT NULL,
        detected_amount REAL NOT NULL,
        currency_code TEXT NOT NULL,
        detected_type TEXT NOT NULL,
        suggested_merchant TEXT NOT NULL,
        received_at TEXT NOT NULL,
        is_reviewed INTEGER NOT NULL DEFAULT 0
      )
    ''');
  }

  void _ensureInMemorySeeded() {
    if (_inMemoryInitialized) return;
    _seedInMemory();
  }

  void _seedInMemory() {
    _inMemoryInitialized = true;
    _memCategories.clear();
    _memBudgets.clear();
    _memTransactions.clear();
    _memRates.clear();
    _memNotifications.clear();
    _nextCategoryId = 1;
    _nextBudgetId = 1;
    _nextTransactionId = 1;
    _nextNotificationId = 1;

    final seed = _buildSeedBundle();
    for (final category in seed.categories) {
      _memCategories.add(category);
    }
    _nextCategoryId = seed.categories.length + 1;

    for (final budget in seed.budgets) {
      _memBudgets.add(budget.copyWith(id: _nextBudgetId++));
    }

    for (final tx in seed.transactions) {
      _memTransactions.add(tx.copyWith(id: _nextTransactionId++));
    }

    _memRates.addAll(seed.rates);

    for (final notif in seed.notifications) {
      _memNotifications.add(notif.copyWith(id: _nextNotificationId++));
    }
  }

  _SeedBundle _buildSeedBundle() {
    final now = DateTime.now();
    final prevMonthDate = DateTime(now.year, now.month - 1, 15);
    final today = DateTime(now.year, now.month, now.day, 12, 30);
    final yesterday = today.subtract(const Duration(days: 1));
    final earlierThisMonth = DateTime(
      now.year,
      now.month,
      now.day > 4 ? now.day - 4 : 1,
      10,
      0,
    );
    final earlyMonth = DateTime(now.year, now.month, 2, 9, 0);

    const makanId = 1;
    const hiburanId = 2;
    const transportId = 3;
    const belanjaId = 4;
    const tagihanId = 5;
    const lainnyaId = 6;
    const gajiId = 7;
    const bonusId = 8;

    final categories = const [
      CategoryModel(
        id: makanId,
        name: 'Makan & Minum',
        type: TransactionType.expense,
        iconName: 'restaurant',
        colorValue: 0xFFFFC599,
        defaultMonthlyBudget: 1000000,
      ),
      CategoryModel(
        id: hiburanId,
        name: 'Hiburan',
        type: TransactionType.expense,
        iconName: 'sports_esports',
        colorValue: 0xFFFF9EE8,
        defaultMonthlyBudget: 500000,
      ),
      CategoryModel(
        id: transportId,
        name: 'Transportasi',
        type: TransactionType.expense,
        iconName: 'directions_bike',
        colorValue: 0xFF5EC8FF,
        defaultMonthlyBudget: 600000,
      ),
      CategoryModel(
        id: belanjaId,
        name: 'Belanja',
        type: TransactionType.expense,
        iconName: 'shopping_bag',
        colorValue: 0xFFB6F03C,
        defaultMonthlyBudget: 900000,
      ),
      CategoryModel(
        id: tagihanId,
        name: 'Tagihan',
        type: TransactionType.expense,
        iconName: 'receipt_long',
        colorValue: 0xFF5EC8FF,
        defaultMonthlyBudget: 500000,
      ),
      CategoryModel(
        id: lainnyaId,
        name: 'Lainnya',
        type: TransactionType.expense,
        iconName: 'more_horiz',
        colorValue: 0xFFD9DCE2,
      ),
      CategoryModel(
        id: gajiId,
        name: 'Gaji & Freelance',
        type: TransactionType.income,
        iconName: 'payments',
        colorValue: 0xFFB6F03C,
      ),
      CategoryModel(
        id: bonusId,
        name: 'Bonus & Lainnya',
        type: TransactionType.income,
        iconName: 'savings',
        colorValue: 0xFF5EC8FF,
      ),
    ];

    final budgets = [
      BudgetModel(categoryId: hiburanId, year: now.year, month: now.month, limitAmount: 500000),
      BudgetModel(categoryId: makanId, year: now.year, month: now.month, limitAmount: 1000000),
      BudgetModel(categoryId: transportId, year: now.year, month: now.month, limitAmount: 600000),
      BudgetModel(categoryId: belanjaId, year: now.year, month: now.month, limitAmount: 900000),
      BudgetModel(categoryId: tagihanId, year: now.year, month: now.month, limitAmount: 500000),
    ];

    // Current month totals: Income Rp7.500.000, Expense Rp2.650.000, Net Rp4.850.000.
    final transactions = [
      TransactionModel(
        type: TransactionType.expense,
        categoryId: makanId,
        originalAmount: 25000,
        currencyCode: 'IDR',
        exchangeRateUsed: 1,
        amountInIdr: 25000,
        date: today,
        note: 'Warung Bu Ulan',
        source: TransactionSource.notification,
      ),
      TransactionModel(
        type: TransactionType.expense,
        categoryId: transportId,
        originalAmount: 18000,
        currencyCode: 'IDR',
        exchangeRateUsed: 1,
        amountInIdr: 18000,
        date: today.subtract(const Duration(hours: 2)),
        note: 'GoRide Kampus',
        source: TransactionSource.manual,
      ),
      TransactionModel(
        type: TransactionType.expense,
        categoryId: tagihanId,
        originalAmount: 20.0,
        currencyCode: 'USD',
        exchangeRateUsed: 16000,
        amountInIdr: 320000,
        date: yesterday,
        note: 'Langganan Cloud',
        source: TransactionSource.manual,
      ),
      TransactionModel(
        type: TransactionType.expense,
        categoryId: hiburanId,
        originalAmount: 10.0,
        currencyCode: 'USD',
        exchangeRateUsed: 16000,
        amountInIdr: 160000,
        date: yesterday.subtract(const Duration(hours: 3)),
        note: 'Steam Game',
        source: TransactionSource.receipt,
      ),
      TransactionModel(
        type: TransactionType.expense,
        categoryId: makanId,
        originalAmount: 52000,
        currencyCode: 'IDR',
        exchangeRateUsed: 1,
        amountInIdr: 52000,
        date: yesterday.subtract(const Duration(hours: 5)),
        note: 'Joffi Ramen',
        source: TransactionSource.manual,
      ),
      TransactionModel(
        type: TransactionType.income,
        categoryId: gajiId,
        originalAmount: 3500000,
        currencyCode: 'IDR',
        exchangeRateUsed: 1,
        amountInIdr: 3500000,
        date: earlierThisMonth,
        note: 'Gaji Freelance',
        source: TransactionSource.notification,
      ),
      TransactionModel(
        type: TransactionType.expense,
        categoryId: makanId,
        originalAmount: 843000,
        currencyCode: 'IDR',
        exchangeRateUsed: 1,
        amountInIdr: 843000,
        date: earlierThisMonth.subtract(const Duration(hours: 4)),
        note: 'Belanja Dapur & Kopi Mingguan',
        source: TransactionSource.receipt,
      ),
      TransactionModel(
        type: TransactionType.expense,
        categoryId: hiburanId,
        originalAmount: 365000,
        currencyCode: 'IDR',
        exchangeRateUsed: 1,
        amountInIdr: 365000,
        date: earlierThisMonth.subtract(const Duration(hours: 6)),
        note: 'Tiket Bioskop & Konser Mini',
        source: TransactionSource.manual,
      ),
      TransactionModel(
        type: TransactionType.expense,
        categoryId: transportId,
        originalAmount: 332000,
        currencyCode: 'IDR',
        exchangeRateUsed: 1,
        amountInIdr: 332000,
        date: earlyMonth.add(const Duration(days: 2)),
        note: 'BBM & Parkir Bulanan',
        source: TransactionSource.manual,
      ),
      TransactionModel(
        type: TransactionType.expense,
        categoryId: belanjaId,
        originalAmount: 450000,
        currencyCode: 'IDR',
        exchangeRateUsed: 1,
        amountInIdr: 450000,
        date: earlyMonth.add(const Duration(days: 1)),
        note: 'Perlengkapan Kuliah',
        source: TransactionSource.receipt,
      ),
      TransactionModel(
        type: TransactionType.expense,
        categoryId: lainnyaId,
        originalAmount: 85000,
        currencyCode: 'IDR',
        exchangeRateUsed: 1,
        amountInIdr: 85000,
        date: earlyMonth.add(const Duration(hours: 5)),
        note: 'Cetak Dokumen & Fotokopi',
        source: TransactionSource.manual,
      ),
      TransactionModel(
        type: TransactionType.income,
        categoryId: gajiId,
        originalAmount: 4000000,
        currencyCode: 'IDR',
        exchangeRateUsed: 1,
        amountInIdr: 4000000,
        date: earlyMonth,
        note: 'Uang Bulanan & Proyek Mobile',
        source: TransactionSource.manual,
      ),
      // Previous month data for Analitik month-over-month comparison.
      TransactionModel(
        type: TransactionType.expense,
        categoryId: makanId,
        originalAmount: 820000,
        currencyCode: 'IDR',
        exchangeRateUsed: 1,
        amountInIdr: 820000,
        date: prevMonthDate,
        note: 'Makan Bulanan Lalu',
        source: TransactionSource.manual,
      ),
      TransactionModel(
        type: TransactionType.expense,
        categoryId: hiburanId,
        originalAmount: 410000,
        currencyCode: 'IDR',
        exchangeRateUsed: 1,
        amountInIdr: 410000,
        date: prevMonthDate.subtract(const Duration(days: 2)),
        note: 'Langganan Streaming & Game',
        source: TransactionSource.manual,
      ),
      TransactionModel(
        type: TransactionType.expense,
        categoryId: transportId,
        originalAmount: 420000,
        currencyCode: 'IDR',
        exchangeRateUsed: 1,
        amountInIdr: 420000,
        date: prevMonthDate.subtract(const Duration(days: 4)),
        note: 'Transportasi Bulan Lalu',
        source: TransactionSource.manual,
      ),
      TransactionModel(
        type: TransactionType.expense,
        categoryId: belanjaId,
        originalAmount: 500000,
        currencyCode: 'IDR',
        exchangeRateUsed: 1,
        amountInIdr: 500000,
        date: prevMonthDate.subtract(const Duration(days: 5)),
        note: 'Belanja Harian Bulan Lalu',
        source: TransactionSource.manual,
      ),
      TransactionModel(
        type: TransactionType.expense,
        categoryId: tagihanId,
        originalAmount: 300000,
        currencyCode: 'IDR',
        exchangeRateUsed: 1,
        amountInIdr: 300000,
        date: prevMonthDate.subtract(const Duration(days: 6)),
        note: 'Internet & Cloud Bulan Lalu',
        source: TransactionSource.manual,
      ),
      TransactionModel(
        type: TransactionType.income,
        categoryId: gajiId,
        originalAmount: 6500000,
        currencyCode: 'IDR',
        exchangeRateUsed: 1,
        amountInIdr: 6500000,
        date: DateTime(prevMonthDate.year, prevMonthDate.month, 2),
        note: 'Pemasukan Bulan Lalu',
        source: TransactionSource.manual,
      ),
    ];

    final notifications = [
      DetectedNotificationModel(
        appName: 'GoPay',
        title: 'Pembayaran QRIS Berhasil',
        rawMessage:
            'Pembayaran Rp35.000 di Warung Makan berhasil menggunakan saldo GoPay.',
        detectedAmount: 35000,
        currencyCode: 'IDR',
        detectedType: TransactionType.expense,
        suggestedMerchant: 'Warung Makan',
        receivedAt: now.subtract(const Duration(minutes: 35)),
      ),
      DetectedNotificationModel(
        appName: 'BCA Mobile',
        title: 'Transfer Masuk',
        rawMessage:
            'Dana masuk sebesar Rp150.000 dari Patungan Proyek Kampus berhasil diterima.',
        detectedAmount: 150000,
        currencyCode: 'IDR',
        detectedType: TransactionType.income,
        suggestedMerchant: 'Patungan Proyek Kampus',
        receivedAt: now.subtract(const Duration(hours: 3)),
      ),
    ];

    return _SeedBundle(
      categories: categories,
      budgets: budgets,
      transactions: transactions,
      rates: CurrencyConverter.defaultRateModels(now),
      notifications: notifications,
    );
  }

  Future<void> _seedInitialData(Database db) async {
    final seed = _buildSeedBundle();
    for (final category in seed.categories) {
      await db.insert('categories', category.toMap());
    }
    for (final budget in seed.budgets) {
      await db.insert('budgets', budget.toMap());
    }
    for (final tx in seed.transactions) {
      await db.insert('transactions', tx.toMap());
    }
    for (final rate in seed.rates.values) {
      await db.insert(
        'exchange_rates',
        rate.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
    for (final item in seed.notifications) {
      await db.insert('detected_notifications', item.toMap());
    }
  }

  Future<List<CategoryModel>> getCategories() async {
    if (_useInMemory) {
      _ensureInMemorySeeded();
      return List<CategoryModel>.from(_memCategories);
    }
    final db = await database;
    final rows = await db.query('categories', orderBy: 'id ASC');
    return rows.map(CategoryModel.fromMap).toList();
  }

  Future<int> insertCategory(CategoryModel category) async {
    if (_useInMemory) {
      _ensureInMemorySeeded();
      final id = _nextCategoryId++;
      _memCategories.add(category.copyWith(id: id));
      return id;
    }
    final db = await database;
    return db.insert('categories', category.toMap());
  }

  Future<int> updateCategory(CategoryModel category) async {
    if (_useInMemory) {
      _ensureInMemorySeeded();
      final index = _memCategories.indexWhere((c) => c.id == category.id);
      if (index >= 0) {
        _memCategories[index] = category;
        return 1;
      }
      return 0;
    }
    final db = await database;
    return db.update(
      'categories',
      category.toMap(),
      where: 'id = ?',
      whereArgs: [category.id],
    );
  }

  Future<void> deleteCategory(int categoryId) async {
    if (_useInMemory) {
      _ensureInMemorySeeded();
      _memBudgets.removeWhere((b) => b.categoryId == categoryId);
      _memCategories.removeWhere((c) => c.id == categoryId);
      return;
    }
    final db = await database;
    await db.transaction((txn) async {
      await txn.delete('budgets', where: 'category_id = ?', whereArgs: [categoryId]);
      await txn.delete('categories', where: 'id = ?', whereArgs: [categoryId]);
    });
  }

  Future<List<BudgetModel>> getBudgets() async {
    if (_useInMemory) {
      _ensureInMemorySeeded();
      return List<BudgetModel>.from(_memBudgets);
    }
    final db = await database;
    final rows = await db.query('budgets', orderBy: 'year DESC, month DESC');
    return rows.map(BudgetModel.fromMap).toList();
  }

  Future<void> upsertBudget(BudgetModel budget) async {
    if (_useInMemory) {
      _ensureInMemorySeeded();
      final index = _memBudgets.indexWhere(
        (b) =>
            b.categoryId == budget.categoryId &&
            b.year == budget.year &&
            b.month == budget.month,
      );
      if (index >= 0) {
        _memBudgets[index] = budget.copyWith(id: _memBudgets[index].id);
      } else {
        _memBudgets.add(budget.copyWith(id: _nextBudgetId++));
      }
      return;
    }
    final db = await database;
    await db.insert(
      'budgets',
      budget.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> deleteBudget({
    required int categoryId,
    required int year,
    required int month,
  }) async {
    if (_useInMemory) {
      _ensureInMemorySeeded();
      _memBudgets.removeWhere(
        (b) => b.categoryId == categoryId && b.year == year && b.month == month,
      );
      return;
    }
    final db = await database;
    await db.delete(
      'budgets',
      where: 'category_id = ? AND year = ? AND month = ?',
      whereArgs: [categoryId, year, month],
    );
  }

  Future<List<TransactionModel>> getTransactions() async {
    if (_useInMemory) {
      _ensureInMemorySeeded();
      final copy = List<TransactionModel>.from(_memTransactions);
      copy.sort((a, b) {
        final dateCmp = b.date.compareTo(a.date);
        if (dateCmp != 0) return dateCmp;
        return (b.id ?? 0).compareTo(a.id ?? 0);
      });
      return copy;
    }
    final db = await database;
    final rows = await db.query('transactions', orderBy: 'date DESC, id DESC');
    return rows.map(TransactionModel.fromMap).toList();
  }

  Future<int> insertTransaction(TransactionModel transaction) async {
    if (_useInMemory) {
      _ensureInMemorySeeded();
      final id = _nextTransactionId++;
      _memTransactions.add(transaction.copyWith(id: id));
      return id;
    }
    final db = await database;
    return db.insert('transactions', transaction.toMap());
  }

  Future<int> updateTransaction(TransactionModel transaction) async {
    if (_useInMemory) {
      _ensureInMemorySeeded();
      final index = _memTransactions.indexWhere((t) => t.id == transaction.id);
      if (index >= 0) {
        _memTransactions[index] = transaction;
        return 1;
      }
      return 0;
    }
    final db = await database;
    return db.update(
      'transactions',
      transaction.toMap(),
      where: 'id = ?',
      whereArgs: [transaction.id],
    );
  }

  Future<int> deleteTransaction(int id) async {
    if (_useInMemory) {
      _ensureInMemorySeeded();
      final before = _memTransactions.length;
      _memTransactions.removeWhere((t) => t.id == id);
      return before - _memTransactions.length;
    }
    final db = await database;
    return db.delete('transactions', where: 'id = ?', whereArgs: [id]);
  }

  Future<Map<String, ExchangeRateModel>> getExchangeRates({
    bool markOffline = false,
  }) async {
    if (_useInMemory) {
      _ensureInMemorySeeded();
      return {
        for (final entry in _memRates.entries)
          entry.key: entry.value.copyWith(isOfflineFallback: markOffline),
      };
    }
    final db = await database;
    final rows = await db.query('exchange_rates');
    final map = <String, ExchangeRateModel>{};
    for (final row in rows) {
      final model = ExchangeRateModel.fromMap(row, isOfflineFallback: markOffline);
      map[model.currencyCode] = model;
    }
    return map;
  }

  Future<void> saveExchangeRates(Map<String, ExchangeRateModel> rates) async {
    if (_useInMemory) {
      _ensureInMemorySeeded();
      _memRates.addAll(rates);
      return;
    }
    final db = await database;
    await db.transaction((txn) async {
      for (final rate in rates.values) {
        await txn.insert(
          'exchange_rates',
          rate.toMap(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
    });
  }

  Future<List<DetectedNotificationModel>> getPendingNotifications() async {
    if (_useInMemory) {
      _ensureInMemorySeeded();
      final pending = _memNotifications.where((n) => !n.isReviewed).toList();
      pending.sort((a, b) => b.receivedAt.compareTo(a.receivedAt));
      return pending;
    }
    final db = await database;
    final rows = await db.query(
      'detected_notifications',
      where: 'is_reviewed = 0',
      orderBy: 'received_at DESC, id DESC',
    );
    return rows.map(DetectedNotificationModel.fromMap).toList();
  }

  Future<int> insertDetectedNotification(
    DetectedNotificationModel notification,
  ) async {
    if (_useInMemory) {
      _ensureInMemorySeeded();
      final id = _nextNotificationId++;
      _memNotifications.add(notification.copyWith(id: id));
      return id;
    }
    final db = await database;
    return db.insert('detected_notifications', notification.toMap());
  }

  Future<void> markNotificationReviewed(int id) async {
    if (_useInMemory) {
      _ensureInMemorySeeded();
      final index = _memNotifications.indexWhere((n) => n.id == id);
      if (index >= 0) {
        _memNotifications[index] =
            _memNotifications[index].copyWith(isReviewed: true);
      }
      return;
    }
    final db = await database;
    await db.update(
      'detected_notifications',
      {'is_reviewed': 1},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> deleteDetectedNotification(int id) async {
    if (_useInMemory) {
      _ensureInMemorySeeded();
      _memNotifications.removeWhere((n) => n.id == id);
      return;
    }
    final db = await database;
    await db.delete(
      'detected_notifications',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> clearTransactionalData() async {
    if (_useInMemory) {
      _ensureInMemorySeeded();
      _memTransactions.clear();
      _memBudgets.clear();
      _memNotifications.clear();
      return;
    }
    final db = await database;
    await db.transaction((txn) async {
      await txn.delete('transactions');
      await txn.delete('budgets');
      await txn.delete('detected_notifications');
    });
  }

  Future<void> resetToDemoData() async {
    if (_useInMemory) {
      _seedInMemory();
      return;
    }
    final db = await database;
    await db.transaction((txn) async {
      await txn.delete('transactions');
      await txn.delete('budgets');
      await txn.delete('categories');
      await txn.delete('detected_notifications');
      await txn.delete('exchange_rates');
    });
    await _seedInitialData(db);
  }
}

class _SeedBundle {
  final List<CategoryModel> categories;
  final List<BudgetModel> budgets;
  final List<TransactionModel> transactions;
  final Map<String, ExchangeRateModel> rates;
  final List<DetectedNotificationModel> notifications;

  const _SeedBundle({
    required this.categories,
    required this.budgets,
    required this.transactions,
    required this.rates,
    required this.notifications,
  });
}
