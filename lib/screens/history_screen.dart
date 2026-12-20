import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../logic/formatters.dart';
import '../models/transaction_model.dart';
import '../providers/wallet_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/detected_inbox_sheet.dart';
import '../widgets/empty_loading_error_views.dart';
import '../widgets/export_csv_sheet.dart';
import '../widgets/header_notification_button.dart';
import '../widgets/transaction_tile.dart';
import 'add_transaction_screen.dart';

enum _HistoryFilter { all, expense, income, foreign }

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  final TextEditingController _searchController = TextEditingController();
  _HistoryFilter _activeFilter = _HistoryFilter.all;
  int? _filterYear;
  int? _filterMonth;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<TransactionModel> _applyFilters(
    List<TransactionModel> source,
    WalletProvider wallet,
  ) {
    final query = _searchController.text.trim().toLowerCase();

    return source.where((tx) {
      if (_filterYear != null && _filterMonth != null) {
        if (tx.date.year != _filterYear || tx.date.month != _filterMonth) {
          return false;
        }
      }

      switch (_activeFilter) {
        case _HistoryFilter.expense:
          if (tx.type != TransactionType.expense) return false;
        case _HistoryFilter.income:
          if (tx.type != TransactionType.income) return false;
        case _HistoryFilter.foreign:
          if (!tx.isForeignCurrency) return false;
        case _HistoryFilter.all:
          break;
      }

      if (query.isNotEmpty) {
        final categoryName =
            wallet.findCategoryById(tx.categoryId)?.name.toLowerCase() ?? '';
        final noteMatch = tx.note.toLowerCase().contains(query);
        final categoryMatch = categoryName.contains(query);
        final currencyMatch = tx.currencyCode.toLowerCase().contains(query);
        if (!noteMatch && !categoryMatch && !currencyMatch) {
          return false;
        }
      }

      return true;
    }).toList();
  }

  Map<DateTime, List<TransactionModel>> _groupByDate(
    List<TransactionModel> items,
  ) {
    final grouped = <DateTime, List<TransactionModel>>{};
    for (final tx in items) {
      final dayKey = DateTime(tx.date.year, tx.date.month, tx.date.day);
      grouped.putIfAbsent(dayKey, () => []).add(tx);
    }
    return grouped;
  }

  void _resetFilters() {
    setState(() {
      _searchController.clear();
      _activeFilter = _HistoryFilter.all;
      _filterYear = null;
      _filterMonth = null;
    });
  }

  String _buildActiveFilterSummary() {
    final parts = <String>[];
    switch (_activeFilter) {
      case _HistoryFilter.expense:
        parts.add('Pengeluaran');
      case _HistoryFilter.income:
        parts.add('Pemasukan');
      case _HistoryFilter.foreign:
        parts.add('USD / Asing');
      case _HistoryFilter.all:
        break;
    }
    if (_filterYear != null && _filterMonth != null) {
      parts.add(
        '${AppFormatters.formatShortMonth(_filterMonth!)} $_filterYear',
      );
    }
    final query = _searchController.text.trim();
    if (query.isNotEmpty) {
      parts.add('"$query"');
    }
    return parts.join(' · ');
  }

  Future<void> _showMonthFilterSheet(WalletProvider wallet) async {
    final now = DateTime.now();
    final monthOptions = <DateTime>[
      DateTime(now.year, now.month),
      DateTime(now.year, now.month - 1),
      DateTime(now.year, now.month - 2),
      DateTime(now.year, now.month - 3),
    ];

    for (final tx in wallet.transactions) {
      final key = DateTime(tx.date.year, tx.date.month);
      if (!monthOptions.any((m) => m.year == key.year && m.month == key.month)) {
        monthOptions.add(key);
      }
    }
    monthOptions.sort((a, b) => b.compareTo(a));

    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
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
                  'Filter Bulan',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 12),
                ListTile(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  title: const Text(
                    'Semua Bulan',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  trailing: _filterYear == null
                      ? const Icon(
                          Icons.check_circle_rounded,
                          color: AppColors.amanText,
                        )
                      : null,
                  onTap: () {
                    setState(() {
                      _filterYear = null;
                      _filterMonth = null;
                    });
                    Navigator.of(context).pop();
                  },
                ),
                for (final option in monthOptions.take(6))
                  ListTile(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    title: Text(
                      AppFormatters.formatMonthYear(option.year, option.month),
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    trailing: _filterYear == option.year &&
                            _filterMonth == option.month
                        ? const Icon(
                            Icons.check_circle_rounded,
                            color: AppColors.amanText,
                          )
                        : null,
                    onTap: () {
                      setState(() {
                        _filterYear = option.year;
                        _filterMonth = option.month;
                      });
                      Navigator.of(context).pop();
                    },
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final wallet = context.watch<WalletProvider>();

    if (wallet.isLoading && wallet.transactions.isEmpty) {
      return const SafeArea(
        child: AppLoadingView(message: 'Memuat riwayat transaksi...'),
      );
    }

    if (wallet.errorMessage != null) {
      return SafeArea(
        child: AppErrorView(
          message: wallet.errorMessage!,
          onRetry: wallet.loadAllData,
        ),
      );
    }

    final filtered = _applyFilters(wallet.transactions, wallet);
    final grouped = _groupByDate(filtered);
    final sortedDays = grouped.keys.toList()..sort((a, b) => b.compareTo(a));
    final pendingCount = wallet.pendingNotifications.length;
    final hasActiveFilter = _activeFilter != _HistoryFilter.all ||
        _filterYear != null ||
        _searchController.text.trim().isNotEmpty;

    final monthChipLabel = _filterYear != null && _filterMonth != null
        ? '${AppFormatters.formatShortMonth(_filterMonth!)} $_filterYear'
        : 'Bulan';

    return SafeArea(
      bottom: false,
      child: RefreshIndicator(
        color: AppColors.charcoal,
        backgroundColor: AppColors.lime,
        onRefresh: wallet.loadAllData,
        child: ListView(
          padding: const EdgeInsets.only(top: 14, bottom: 120),
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  const Expanded(
                    child: Text(
                      'Riwayat',
                      style: AppTheme.pageTitleStyle,
                    ),
                  ),
                  const SizedBox(width: 12),
                  const HeaderNotificationButton(),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: [
                  Expanded(
                    child: Semantics(
                      textField: true,
                      label: 'Cari catatan atau merchant',
                      child: TextField(
                        controller: _searchController,
                        onChanged: (_) => setState(() {}),
                        decoration: InputDecoration(
                          hintText: 'Cari catatan atau merchant...',
                          prefixIcon: const Icon(
                            Icons.search_rounded,
                            color: AppColors.textSecondary,
                          ),
                          suffixIcon: _searchController.text.isNotEmpty
                              ? IconButton(
                                  tooltip: 'Hapus pencarian',
                                  onPressed: () {
                                    _searchController.clear();
                                    setState(() {});
                                  },
                                  icon:
                                      const Icon(Icons.close_rounded, size: 20),
                                )
                              : null,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Tooltip(
                    message: 'Ekspor transaksi ke CSV',
                    child: Semantics(
                      button: true,
                      label: 'Ekspor transaksi ke CSV',
                      child: Material(
                        color: AppColors.limeSoft,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                          side: BorderSide(
                            color: AppColors.amanBar.withValues(alpha: 0.35),
                          ),
                        ),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(16),
                          onTap: () => showExportCsvSheet(
                            context,
                            filteredTransactions:
                                hasActiveFilter ? filtered : null,
                            activeFilterSummary: hasActiveFilter
                                ? _buildActiveFilterSummary()
                                : null,
                          ),
                          child: const SizedBox(
                            width: 50,
                            height: 50,
                            child: Icon(
                              Icons.file_download_outlined,
                              color: AppColors.amanText,
                              size: 22,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: [
                  _FilterTab(
                    label: 'Semua',
                    selected: _activeFilter == _HistoryFilter.all,
                    onTap: () => setState(() => _activeFilter = _HistoryFilter.all),
                  ),
                  const SizedBox(width: 8),
                  _FilterTab(
                    label: 'Pengeluaran',
                    selected: _activeFilter == _HistoryFilter.expense,
                    onTap: () =>
                        setState(() => _activeFilter = _HistoryFilter.expense),
                  ),
                  const SizedBox(width: 8),
                  _FilterTab(
                    label: 'Pemasukan',
                    selected: _activeFilter == _HistoryFilter.income,
                    onTap: () =>
                        setState(() => _activeFilter = _HistoryFilter.income),
                  ),
                  const SizedBox(width: 8),
                  _FilterTab(
                    label: 'USD / Asing',
                    selected: _activeFilter == _HistoryFilter.foreign,
                    onTap: () =>
                        setState(() => _activeFilter = _HistoryFilter.foreign),
                  ),
                  const SizedBox(width: 8),
                  _FilterTab(
                    label: monthChipLabel,
                    selected: _filterYear != null,
                    onTap: () => _showMonthFilterSheet(wallet),
                  ),
                ],
              ),
            ),
            if (pendingCount > 0) ...[
              const SizedBox(height: 14),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.infoBg,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: AppColors.infoBorder),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: const Color(0xFFDBEAFE),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.notifications_none_rounded,
                          color: AppColors.infoText,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          '$pendingCount transaksi dari notifikasi belum disimpan',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            height: 1.35,
                            color: Color(0xFF1E3A8A),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Material(
                        color: AppColors.surface,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                          side: const BorderSide(color: AppColors.infoBorder),
                        ),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(12),
                          onTap: () => showDetectedInboxSheet(context),
                          child: Container(
                            constraints: const BoxConstraints(minHeight: 44),
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            alignment: Alignment.center,
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  'Tinjau',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.infoText,
                                  ),
                                ),
                                SizedBox(width: 2),
                                Icon(
                                  Icons.chevron_right_rounded,
                                  size: 16,
                                  color: AppColors.infoText,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
            const SizedBox(height: 18),
            if (wallet.transactions.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: AppEmptyView(
                  icon: Icons.history_rounded,
                  title: 'Riwayat Masih Kosong',
                  description:
                      'Semua pengeluaran dan pemasukan Anda akan muncul berurutan per tanggal di sini.',
                  actionLabel: 'Catat Transaksi',
                  onAction: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const AddTransactionScreen(),
                    ),
                  ),
                ),
              )
            else if (sortedDays.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: AppEmptyView(
                  icon: Icons.search_off_rounded,
                  title: 'Tidak Ada Transaksi Cocok',
                  description:
                      'Coba ubah kata kunci pencarian atau pilih filter lain untuk melihat catatan Anda.',
                  actionLabel: hasActiveFilter ? 'Reset Filter' : null,
                  onAction: hasActiveFilter ? _resetFilters : null,
                ),
              )
            else
              for (final day in sortedDays)
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(left: 2, bottom: 8),
                        child: Text(
                          AppFormatters.formatRelativeDateHeader(day),
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        decoration: AppTheme.bentoCard(),
                        child: Column(
                          children: [
                            for (var i = 0; i < grouped[day]!.length; i++) ...[
                              if (i > 0)
                                const Divider(
                                  height: 1,
                                  indent: 16,
                                  endIndent: 16,
                                  color: AppColors.cardBorder,
                                ),
                              TransactionTile(
                                transaction: grouped[day]![i],
                                category: wallet.findCategoryById(
                                  grouped[day]![i].categoryId,
                                ),
                                showSourceBadge: true,
                                showRelativeDate: false,
                                horizontalPadding: 16,
                                onTap: () => Navigator.of(context).push(
                                  MaterialPageRoute<void>(
                                    builder: (_) => AddTransactionScreen(
                                      existingTransaction: grouped[day]![i],
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
          ],
        ),
      ),
    );
  }
}

class _FilterTab extends StatelessWidget {
  const _FilterTab({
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
      color: selected ? AppColors.lime : AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: selected ? AppColors.lime : AppColors.cardBorder,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 44),
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
              color: selected ? AppColors.charcoal : AppColors.textPrimary,
            ),
          ),
        ),
      ),
    );
  }
}
