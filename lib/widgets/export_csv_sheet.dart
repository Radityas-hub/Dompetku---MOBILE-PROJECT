import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../logic/csv_exporter.dart';
import '../logic/formatters.dart';
import '../models/transaction_model.dart';
import '../providers/wallet_provider.dart';
import '../theme/app_theme.dart';

enum _CsvExportScope { filtered, currentMonth, all }

enum _ExportAction { save, share }

Future<void> showExportCsvSheet(
  BuildContext context, {
  List<TransactionModel>? filteredTransactions,
  String? activeFilterSummary,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => ExportCsvSheet(
      filteredTransactions: filteredTransactions,
      activeFilterSummary: activeFilterSummary,
    ),
  );
}

class ExportCsvSheet extends StatefulWidget {
  const ExportCsvSheet({
    super.key,
    this.filteredTransactions,
    this.activeFilterSummary,
  });

  final List<TransactionModel>? filteredTransactions;
  final String? activeFilterSummary;

  @override
  State<ExportCsvSheet> createState() => _ExportCsvSheetState();
}

class _ExportCsvSheetState extends State<ExportCsvSheet> {
  late _CsvExportScope _selectedScope;
  _ExportAction? _busyAction;

  bool get _hasFilteredScope =>
      widget.filteredTransactions != null &&
      widget.activeFilterSummary != null &&
      widget.activeFilterSummary!.isNotEmpty;

  @override
  void initState() {
    super.initState();
    if (_hasFilteredScope) {
      _selectedScope = _CsvExportScope.filtered;
    } else {
      final now = DateTime.now();
      final currentMonthTx = context
          .read<WalletProvider>()
          .transactionsForMonth(now.year, now.month);
      _selectedScope = currentMonthTx.isNotEmpty
          ? _CsvExportScope.currentMonth
          : _CsvExportScope.all;
    }
  }

  List<TransactionModel> _resolveTransactions(
    WalletProvider wallet,
    DateTime now,
  ) {
    switch (_selectedScope) {
      case _CsvExportScope.filtered:
        return widget.filteredTransactions ?? wallet.transactions;
      case _CsvExportScope.currentMonth:
        return wallet.transactionsForMonth(now.year, now.month);
      case _CsvExportScope.all:
        return wallet.transactions;
    }
  }

  String _resolveFileName(DateTime now) {
    switch (_selectedScope) {
      case _CsvExportScope.filtered:
        return CsvExporter.buildFileName(labelSlug: 'filter', now: now);
      case _CsvExportScope.currentMonth:
        return CsvExporter.buildFileName(
          labelSlug: AppFormatters.formatMonthYear(now.year, now.month),
          now: now,
          includeDateStamp: false,
        );
      case _CsvExportScope.all:
        return CsvExporter.buildFileName(labelSlug: 'semua', now: now);
    }
  }

  Future<void> _handleSaveToDevice(
    List<TransactionModel> transactions,
    String fileName,
  ) async {
    if (_busyAction != null || transactions.isEmpty) return;
    setState(() => _busyAction = _ExportAction.save);

    final messenger = ScaffoldMessenger.of(context);
    final wallet = context.read<WalletProvider>();

    try {
      final result = await wallet.saveTransactionsCsvToDevice(
        transactions: transactions,
        fileName: fileName,
      );
      HapticFeedback.lightImpact();
      if (!mounted) return;
      Navigator.of(context).pop();
      messenger
        ..clearSnackBars()
        ..showSnackBar(
          SnackBar(
            duration: const Duration(seconds: 5),
            content: Text(
              result.savedToPublicDownloads
                  ? 'Tersimpan di ${result.displayLocation} (${result.transactionCount} transaksi)'
                  : 'CSV siap disimpan: ${result.fileName} (${result.transactionCount} transaksi)',
            ),
            action: SnackBarAction(
              label: 'Bagikan',
              textColor: AppColors.lime,
              onPressed: () {
                wallet.shareTransactionsCsv(
                  transactions: transactions,
                  fileName: result.fileName,
                );
              },
            ),
          ),
        );
    } catch (e) {
      if (!mounted) return;
      setState(() => _busyAction = null);
      messenger
        ..clearSnackBars()
        ..showSnackBar(
          SnackBar(content: Text('Gagal menyimpan file CSV: $e')),
        );
    }
  }

  Future<void> _handleShareCsv(
    List<TransactionModel> transactions,
    String fileName,
  ) async {
    if (_busyAction != null || transactions.isEmpty) return;
    setState(() => _busyAction = _ExportAction.share);

    final messenger = ScaffoldMessenger.of(context);
    final wallet = context.read<WalletProvider>();

    try {
      await wallet.shareTransactionsCsv(
        transactions: transactions,
        fileName: fileName,
      );
      HapticFeedback.lightImpact();
      if (!mounted) return;
      Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      setState(() => _busyAction = null);
      messenger
        ..clearSnackBars()
        ..showSnackBar(
          SnackBar(content: Text('Gagal membagikan file CSV: $e')),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final wallet = context.watch<WalletProvider>();
    final now = DateTime.now();
    final currentMonthLabel = AppFormatters.formatMonthYear(now.year, now.month);
    final currentMonthTx = wallet.transactionsForMonth(now.year, now.month);
    final allTx = wallet.transactions;

    final selectedTx = _resolveTransactions(wallet, now);
    final fileName = _resolveFileName(now);

    final totalExpense = selectedTx
        .where((tx) => tx.type == TransactionType.expense)
        .fold(0.0, (sum, tx) => sum + tx.amountInIdr);
    final totalIncome = selectedTx
        .where((tx) => tx.type == TransactionType.income)
        .fold(0.0, (sum, tx) => sum + tx.amountInIdr);
    final isBusy = _busyAction != null;
    final canExport = selectedTx.isNotEmpty && !isBusy;

    return SafeArea(
      top: false,
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.86,
        ),
        decoration: const BoxDecoration(
          color: AppColors.background,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 42,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFFD1D5DB),
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Ekspor Transaksi ke CSV',
                          style: TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Pilih data lalu simpan ke perangkat atau bagikan',
                          style: TextStyle(
                            fontSize: 12.5,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Tutup ekspor CSV',
                    onPressed: isBusy ? null : () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              const Text(
                'Pilih cakupan data',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 8),
              if (_hasFilteredScope) ...[
                _ScopeOptionCard(
                  title: 'Sesuai Filter Riwayat',
                  subtitle:
                      '${widget.activeFilterSummary!} · ${widget.filteredTransactions!.length} transaksi',
                  selected: _selectedScope == _CsvExportScope.filtered,
                  onTap: isBusy
                      ? null
                      : () => setState(
                            () => _selectedScope = _CsvExportScope.filtered,
                          ),
                ),
                const SizedBox(height: 8),
              ],
              _ScopeOptionCard(
                title: 'Bulan Ini',
                subtitle:
                    '$currentMonthLabel · ${currentMonthTx.length} transaksi',
                selected: _selectedScope == _CsvExportScope.currentMonth,
                onTap: isBusy
                    ? null
                    : () => setState(
                          () => _selectedScope = _CsvExportScope.currentMonth,
                        ),
              ),
              const SizedBox(height: 8),
              _ScopeOptionCard(
                title: 'Semua Transaksi',
                subtitle: 'Seluruh riwayat · ${allTx.length} transaksi',
                selected: _selectedScope == _CsvExportScope.all,
                onTap: isBusy
                    ? null
                    : () => setState(() => _selectedScope = _CsvExportScope.all),
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: AppTheme.bentoCard(radius: 18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            color: AppColors.limeSoft,
                            borderRadius: BorderRadius.circular(11),
                          ),
                          child: const Icon(
                            Icons.table_chart_outlined,
                            size: 20,
                            color: AppColors.amanText,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                fileName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                selectedTx.isEmpty
                                    ? 'Belum ada transaksi pada pilihan ini'
                                    : '${selectedTx.length} transaksi · Keluar ${AppFormatters.formatRupiah(totalExpense)} · Masuk ${AppFormatters.formatRupiah(totalIncome)}',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                  color: selectedTx.isEmpty
                                      ? AppColors.hampirText
                                      : AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    const Divider(height: 1, color: AppColors.cardBorder),
                    const SizedBox(height: 9),
                    const Text(
                      'Format CSV (UTF-8) siap dibuka di Excel & Google Sheets. Kolom: Tanggal, Tipe, Kategori, NominalAsli, MataUang, Kurs, NominalIDR, Sumber, Catatan.',
                      style: TextStyle(
                        fontSize: 11.5,
                        height: 1.4,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton.icon(
                  onPressed: canExport
                      ? () => _handleSaveToDevice(selectedTx, fileName)
                      : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.lime,
                    foregroundColor: AppColors.charcoal,
                    disabledBackgroundColor: const Color(0xFFE5E7EB),
                    disabledForegroundColor: AppColors.textSecondary,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  icon: _busyAction == _ExportAction.save
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppColors.charcoal,
                          ),
                        )
                      : const Icon(Icons.download_rounded, size: 20),
                  label: const Text(
                    'Simpan ke Perangkat',
                    maxLines: 1,
                    softWrap: false,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: OutlinedButton.icon(
                  onPressed: canExport
                      ? () => _handleShareCsv(selectedTx, fileName)
                      : null,
                  style: OutlinedButton.styleFrom(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  icon: _busyAction == _ExportAction.share
                      ? const SizedBox(
                          width: 17,
                          height: 17,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppColors.charcoal,
                          ),
                        )
                      : const Icon(Icons.share_outlined, size: 19),
                  label: const Text(
                    'Bagikan File CSV',
                    maxLines: 1,
                    softWrap: false,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ScopeOptionCard extends StatelessWidget {
  const _ScopeOptionCard({
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.limeSoft.withValues(alpha: 0.6) : AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: selected ? AppColors.amanBar : AppColors.cardBorder,
          width: selected ? 1.5 : 1,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Icon(
                selected
                    ? Icons.check_circle_rounded
                    : Icons.radio_button_unchecked_rounded,
                size: 22,
                color: selected ? AppColors.amanText : AppColors.textSecondary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
