import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../logic/budget_calculator.dart';
import '../logic/csv_exporter.dart';
import '../models/budget_model.dart';
import '../models/category_model.dart';
import '../models/detected_notification_model.dart';
import '../models/transaction_model.dart';
import '../services/database_service.dart';
import '../services/notification_service.dart';

class CategoryBudgetSummary {
  final CategoryModel category;
  final double spent;
  final double? budgetLimit;
  final double usageRatio;
  final BudgetStatus? status;

  const CategoryBudgetSummary({
    required this.category,
    required this.spent,
    required this.budgetLimit,
    required this.usageRatio,
    required this.status,
  });

  int get usagePercent => (usageRatio * 100).round();
}

class CategoryAnalyticsItem {
  final CategoryModel category;
  final double amount;
  final double previousMonthAmount;
  final double sharePercent;
  final double? deltaPercent;

  const CategoryAnalyticsItem({
    required this.category,
    required this.amount,
    required this.previousMonthAmount,
    required this.sharePercent,
    required this.deltaPercent,
  });
}

class CsvExportResult {
  final String fileName;
  final String displayLocation;
  final bool savedToPublicDownloads;
  final int transactionCount;

  const CsvExportResult({
    required this.fileName,
    required this.displayLocation,
    required this.savedToPublicDownloads,
    required this.transactionCount,
  });
}

class WalletProvider extends ChangeNotifier {
  WalletProvider({
    DatabaseService? databaseService,
    NotificationService? notificationService,
  })  : _db = databaseService ?? DatabaseService.instance,
        _notificationService = notificationService ?? NotificationService();

  static const String _prefHasSeenOnboarding = 'hasSeenOnboarding';
  static const String _prefUserDisplayName = 'userDisplayName';
  static const String defaultDisplayName = 'Sutha';
  static const MethodChannel _fileExportChannel =
      MethodChannel('com.sutha.dompetku/file_export');

  final DatabaseService _db;
  final NotificationService _notificationService;

  List<CategoryModel> _categories = [];
  List<TransactionModel> _transactions = [];
  List<BudgetModel> _budgets = [];
  List<DetectedNotificationModel> _pendingNotifications = [];

  int _selectedYear = DateTime.now().year;
  int _selectedMonth = DateTime.now().month;

  bool _isLoading = false;
  String? _errorMessage;
  bool _notificationListenerEnabled = false;
  bool _hasSeenOnboarding = false;
  String _userDisplayName = defaultDisplayName;
  bool _initialized = false;

  List<CategoryModel> get categories => List.unmodifiable(_categories);
  List<TransactionModel> get transactions => List.unmodifiable(_transactions);
  List<BudgetModel> get budgets => List.unmodifiable(_budgets);
  List<DetectedNotificationModel> get pendingNotifications =>
      List.unmodifiable(_pendingNotifications);

  int get selectedYear => _selectedYear;
  int get selectedMonth => _selectedMonth;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  bool get notificationListenerEnabled => _notificationListenerEnabled;
  bool get hasSeenOnboarding => _hasSeenOnboarding;
  String get userDisplayName => _userDisplayName;
  bool get isInitialized => _initialized;
  bool get isNotificationListenerSupported =>
      _notificationService.isSupportedPlatform;

  Map<int, CategoryModel> get categoriesById {
    return {
      for (final category in _categories)
        if (category.id != null) category.id!: category,
    };
  }

  List<CategoryModel> categoriesForType(TransactionType type) {
    return _categories.where((c) => c.type == type).toList();
  }

  CategoryModel? findCategoryById(int id) => categoriesById[id];

  Future<void> initialize() async {
    if (_initialized) return;
    _initialized = true;

    final prefs = await SharedPreferences.getInstance();
    _hasSeenOnboarding = prefs.getBool(_prefHasSeenOnboarding) ?? false;
    final savedName = prefs.getString(_prefUserDisplayName)?.trim();
    _userDisplayName =
        (savedName != null && savedName.isNotEmpty) ? savedName : defaultDisplayName;

    await loadAllData();
    _notificationListenerEnabled =
        await _notificationService.getSavedEnabledState();
    if (_notificationListenerEnabled) {
      await _notificationService.startListening(
        onDetected: _handleDetectedNotification,
      );
    }
    notifyListeners();
  }

  Future<void> completeOnboarding({String? displayName}) async {
    final trimmed = displayName?.trim();
    final resolvedName = (trimmed != null && trimmed.isNotEmpty)
        ? trimmed
        : (_userDisplayName.isNotEmpty ? _userDisplayName : defaultDisplayName);

    _hasSeenOnboarding = true;
    _userDisplayName = resolvedName;

    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_prefHasSeenOnboarding, true);
    await prefs.setString(_prefUserDisplayName, resolvedName);
    notifyListeners();
  }

  Future<void> updateUserDisplayName(String displayName) async {
    final trimmed = displayName.trim();
    _userDisplayName = trimmed.isNotEmpty ? trimmed : defaultDisplayName;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefUserDisplayName, _userDisplayName);
    notifyListeners();
  }

  Future<void> loadAllData() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final results = await Future.wait([
        _db.getCategories(),
        _db.getTransactions(),
        _db.getBudgets(),
        _db.getPendingNotifications(),
      ]);

      _categories = results[0] as List<CategoryModel>;
      _transactions = results[1] as List<TransactionModel>;
      _budgets = results[2] as List<BudgetModel>;
      _pendingNotifications = results[3] as List<DetectedNotificationModel>;
    } catch (e) {
      _errorMessage = 'Gagal memuat data dompet dari database lokal: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void setSelectedMonth(int year, int month) {
    _selectedYear = year;
    _selectedMonth = month;
    notifyListeners();
  }

  void goToPreviousMonth() {
    final prev = DateTime(_selectedYear, _selectedMonth - 1, 1);
    setSelectedMonth(prev.year, prev.month);
  }

  void goToNextMonth() {
    final next = DateTime(_selectedYear, _selectedMonth + 1, 1);
    setSelectedMonth(next.year, next.month);
  }

  List<TransactionModel> transactionsForMonth(int year, int month) {
    return _transactions
        .where((tx) => tx.date.year == year && tx.date.month == month)
        .toList();
  }

  double totalIncomeForMonth(int year, int month) {
    return transactionsForMonth(year, month)
        .where((tx) => tx.type == TransactionType.income)
        .fold(0.0, (sum, tx) => sum + tx.amountInIdr);
  }

  double totalExpenseForMonth(int year, int month) {
    return transactionsForMonth(year, month)
        .where((tx) => tx.type == TransactionType.expense)
        .fold(0.0, (sum, tx) => sum + tx.amountInIdr);
  }

  double get currentMonthIncome {
    final now = DateTime.now();
    return totalIncomeForMonth(now.year, now.month);
  }

  double get currentMonthExpense {
    final now = DateTime.now();
    return totalExpenseForMonth(now.year, now.month);
  }

  double get currentMonthNetBalance => currentMonthIncome - currentMonthExpense;

  int get remainingDaysCurrentMonth =>
      BudgetCalculator.remainingDaysInMonth(DateTime.now());

  double get currentMonthTotalBudget {
    final now = DateTime.now();
    return totalBudgetLimitForMonth(now.year, now.month);
  }

  double get currentMonthSafeToSpendDaily {
    final now = DateTime.now();
    return BudgetCalculator.calculateSafeToSpendDaily(
      totalBudget: currentMonthTotalBudget,
      totalSpent: currentMonthExpense,
      remainingDaysInMonth: BudgetCalculator.remainingDaysInMonth(now),
    );
  }

  List<TransactionModel> get recentTransactions =>
      _transactions.take(5).toList();

  double? budgetLimitForCategory(int categoryId, int year, int month) {
    for (final budget in _budgets) {
      if (budget.categoryId == categoryId &&
          budget.year == year &&
          budget.month == month) {
        return budget.limitAmount > 0 ? budget.limitAmount : null;
      }
    }
    return null;
  }

  double spentForCategoryInMonth(
    int categoryId,
    int year,
    int month, {
    int? excludeTransactionId,
  }) {
    return _transactions
        .where(
          (tx) =>
              tx.type == TransactionType.expense &&
              tx.categoryId == categoryId &&
              tx.date.year == year &&
              tx.date.month == month &&
              tx.id != excludeTransactionId,
        )
        .fold(0.0, (sum, tx) => sum + tx.amountInIdr);
  }

  double totalBudgetLimitForMonth(int year, int month) {
    return _budgets
        .where((b) => b.year == year && b.month == month && b.limitAmount > 0)
        .fold(0.0, (sum, b) => sum + b.limitAmount);
  }

  List<CategoryBudgetSummary> budgetSummariesForMonth(int year, int month) {
    final expenseCategories = categoriesForType(TransactionType.expense);
    final summaries = <CategoryBudgetSummary>[];

    for (final category in expenseCategories) {
      if (category.id == null) continue;
      final spent = spentForCategoryInMonth(category.id!, year, month);
      final limit = budgetLimitForCategory(category.id!, year, month);
      final ratio = BudgetCalculator.calculateUsageRatio(
        spent: spent,
        budgetLimit: limit,
      );
      final status = BudgetCalculator.calculateBudgetStatus(
        spent: spent,
        budgetLimit: limit,
      );

      summaries.add(
        CategoryBudgetSummary(
          category: category,
          spent: spent,
          budgetLimit: limit,
          usageRatio: ratio,
          status: status,
        ),
      );
    }

    // Surface exceeded and warning categories first, unbudgeted categories last.
    summaries.sort((a, b) {
      int rank(CategoryBudgetSummary s) {
        if (s.status == BudgetStatus.melebihi) return 0;
        if (s.status == BudgetStatus.hampirHabis) return 1;
        if (s.status == BudgetStatus.aman) return 2;
        return 3;
      }

      final rankCompare = rank(a).compareTo(rank(b));
      if (rankCompare != 0) return rankCompare;
      return b.usageRatio.compareTo(a.usageRatio);
    });

    return summaries;
  }

  List<CategoryBudgetSummary> get currentMonthAttentionCategories {
    final now = DateTime.now();
    return budgetSummariesForMonth(now.year, now.month)
        .where(
          (s) =>
              s.status == BudgetStatus.hampirHabis ||
              s.status == BudgetStatus.melebihi,
        )
        .toList();
  }

  List<CategoryAnalyticsItem> analyticsForMonth(int year, int month) {
    final prevDate = DateTime(year, month - 1, 1);
    final currentTotal = totalExpenseForMonth(year, month);
    final expenseCategories = categoriesForType(TransactionType.expense);
    final items = <CategoryAnalyticsItem>[];

    for (final category in expenseCategories) {
      if (category.id == null) continue;
      final currentSpent = spentForCategoryInMonth(category.id!, year, month);
      if (currentSpent <= 0) continue;

      final prevSpent = spentForCategoryInMonth(
        category.id!,
        prevDate.year,
        prevDate.month,
      );
      final share = currentTotal > 0 ? (currentSpent / currentTotal) * 100.0 : 0.0;
      final delta = BudgetCalculator.calculateMonthOverMonthDelta(
        currentAmount: currentSpent,
        previousAmount: prevSpent,
      );

      items.add(
        CategoryAnalyticsItem(
          category: category,
          amount: currentSpent,
          previousMonthAmount: prevSpent,
          sharePercent: share,
          deltaPercent: delta,
        ),
      );
    }

    items.sort((a, b) => b.amount.compareTo(a.amount));
    return items;
  }

  double? expenseDeltaVsPreviousMonth(int year, int month) {
    final prevDate = DateTime(year, month - 1, 1);
    return BudgetCalculator.calculateMonthOverMonthDelta(
      currentAmount: totalExpenseForMonth(year, month),
      previousAmount: totalExpenseForMonth(prevDate.year, prevDate.month),
    );
  }

  Future<void> addTransaction(
    TransactionModel transaction, {
    int? reviewedNotificationId,
  }) async {
    await _db.insertTransaction(transaction);
    if (reviewedNotificationId != null) {
      await _db.markNotificationReviewed(reviewedNotificationId);
    }
    await loadAllData();
  }

  Future<void> updateTransaction(TransactionModel transaction) async {
    await _db.updateTransaction(transaction);
    await loadAllData();
  }

  Future<void> deleteTransaction(int id) async {
    await _db.deleteTransaction(id);
    await loadAllData();
  }

  Future<void> addCategoryWithBudget({
    required CategoryModel category,
    required int year,
    required int month,
    double? budgetLimit,
  }) async {
    final newId = await _db.insertCategory(
      category.copyWith(defaultMonthlyBudget: budgetLimit),
    );
    if (budgetLimit != null && budgetLimit > 0) {
      await _db.upsertBudget(
        BudgetModel(
          categoryId: newId,
          year: year,
          month: month,
          limitAmount: budgetLimit,
        ),
      );
    }
    await loadAllData();
  }

  Future<void> updateCategoryWithBudget({
    required CategoryModel category,
    required int year,
    required int month,
    double? budgetLimit,
  }) async {
    await _db.updateCategory(
      category.copyWith(
        defaultMonthlyBudget: budgetLimit,
        clearDefaultBudget: budgetLimit == null || budgetLimit <= 0,
      ),
    );

    if (category.id != null) {
      if (budgetLimit != null && budgetLimit > 0) {
        await _db.upsertBudget(
          BudgetModel(
            categoryId: category.id!,
            year: year,
            month: month,
            limitAmount: budgetLimit,
          ),
        );
      } else {
        await _db.deleteBudget(
          categoryId: category.id!,
          year: year,
          month: month,
        );
      }
    }
    await loadAllData();
  }

  Future<void> deleteCategory(int categoryId) async {
    await _db.deleteCategory(categoryId);
    await loadAllData();
  }

  Future<void> _handleDetectedNotification(
    DetectedNotificationModel detected,
  ) async {
    await _db.insertDetectedNotification(detected);
    _pendingNotifications = await _db.getPendingNotifications();
    notifyListeners();
  }

  Future<DetectedNotificationModel> simulateIncomingNotification() async {
    final simulated = _notificationService.createSimulatedNotification();
    await _db.insertDetectedNotification(simulated);
    _pendingNotifications = await _db.getPendingNotifications();
    notifyListeners();
    return simulated;
  }

  Future<void> dismissNotification(int notificationId) async {
    await _db.deleteDetectedNotification(notificationId);
    _pendingNotifications = await _db.getPendingNotifications();
    notifyListeners();
  }

  Future<String?> toggleNotificationListener(bool enable) async {
    if (!enable) {
      _notificationListenerEnabled = false;
      await _notificationService.saveEnabledState(false);
      await _notificationService.stopListening();
      notifyListeners();
      return null;
    }

    if (!_notificationService.isSupportedPlatform) {
      _notificationListenerEnabled = true;
      await _notificationService.saveEnabledState(true);
      notifyListeners();
      return 'Listener sistem hanya aktif di Android. Gunakan tombol Simulasi Notifikasi Masuk untuk pengujian.';
    }

    var granted = await _notificationService.isPermissionGranted();
    if (!granted) {
      granted = await _notificationService.requestPermission();
    }

    _notificationListenerEnabled = granted;
    await _notificationService.saveEnabledState(granted);
    if (granted) {
      await _notificationService.startListening(
        onDetected: _handleDetectedNotification,
      );
      notifyListeners();
      return null;
    }

    notifyListeners();
    return 'Izin akses notifikasi belum diberikan. Aktifkan di pengaturan Android atau gunakan simulasi.';
  }

  Future<CsvExportResult> saveTransactionsCsvToDevice({
    List<TransactionModel>? transactions,
    String? fileName,
  }) async {
    final targetTransactions = transactions ?? _transactions;
    final resolvedName =
        fileName ?? CsvExporter.buildFileName(labelSlug: 'semua');
    final csvContent = CsvExporter.withUtf8Bom(
      CsvExporter.generateCsv(
        transactions: targetTransactions,
        categoriesById: categoriesById,
      ),
    );

    if (kIsWeb) {
      final bytes = Uint8List.fromList(utf8.encode(csvContent));
      await Share.shareXFiles(
        [XFile.fromData(bytes, name: resolvedName, mimeType: 'text/csv')],
        subject: 'Ekspor Transaksi Dompetku',
        text:
            'Laporan transaksi Dompetku (${targetTransactions.length} transaksi).',
      );
      return CsvExportResult(
        fileName: resolvedName,
        displayLocation: resolvedName,
        savedToPublicDownloads: false,
        transactionCount: targetTransactions.length,
      );
    }

    if (Platform.isAndroid) {
      try {
        final response = await _fileExportChannel
            .invokeMapMethod<String, String>('saveToDownloads', {
          'fileName': resolvedName,
          'content': csvContent,
          'mimeType': 'text/csv',
        });
        if (response != null) {
          final actualName = response['fileName'] ?? resolvedName;
          final displayPath = response['displayPath'] ?? 'Download/$actualName';
          return CsvExportResult(
            fileName: actualName,
            displayLocation: displayPath,
            savedToPublicDownloads: true,
            transactionCount: targetTransactions.length,
          );
        }
      } on MissingPluginException {
        // Fall through to app documents directory when running outside Android shell.
      }
    }

    final directory = await getApplicationDocumentsDirectory();
    final filePath = p.join(directory.path, resolvedName);
    final file = File(filePath);
    await file.writeAsString(csvContent, encoding: utf8);

    return CsvExportResult(
      fileName: resolvedName,
      displayLocation: filePath,
      savedToPublicDownloads: false,
      transactionCount: targetTransactions.length,
    );
  }

  Future<CsvExportResult> shareTransactionsCsv({
    List<TransactionModel>? transactions,
    String? fileName,
  }) async {
    final targetTransactions = transactions ?? _transactions;
    final resolvedName =
        fileName ?? CsvExporter.buildFileName(labelSlug: 'semua');
    final csvContent = CsvExporter.withUtf8Bom(
      CsvExporter.generateCsv(
        transactions: targetTransactions,
        categoriesById: categoriesById,
      ),
    );

    if (kIsWeb) {
      final bytes = Uint8List.fromList(utf8.encode(csvContent));
      await Share.shareXFiles(
        [XFile.fromData(bytes, name: resolvedName, mimeType: 'text/csv')],
        subject: 'Ekspor Transaksi Dompetku',
        text:
            'Laporan transaksi Dompetku (${targetTransactions.length} transaksi).',
      );
      return CsvExportResult(
        fileName: resolvedName,
        displayLocation: resolvedName,
        savedToPublicDownloads: false,
        transactionCount: targetTransactions.length,
      );
    }

    final directory = await getTemporaryDirectory();
    final filePath = p.join(directory.path, resolvedName);
    final file = File(filePath);
    await file.writeAsString(csvContent, encoding: utf8);

    await Share.shareXFiles(
      [XFile(filePath, mimeType: 'text/csv')],
      subject: 'Ekspor Transaksi Dompetku',
      text:
          'Laporan transaksi Dompetku (${targetTransactions.length} transaksi).',
    );

    return CsvExportResult(
      fileName: resolvedName,
      displayLocation: filePath,
      savedToPublicDownloads: false,
      transactionCount: targetTransactions.length,
    );
  }

  Future<String> exportTransactionsToCsv() async {
    final result = await shareTransactionsCsv();
    return result.displayLocation;
  }

  Future<void> clearAllTransactionsAndBudgets() async {
    await _db.clearTransactionalData();
    await loadAllData();
  }

  Future<void> resetDemoData() async {
    await _db.resetToDemoData();
    await loadAllData();
  }

  @override
  void dispose() {
    _notificationService.stopListening();
    super.dispose();
  }
}
