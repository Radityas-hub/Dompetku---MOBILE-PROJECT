import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../logic/budget_calculator.dart';
import '../logic/currency_converter.dart';
import '../logic/formatters.dart';
import '../models/detected_notification_model.dart';
import '../models/transaction_model.dart';
import '../providers/exchange_rate_provider.dart';
import '../providers/wallet_provider.dart';
import '../services/ocr_service.dart';
import '../theme/app_theme.dart';
import '../widgets/status_pill.dart';

class AddTransactionScreen extends StatefulWidget {
  const AddTransactionScreen({
    super.key,
    this.existingTransaction,
    this.prefillNotification,
    this.triggerScanOnOpen = false,
  });

  final TransactionModel? existingTransaction;
  final DetectedNotificationModel? prefillNotification;
  final bool triggerScanOnOpen;

  @override
  State<AddTransactionScreen> createState() => _AddTransactionScreenState();
}

class _AddTransactionScreenState extends State<AddTransactionScreen> {
  final TextEditingController _amountController = TextEditingController();
  final TextEditingController _noteController = TextEditingController();
  final OcrService _ocrService = OcrService();

  late TransactionType _type;
  late String _currencyCode;
  late DateTime _selectedDate;
  late TransactionSource _source;
  int? _selectedCategoryId;

  String? _amountError;
  String? _categoryError;
  bool _isSaving = false;
  bool _isScanning = false;

  bool get _isEditing => widget.existingTransaction != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.existingTransaction;
    final notif = widget.prefillNotification;

    if (existing != null) {
      _type = existing.type;
      _currencyCode = existing.currencyCode;
      _selectedDate = existing.date;
      _source = existing.source;
      _selectedCategoryId = existing.categoryId;
      _amountController.text = _formatAmountForInput(
        existing.originalAmount,
        existing.currencyCode,
      );
      _noteController.text = existing.note;
    } else if (notif != null) {
      _type = notif.detectedType;
      _currencyCode = notif.currencyCode;
      _selectedDate = notif.receivedAt;
      _source = TransactionSource.notification;
      _amountController.text = _formatAmountForInput(
        notif.detectedAmount,
        notif.currencyCode,
      );
      _noteController.text = notif.suggestedMerchant;
    } else {
      _type = TransactionType.expense;
      _currencyCode = 'IDR';
      _selectedDate = DateTime.now();
      _source = TransactionSource.manual;
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _ensureDefaultCategory();
      if (widget.triggerScanOnOpen && !_isEditing) {
        _showScanReceiptOptions();
      }
    });
  }

  void _ensureDefaultCategory() {
    if (!mounted) return;
    final categories = context.read<WalletProvider>().categoriesForType(_type);
    if (categories.isEmpty) return;
    final exists = categories.any((c) => c.id == _selectedCategoryId);
    if (!exists) {
      setState(() => _selectedCategoryId = categories.first.id);
    }
  }

  @override
  void dispose() {
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  String _formatAmountForInput(double amount, String currencyCode) {
    if (currencyCode == 'IDR') {
      return _IdrThousandInputFormatter.formatDigits(amount.round().toString());
    }
    if (currencyCode == 'JPY') {
      return amount.round().toString();
    }
    return amount.toStringAsFixed(2);
  }

  String _currencyPrefixFor(String code) {
    switch (code) {
      case 'IDR':
        return 'Rp';
      case 'USD':
        return '\$';
      case 'SGD':
        return 'S\$';
      case 'EUR':
        return '€';
      case 'JPY':
        return '¥';
      default:
        return code;
    }
  }

  void _handleCurrencyChanged(String? nextCode) {
    if (nextCode == null || nextCode == _currencyCode) return;
    final currentAmount = _parseInputAmount();
    setState(() {
      _currencyCode = nextCode;
      if (currentAmount != null && currentAmount > 0) {
        final formatted = _formatAmountForInput(currentAmount, nextCode);
        _amountController.value = TextEditingValue(
          text: formatted,
          selection: TextSelection.collapsed(offset: formatted.length),
        );
      }
    });
  }

  double? _parseInputAmount() {
    final raw = _amountController.text.trim();
    if (raw.isEmpty) return null;

    if (_currencyCode == 'IDR') {
      final cleaned = raw.replaceAll(RegExp(r'[.,\s]'), '');
      return double.tryParse(cleaned);
    }

    final normalized = raw.replaceAll(',', '.').replaceAll(' ', '');
    return double.tryParse(normalized);
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020, 1, 1),
      lastDate: DateTime(2035, 12, 31),
      locale: const Locale('id', 'ID'),
    );
    if (picked != null) {
      setState(() {
        _selectedDate = DateTime(
          picked.year,
          picked.month,
          picked.day,
          _selectedDate.hour,
          _selectedDate.minute,
        );
      });
    }
  }

  Future<void> _showScanReceiptOptions() async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: const Color(0xFFD5D9E0),
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Scan Struk OCR',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Ekstrak nominal total, tanggal, dan nama merchant otomatis dari foto struk.',
                  style: TextStyle(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 16),
                ListTile(
                  leading: const Icon(Icons.camera_alt_outlined),
                  title: const Text(
                    'Ambil Foto Struk (Kamera)',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  onTap: () {
                    Navigator.of(sheetContext).pop();
                    _runOcrScan(ImageSource.camera);
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.photo_library_outlined),
                  title: const Text(
                    'Pilih Foto dari Galeri',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  onTap: () {
                    Navigator.of(sheetContext).pop();
                    _runOcrScan(ImageSource.gallery);
                  },
                ),
                const Divider(height: 16, color: AppColors.cardBorder),
                ListTile(
                  leading: const Icon(
                    Icons.receipt_long_outlined,
                    color: AppColors.amanText,
                  ),
                  title: const Text(
                    'Uji Contoh Teks Struk (Demo OCR)',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: AppColors.amanText,
                    ),
                  ),
                  subtitle: const Text(
                    'Cocok untuk demo cepat tanpa kamera fisik',
                    style: TextStyle(fontSize: 12),
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  onTap: () {
                    Navigator.of(sheetContext).pop();
                    _applyDemoReceiptSample();
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _runOcrScan(ImageSource source) async {
    setState(() => _isScanning = true);
    final result = await _ocrService.scanReceipt(source: source);
    if (!mounted) return;
    setState(() => _isScanning = false);

    if (result.cancelled) return;
    if (result.errorMessage != null || result.parsed == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            result.errorMessage ?? 'Gagal membaca struk. Silakan input manual.',
          ),
        ),
      );
      return;
    }

    _applyParsedReceipt(result);
  }

  void _applyDemoReceiptSample() {
    final now = DateTime.now();
    final dateStr =
        '${now.day.toString().padLeft(2, '0')}/${now.month.toString().padLeft(2, '0')}/${now.year}';
    final sampleText = '''
KOPI KENANGAN DENPASAR
Tanggal: $dateStr
Kopi Susu Mantan    Rp24.000
Roti Bakar Cokelat  Rp22.000
SUBTOTAL            Rp46.000
TOTAL BAYAR         Rp46.000
QRIS                Rp46.000
''';
    final result = _ocrService.parseSampleReceiptText(sampleText);
    _applyParsedReceipt(result);
  }

  void _applyParsedReceipt(OcrScanResult result) {
    final parsed = result.parsed;
    if (parsed == null) return;

    setState(() {
      _type = TransactionType.expense;
      _source = TransactionSource.receipt;
      _currencyCode = parsed.currencyCode;
      if (parsed.amount != null) {
        final formatted = _formatAmountForInput(
          parsed.amount!,
          parsed.currencyCode,
        );
        _amountController.value = TextEditingValue(
          text: formatted,
          selection: TextSelection.collapsed(offset: formatted.length),
        );
        _amountError = null;
      }
      if (parsed.date != null) {
        _selectedDate = parsed.date!;
      }
      if (parsed.merchantName != null && parsed.merchantName!.isNotEmpty) {
        _noteController.text = parsed.merchantName!;
      }
    });
    _ensureDefaultCategory();

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          parsed.amount != null
              ? 'Struk terbaca: ${AppFormatters.formatForeignAmount(parsed.amount!, parsed.currencyCode)}'
              : 'Struk dipindai. Periksa nominal sebelum menyimpan.',
        ),
      ),
    );
  }

  Future<void> _saveTransaction() async {
    final amount = _parseInputAmount();
    String? amountErr;
    String? categoryErr;

    if (amount == null || amount <= 0) {
      amountErr = 'Masukkan nominal yang valid lebih besar dari 0.';
    }
    if (_selectedCategoryId == null) {
      categoryErr = 'Pilih kategori transaksi terlebih dahulu.';
    }

    if (amountErr != null || categoryErr != null) {
      setState(() {
        _amountError = amountErr;
        _categoryError = categoryErr;
      });
      return;
    }

    setState(() {
      _isSaving = true;
      _amountError = null;
      _categoryError = null;
    });

    try {
      final wallet = context.read<WalletProvider>();
      final rates = context.read<ExchangeRateProvider>();

      // Preserve the historical rate when editing an unchanged foreign-currency record.
      final existing = widget.existingTransaction;
      late final double exchangeRateUsed;
      late final double amountInIdr;

      if (existing != null &&
          existing.currencyCode == _currencyCode &&
          existing.originalAmount == amount) {
        exchangeRateUsed = existing.exchangeRateUsed;
        amountInIdr = existing.amountInIdr;
      } else {
        final conversion = rates.convertToIdr(
          amount: amount!,
          currencyCode: _currencyCode,
        );
        exchangeRateUsed = conversion.exchangeRateUsed;
        amountInIdr = conversion.amountInIdr;
      }

      final categoryName =
          wallet.findCategoryById(_selectedCategoryId!)?.name ?? 'Transaksi';
      final noteText = _noteController.text.trim().isEmpty
          ? categoryName
          : _noteController.text.trim();

      final tx = TransactionModel(
        id: existing?.id,
        type: _type,
        categoryId: _selectedCategoryId!,
        originalAmount: amount!,
        currencyCode: _currencyCode,
        exchangeRateUsed: exchangeRateUsed,
        amountInIdr: amountInIdr,
        date: _selectedDate,
        note: noteText,
        source: _source,
      );

      if (_isEditing) {
        await wallet.updateTransaction(tx);
      } else {
        await wallet.addTransaction(
          tx,
          reviewedNotificationId: widget.prefillNotification?.id,
        );
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _isEditing
                ? 'Perubahan transaksi berhasil disimpan.'
                : 'Transaksi berhasil disimpan.',
          ),
        ),
      );
      Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal menyimpan transaksi: $e')),
      );
    }
  }

  Future<void> _confirmAndDelete() async {
    final existing = widget.existingTransaction;
    if (existing?.id == null) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Text(
          'Hapus Transaksi?',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        content: Text(
          'Transaksi "${existing!.note}" sebesar ${AppFormatters.formatRupiah(existing.amountInIdr)} akan dihapus permanen.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.melebihiText,
              foregroundColor: Colors.white,
              minimumSize: const Size(90, 44),
            ),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;
    await context.read<WalletProvider>().deleteTransaction(existing!.id!);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Transaksi dihapus.')),
    );
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final wallet = context.watch<WalletProvider>();
    final rates = context.watch<ExchangeRateProvider>();
    final categories = wallet.categoriesForType(_type);

    final parsedAmount = _parseInputAmount() ?? 0.0;
    final conversion = rates.convertToIdr(
      amount: parsedAmount,
      currencyCode: _currencyCode,
    );

    BudgetImpactPreview? budgetImpact;
    String? impactCategoryName;
    if (_type == TransactionType.expense &&
        _selectedCategoryId != null &&
        conversion.amountInIdr > 0) {
      final limit = wallet.budgetLimitForCategory(
        _selectedCategoryId!,
        _selectedDate.year,
        _selectedDate.month,
      );
      final currentSpent = wallet.spentForCategoryInMonth(
        _selectedCategoryId!,
        _selectedDate.year,
        _selectedDate.month,
        excludeTransactionId: widget.existingTransaction?.id,
      );
      budgetImpact = BudgetCalculator.calculateBudgetImpact(
        currentSpent: currentSpent,
        additionalAmount: conversion.amountInIdr,
        budgetLimit: limit,
      );
      impactCategoryName =
          wallet.findCategoryById(_selectedCategoryId!)?.name;
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
              child: Row(
                children: [
                  Semantics(
                    button: true,
                    label: 'Kembali',
                    child: Material(
                      color: AppColors.surface,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                        side: const BorderSide(color: AppColors.cardBorder),
                      ),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(14),
                        onTap: () => Navigator.of(context).pop(),
                        child: const SizedBox(
                          width: 44,
                          height: 44,
                          child: Icon(Icons.chevron_left_rounded, size: 26),
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      _isEditing ? 'Edit Transaksi' : 'Catat Transaksi',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.3,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  if (_isEditing)
                    Semantics(
                      button: true,
                      label: 'Hapus transaksi',
                      child: Material(
                        color: AppColors.melebihiBg,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(14),
                          onTap: _confirmAndDelete,
                          child: const SizedBox(
                            width: 44,
                            height: 44,
                            child: Icon(
                              Icons.delete_outline_rounded,
                              color: AppColors.melebihiText,
                              size: 21,
                            ),
                          ),
                        ),
                      ),
                    )
                  else
                    const SizedBox(width: 44, height: 44),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _TypeSegmentedControl(
                      selected: _type,
                      onChanged: (nextType) {
                        setState(() {
                          _type = nextType;
                          _categoryError = null;
                        });
                        _ensureDefaultCategory();
                      },
                    ),
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.fromLTRB(20, 16, 16, 18),
                      decoration: AppTheme.bentoCard(),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              _CurrencyDropdownPill(
                                value: _currencyCode,
                                onChanged: _handleCurrencyChanged,
                              ),
                              const Spacer(),
                              if (!_isEditing)
                                Tooltip(
                                  message: 'Scan Struk OCR',
                                  child: Semantics(
                                    button: true,
                                    label: 'Scan Struk OCR',
                                    child: Material(
                                      color: AppColors.limeSoft,
                                      borderRadius: BorderRadius.circular(12),
                                      child: InkWell(
                                        borderRadius: BorderRadius.circular(12),
                                        onTap: _isScanning
                                            ? null
                                            : _showScanReceiptOptions,
                                        child: SizedBox(
                                          width: 44,
                                          height: 44,
                                          child: Center(
                                            child: _isScanning
                                                ? const SizedBox(
                                                    width: 18,
                                                    height: 18,
                                                    child:
                                                        CircularProgressIndicator(
                                                      strokeWidth: 2,
                                                      color: AppColors.amanText,
                                                    ),
                                                  )
                                                : const Icon(
                                                    Icons.camera_alt_outlined,
                                                    size: 20,
                                                    color: AppColors.amanText,
                                                  ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                )
                              else
                                const Text(
                                  'Nominal',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.baseline,
                            textBaseline: TextBaseline.alphabetic,
                            children: [
                              Text(
                                _currencyPrefixFor(_currencyCode),
                                style: const TextStyle(
                                  fontSize: 26,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: -0.4,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Semantics(
                                  textField: true,
                                  label:
                                      'Nominal transaksi dalam $_currencyCode',
                                  child: TextField(
                                    controller: _amountController,
                                    keyboardType: _currencyCode == 'IDR'
                                        ? TextInputType.number
                                        : const TextInputType.numberWithOptions(
                                            decimal: true,
                                          ),
                                    inputFormatters: _currencyCode == 'IDR'
                                        ? [_IdrThousandInputFormatter()]
                                        : [
                                            FilteringTextInputFormatter.allow(
                                              RegExp(r'[0-9.,]'),
                                            ),
                                          ],
                                    onChanged: (_) {
                                      setState(() {
                                        if (_amountError != null) {
                                          _amountError = null;
                                        }
                                      });
                                    },
                                    style: const TextStyle(
                                      fontSize: 38,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: -1.1,
                                      color: AppColors.textPrimary,
                                    ),
                                    decoration: InputDecoration(
                                      hintText:
                                          _currencyCode == 'IDR' ? '0' : '0.00',
                                      hintStyle: TextStyle(
                                        fontSize: 38,
                                        fontWeight: FontWeight.w800,
                                        color: AppColors.textSecondary
                                            .withValues(alpha: 0.35),
                                      ),
                                      filled: false,
                                      border: InputBorder.none,
                                      enabledBorder: InputBorder.none,
                                      focusedBorder: InputBorder.none,
                                      contentPadding: EdgeInsets.zero,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          if (_amountError != null) ...[
                            const SizedBox(height: 6),
                            Row(
                              children: [
                                const Icon(
                                  Icons.error_outline_rounded,
                                  size: 16,
                                  color: AppColors.melebihiText,
                                ),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    _amountError!,
                                    style: const TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.melebihiText,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                          if (_currencyCode != 'IDR') ...[
                            const SizedBox(height: 14),
                            Container(
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: AppColors.subtleSurface,
                                borderRadius: BorderRadius.circular(18),
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    width: 38,
                                    height: 38,
                                    decoration: BoxDecoration(
                                      color: AppColors.limeSoft,
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: const Icon(
                                      Icons.swap_horiz_rounded,
                                      color: AppColors.amanText,
                                      size: 20,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          '≈ ${AppFormatters.formatRupiah(conversion.amountInIdr)}',
                                          style: const TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.w800,
                                            color: AppColors.textPrimary,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          'Kurs: 1 $_currencyCode = ${AppFormatters.formatRupiah(conversion.exchangeRateUsed)} (${AppFormatters.formatShortDate(conversion.rateDate)}${conversion.isOfflineFallback ? ' · Offline' : ''})',
                                          style: const TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w500,
                                            color: AppColors.textSecondary,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    if (budgetImpact != null && impactCategoryName != null) ...[
                      const SizedBox(height: 14),
                      _BudgetImpactBanner(
                        categoryName: impactCategoryName,
                        impact: budgetImpact,
                      ),
                    ],
                    if (_source != TransactionSource.manual) ...[
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.infoBg,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: AppColors.infoBorder),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              _source == TransactionSource.receipt
                                  ? Icons.document_scanner_outlined
                                  : Icons.notifications_active_outlined,
                              size: 16,
                              color: AppColors.infoText,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              _source == TransactionSource.receipt
                                  ? 'Diisi dari Scan Struk OCR'
                                  : 'Diisi dari Notifikasi ${widget.prefillNotification?.appName ?? ''}',
                              style: const TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: AppColors.infoText,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 20),
                    const Text(
                      'Kategori',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: categories.map((category) {
                        final selected = category.id == _selectedCategoryId;
                        return Material(
                          color: selected ? AppColors.lime : AppColors.surface,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                            side: BorderSide(
                              color: selected
                                  ? AppColors.lime
                                  : AppColors.cardBorder,
                            ),
                          ),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(12),
                            onTap: () {
                              setState(() {
                                _selectedCategoryId = category.id;
                                _categoryError = null;
                              });
                            },
                            child: Container(
                              constraints: const BoxConstraints(minHeight: 44),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 10,
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    AppIcons.fromName(category.iconName),
                                    size: 18,
                                    color: AppColors.charcoal,
                                  ),
                                  const SizedBox(width: 7),
                                  Text(
                                    category.name,
                                    style: TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: selected
                                          ? FontWeight.w800
                                          : FontWeight.w600,
                                      color: AppColors.charcoal,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    if (_categoryError != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        _categoryError!,
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.melebihiText,
                        ),
                      ),
                    ],
                    const SizedBox(height: 18),
                    Container(
                      decoration: AppTheme.bentoCard(),
                      child: Column(
                        children: [
                          InkWell(
                            borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(24),
                            ),
                            onTap: _pickDate,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 14,
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    width: 40,
                                    height: 40,
                                    decoration: BoxDecoration(
                                      color: AppColors.subtleSurface,
                                      borderRadius: BorderRadius.circular(13),
                                    ),
                                    child: const Icon(
                                      Icons.calendar_today_outlined,
                                      size: 19,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        const Text(
                                          'Tanggal',
                                          style: TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w600,
                                            color: AppColors.textSecondary,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          AppFormatters.formatFullDate(
                                            _selectedDate,
                                          ),
                                          style: const TextStyle(
                                            fontSize: 15,
                                            fontWeight: FontWeight.w700,
                                            color: AppColors.textPrimary,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const Icon(
                                    Icons.chevron_right_rounded,
                                    color: AppColors.textSecondary,
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const Divider(
                            height: 1,
                            indent: 16,
                            endIndent: 16,
                            color: AppColors.cardBorder,
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 12,
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                Container(
                                  width: 40,
                                  height: 40,
                                  decoration: BoxDecoration(
                                    color: AppColors.subtleSurface,
                                    borderRadius: BorderRadius.circular(13),
                                  ),
                                  child: const Icon(
                                    Icons.edit_note_rounded,
                                    size: 21,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      const Text(
                                        'Catatan',
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                          color: AppColors.textSecondary,
                                        ),
                                      ),
                                      Semantics(
                                        textField: true,
                                        label: 'Catatan atau nama merchant',
                                        child: TextField(
                                          controller: _noteController,
                                          textInputAction: TextInputAction.done,
                                          style: const TextStyle(
                                            fontSize: 15,
                                            fontWeight: FontWeight.w700,
                                            color: AppColors.textPrimary,
                                          ),
                                          decoration: const InputDecoration(
                                            hintText:
                                                'Contoh: Beli kopi & snack',
                                            filled: false,
                                            isDense: true,
                                            border: InputBorder.none,
                                            enabledBorder: InputBorder.none,
                                            focusedBorder: InputBorder.none,
                                            contentPadding:
                                                EdgeInsets.only(top: 4),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 22),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: _isSaving ? null : _saveTransaction,
                        icon: _isSaving
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: AppColors.lime,
                                ),
                              )
                            : const Icon(
                                Icons.check_rounded,
                                color: AppColors.lime,
                                size: 22,
                              ),
                        label: Text(
                          _isEditing ? 'Simpan Perubahan' : 'Simpan Transaksi',
                        ),
                      ),
                    ),
                    if (_isEditing) ...[
                      const SizedBox(height: 10),
                      SizedBox(
                        width: double.infinity,
                        child: TextButton.icon(
                          onPressed: _confirmAndDelete,
                          style: TextButton.styleFrom(
                            foregroundColor: AppColors.melebihiText,
                            minimumSize: const Size(0, 46),
                          ),
                          icon: const Icon(Icons.delete_outline_rounded, size: 19),
                          label: const Text(
                            'Hapus Transaksi Ini',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TypeSegmentedControl extends StatelessWidget {
  const _TypeSegmentedControl({
    required this.selected,
    required this.onChanged,
  });

  final TransactionType selected;
  final ValueChanged<TransactionType> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: const Color(0xFFECEFF3),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Expanded(
            child: _SegmentItem(
              label: 'Pengeluaran',
              selected: selected == TransactionType.expense,
              onTap: () => onChanged(TransactionType.expense),
            ),
          ),
          Expanded(
            child: _SegmentItem(
              label: 'Pemasukan',
              selected: selected == TransactionType.income,
              onTap: () => onChanged(TransactionType.income),
            ),
          ),
        ],
      ),
    );
  }
}

class _SegmentItem extends StatelessWidget {
  const _SegmentItem({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.charcoal : Colors.transparent,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: Container(
          height: 44,
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: selected ? Colors.white : AppColors.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}

class _CurrencyDropdownPill extends StatelessWidget {
  const _CurrencyDropdownPill({
    required this.value,
    required this.onChanged,
  });

  final String value;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
      decoration: BoxDecoration(
        color: AppColors.subtleSurface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: value,
          isDense: true,
          borderRadius: BorderRadius.circular(18),
          icon: const Icon(
            Icons.keyboard_arrow_down_rounded,
            size: 18,
            color: AppColors.textPrimary,
          ),
          items: CurrencyConverter.supportedCurrencies.map((code) {
            return DropdownMenuItem<String>(
              value: code,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.language_rounded,
                    size: 16,
                    color: AppColors.textSecondary,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    code,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ],
              ),
            );
          }).toList(),
          onChanged: onChanged,
        ),
      ),
    );
  }
}

class _BudgetImpactBanner extends StatelessWidget {
  const _BudgetImpactBanner({
    required this.categoryName,
    required this.impact,
  });

  final String categoryName;
  final BudgetImpactPreview impact;

  @override
  Widget build(BuildContext context) {
    final bg = StatusPill.backgroundFor(impact.afterStatus);
    final fg = StatusPill.foregroundFor(impact.afterStatus);
    final bar = StatusPill.barColorFor(impact.afterStatus);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: bar.withValues(alpha: 0.22),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              impact.afterStatus == BudgetStatus.aman
                  ? Icons.check_rounded
                  : Icons.priority_high_rounded,
              size: 18,
              color: fg,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Dampak Anggaran $categoryName:',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: fg,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${impact.beforePercent}% → ${impact.afterPercent}%',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: fg,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
            decoration: BoxDecoration(
              color: AppColors.surface.withValues(alpha: 0.78),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: bar.withValues(alpha: 0.45)),
            ),
            child: Text(
              impact.afterStatus.label,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: fg,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _IdrThousandInputFormatter extends TextInputFormatter {
  static String formatDigits(String rawDigits) {
    final cleaned = rawDigits.replaceAll(RegExp(r'[^0-9]'), '');
    if (cleaned.isEmpty) return '';
    final trimmed = cleaned.replaceFirst(RegExp(r'^0+(?=\d)'), '');
    final capped = trimmed.length > 14 ? trimmed.substring(0, 14) : trimmed;

    final buffer = StringBuffer();
    for (var i = 0; i < capped.length; i++) {
      final remaining = capped.length - i;
      if (i > 0 && remaining % 3 == 0) {
        buffer.write('.');
      }
      buffer.write(capped[i]);
    }
    return buffer.toString();
  }

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final raw = newValue.text;
    final selectionEnd = newValue.selection.end.clamp(0, raw.length);
    final digitsBeforeCursor = raw
        .substring(0, selectionEnd)
        .replaceAll(RegExp(r'[^0-9]'), '')
        .length;

    final formatted = formatDigits(raw);
    if (formatted.isEmpty) {
      return const TextEditingValue(
        text: '',
        selection: TextSelection.collapsed(offset: 0),
      );
    }

    var seenDigits = 0;
    var cursorOffset = formatted.length;
    for (var i = 0; i < formatted.length; i++) {
      if (seenDigits == digitsBeforeCursor) {
        cursorOffset = i;
        break;
      }
      if (formatted.codeUnitAt(i) >= 48 && formatted.codeUnitAt(i) <= 57) {
        seenDigits++;
      }
    }

    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: cursorOffset),
    );
  }
}
