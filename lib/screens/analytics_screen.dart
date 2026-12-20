import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../logic/formatters.dart';
import '../providers/wallet_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/empty_loading_error_views.dart';
import '../widgets/header_notification_button.dart';
import 'add_transaction_screen.dart';

class AnalyticsScreen extends StatefulWidget {
  const AnalyticsScreen({super.key});

  @override
  State<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends State<AnalyticsScreen> {
  int? _highlightedIndex;

  Future<void> _showMonthPickerSheet(WalletProvider wallet) async {
    final now = DateTime.now();
    final monthOptions = <DateTime>[
      for (var i = 0; i < 6; i++) DateTime(now.year, now.month - i),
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
      builder: (sheetContext) {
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
                  'Pilih Periode Bulan',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 10),
                for (final option in monthOptions.take(6))
                  ListTile(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    title: Text(
                      AppFormatters.formatMonthYear(option.year, option.month),
                      style: TextStyle(
                        fontWeight: wallet.selectedYear == option.year &&
                                wallet.selectedMonth == option.month
                            ? FontWeight.w700
                            : FontWeight.w600,
                      ),
                    ),
                    trailing: wallet.selectedYear == option.year &&
                            wallet.selectedMonth == option.month
                        ? const Icon(
                            Icons.check_circle_rounded,
                            color: AppColors.amanText,
                          )
                        : null,
                    onTap: () {
                      setState(() => _highlightedIndex = null);
                      wallet.setSelectedMonth(option.year, option.month);
                      Navigator.of(sheetContext).pop();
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
        child: AppLoadingView(message: 'Menghitung analitik pengeluaran bulanan...'),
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

    final year = wallet.selectedYear;
    final month = wallet.selectedMonth;
    final prevDate = DateTime(year, month - 1, 1);
    final prevMonthShort = AppFormatters.formatShortMonth(prevDate.month);

    final items = wallet.analyticsForMonth(year, month);
    final totalExpense = wallet.totalExpenseForMonth(year, month);

    final activeIndex =
        (_highlightedIndex != null && _highlightedIndex! < items.length)
            ? _highlightedIndex
            : null;
    final focusedItem = activeIndex != null ? items[activeIndex] : null;

    return SafeArea(
      bottom: false,
      child: RefreshIndicator(
        color: AppColors.charcoal,
        backgroundColor: AppColors.lime,
        onRefresh: wallet.loadAllData,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 120),
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: const [
                Expanded(
                  child: Text(
                    'Analitik',
                    style: AppTheme.pageTitleStyle,
                  ),
                ),
                SizedBox(width: 12),
                HeaderNotificationButton(),
              ],
            ),
            const SizedBox(height: 16),
            if (items.isEmpty)
              Container(
                padding: const EdgeInsets.all(20),
                decoration: AppTheme.bentoCard(),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Distribusi Pengeluaran',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        _InlineMonthDropdown(
                          label: AppFormatters.formatMonthYear(year, month),
                          onTap: () => _showMonthPickerSheet(wallet),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    AppEmptyView(
                      icon: Icons.pie_chart_outline_rounded,
                      title: 'Belum Ada Pengeluaran di Bulan Ini',
                      description:
                          'Grafik lingkaran per kategori akan muncul otomatis setelah Anda mencatat pengeluaran pada ${AppFormatters.formatMonthYear(year, month)}.',
                      actionLabel: 'Catat Pengeluaran',
                      embedded: true,
                      onAction: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const AddTransactionScreen(),
                        ),
                      ),
                    ),
                  ],
                ),
              )
            else ...[
              Container(
                padding: const EdgeInsets.all(20),
                decoration: AppTheme.bentoCard(),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Distribusi Pengeluaran',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        _InlineMonthDropdown(
                          label: AppFormatters.formatMonthYear(year, month),
                          onTap: () => _showMonthPickerSheet(wallet),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      height: 224,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          PieChart(
                            PieChartData(
                              sectionsSpace: 3,
                              centerSpaceRadius: 68,
                              startDegreeOffset: -90,
                              pieTouchData: PieTouchData(
                                touchCallback: (event, response) {
                                  if (!event.isInterestedForInteractions) return;
                                  final touched =
                                      response?.touchedSection?.touchedSectionIndex;
                                  if (touched == null || touched < 0) return;
                                  if (event is FlTapUpEvent) {
                                    setState(() {
                                      _highlightedIndex =
                                          _highlightedIndex == touched
                                              ? null
                                              : touched;
                                    });
                                  }
                                },
                              ),
                              sections: [
                                for (var i = 0; i < items.length; i++)
                                  PieChartSectionData(
                                    value: items[i].amount,
                                    color: _chartColorFor(items[i], i),
                                    radius: activeIndex == i ? 40 : 32,
                                    showTitle: false,
                                    borderSide: activeIndex == i
                                        ? const BorderSide(
                                            color: AppColors.charcoal,
                                            width: 2,
                                          )
                                        : BorderSide.none,
                                  ),
                              ],
                            ),
                          ),
                          SizedBox(
                            width: 124,
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  focusedItem != null
                                      ? focusedItem.category.name
                                      : 'Total Keluar',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(
                                    AppFormatters.formatRupiah(
                                      focusedItem?.amount ?? totalExpense,
                                    ),
                                    style: const TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: -0.5,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                ),
                                if (focusedItem != null) ...[
                                  const SizedBox(height: 2),
                                  Text(
                                    '${focusedItem.sharePercent.toStringAsFixed(1)}%',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.amanText,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (var i = 0; i < items.length; i++)
                          _LegendPastelPill(
                            label: items[i].category.name,
                            percent: items[i].sharePercent,
                            color: _chartColorFor(items[i], i),
                            selected: activeIndex == i,
                            onTap: () {
                              setState(() {
                                _highlightedIndex =
                                    _highlightedIndex == i ? null : i;
                              });
                            },
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                'Rincian per Kategori',
                style: AppTheme.sectionTitleStyle,
              ),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.symmetric(vertical: 4),
                decoration: AppTheme.bentoCard(),
                child: Column(
                  children: [
                    for (var index = 0; index < items.length; index++) ...[
                      if (index > 0)
                        const Divider(
                          height: 1,
                          indent: 16,
                          endIndent: 16,
                          color: AppColors.cardBorder,
                        ),
                      Builder(
                        builder: (context) {
                          final item = items[index];
                          final swatch = _chartColorFor(item, index);
                          final isHighlighted = activeIndex == index;

                          return InkWell(
                            borderRadius: BorderRadius.circular(16),
                            onTap: () {
                              setState(() {
                                _highlightedIndex =
                                    _highlightedIndex == index ? null : index;
                              });
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 14,
                              ),
                              decoration: BoxDecoration(
                                color: isHighlighted
                                    ? AppColors.limeSoft.withValues(alpha: 0.45)
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    width: 44,
                                    height: 44,
                                    decoration: BoxDecoration(
                                      color: AppColors.softTint(swatch),
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                    child: Icon(
                                      AppIcons.fromName(item.category.iconName),
                                      size: 21,
                                      color: AppColors.iconOnPastel(swatch),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          item.category.name,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontSize: 15,
                                            fontWeight: FontWeight.w700,
                                            color: AppColors.textPrimary,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          '${item.sharePercent.toStringAsFixed(1)}% dari total pengeluaran',
                                          style: const TextStyle(
                                            fontSize: 12,
                                            color: AppColors.textSecondary,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  ConstrainedBox(
                                    constraints:
                                        const BoxConstraints(maxWidth: 132),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.end,
                                      children: [
                                        FittedBox(
                                          fit: BoxFit.scaleDown,
                                          alignment: Alignment.centerRight,
                                          child: Text(
                                            AppFormatters.formatRupiah(
                                              item.amount,
                                            ),
                                            maxLines: 1,
                                            style: const TextStyle(
                                              fontSize: 14.5,
                                              fontWeight: FontWeight.w800,
                                              color: AppColors.textPrimary,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          _deltaCaption(
                                            item.deltaPercent,
                                            prevMonthShort,
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          textAlign: TextAlign.right,
                                          style: TextStyle(
                                            fontSize: 11.5,
                                            fontWeight: FontWeight.w700,
                                            color: _deltaColor(
                                              item.deltaPercent,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Color _chartColorFor(CategoryAnalyticsItem item, int index) {
    const chartPastels = [
      AppColors.pastelPeach,
      AppColors.pastelPink,
      AppColors.pastelBlue,
      AppColors.pastelLime,
      AppColors.pastelSlate,
    ];
    if (item.category.colorValue != 0) {
      return Color(item.category.colorValue);
    }
    return chartPastels[index % chartPastels.length];
  }

  String _deltaCaption(double? delta, String prevMonthShort) {
    if (delta == null) return 'Baru di bulan ini';
    final sign = delta >= 0 ? '+' : '';
    return '$sign${delta.toStringAsFixed(0)}% vs $prevMonthShort';
  }

  Color _deltaColor(double? delta) {
    if (delta == null) return AppColors.textSecondary;
    if (delta > 0) return AppColors.melebihiText;
    if (delta < 0) return AppColors.amanText;
    return AppColors.textSecondary;
  }
}

class _InlineMonthDropdown extends StatelessWidget {
  const _InlineMonthDropdown({
    required this.label,
    required this.onTap,
  });

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: 'Pilih periode bulan',
      child: Semantics(
        button: true,
        label: 'Pilih periode bulan, saat ini $label',
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 44),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(width: 2),
                  const Icon(
                    Icons.keyboard_arrow_down_rounded,
                    size: 18,
                    color: AppColors.textSecondary,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _LegendPastelPill extends StatelessWidget {
  const _LegendPastelPill({
    required this.label,
    required this.percent,
    required this.color,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final double percent;
  final Color color;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? color : AppColors.softTint(color),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: selected ? AppColors.charcoal : Colors.transparent,
          width: 1.4,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 44),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 9,
                height: 9,
                decoration: BoxDecoration(
                  color: selected ? AppColors.charcoal : color,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 7),
              Flexible(
                child: Text(
                  '$label · ${percent.round()}%',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.charcoal,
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
