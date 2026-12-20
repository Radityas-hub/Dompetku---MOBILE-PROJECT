import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../logic/formatters.dart';
import '../providers/exchange_rate_provider.dart';
import '../providers/wallet_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/empty_loading_error_views.dart';
import '../widgets/header_notification_button.dart';
import '../widgets/status_pill.dart';
import '../widgets/transaction_tile.dart';
import 'add_transaction_screen.dart';
import 'settings_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.onNavigateTab,
  });

  final ValueChanged<int> onNavigateTab;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  static const double _sheetMaxSize = 0.98;
  static const double _topListPadding = 14.0;
  static const double _sheetGapBelowContent = 12.0;

  final DraggableScrollableController _sheetController =
      DraggableScrollableController();
  final GlobalKey _topContentKey = GlobalKey();

  double _sheetInitialSize = 0.24;
  bool _isAnimatingSheet = false;

  @override
  void dispose() {
    _sheetController.dispose();
    super.dispose();
  }

  void _syncAdaptiveSheetSize(double availableHeight, double bottomInset) {
    if (!mounted || availableHeight <= 0) return;
    final ctx = _topContentKey.currentContext;
    if (ctx == null) return;
    final box = ctx.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize) return;

    final neededTop = _topListPadding + box.size.height + _sheetGapBelowContent;
    final remaining = availableHeight - neededTop;
    // Scaffold(extendBody: true) already includes FloatingBottomNav height in bottomInset.
    final effectiveNavHeight = bottomInset > 0 ? bottomInset : 88.0;
    final minGrabbableFraction =
        ((effectiveNavHeight + 58.0) / availableHeight).clamp(0.16, 0.28);
    final target =
        (remaining / availableHeight).clamp(minGrabbableFraction, 0.44);

    if ((target - _sheetInitialSize).abs() > 0.008) {
      final previousInitial = _sheetInitialSize;
      setState(() => _sheetInitialSize = target);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || !_sheetController.isAttached) return;
        final wasNearInitial =
            (_sheetController.size - previousInitial).abs() < 0.14;
        if (wasNearInitial) {
          _sheetController.jumpTo(target);
        }
      });
    }
  }

  Future<void> _animateSheetTo(double target) async {
    if (!_sheetController.isAttached || _isAnimatingSheet) return;
    _isAnimatingSheet = true;
    try {
      await _sheetController.animateTo(
        target,
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
      );
    } finally {
      _isAnimatingSheet = false;
    }
  }

  void _toggleSheetExpanded() {
    if (!_sheetController.isAttached) return;
    final isExpanded = _sheetController.size > 0.6;
    _animateSheetTo(isExpanded ? _sheetInitialSize : _sheetMaxSize);
  }

  void _expandSheetIfCollapsed() {
    if (!_sheetController.isAttached) return;
    if (_sheetController.size < _sheetMaxSize - 0.05) {
      _animateSheetTo(_sheetMaxSize);
    }
  }

  void _collapseSheetIfExpanded() {
    if (!_sheetController.isAttached) return;
    if (_sheetController.size > _sheetInitialSize + 0.05) {
      _animateSheetTo(_sheetInitialSize);
    }
  }

  @override
  Widget build(BuildContext context) {
    final wallet = context.watch<WalletProvider>();
    final rates = context.watch<ExchangeRateProvider>();

    if (wallet.isLoading &&
        wallet.transactions.isEmpty &&
        wallet.categories.isEmpty) {
      return const SafeArea(
        child: AppLoadingView(message: 'Memuat ringkasan dompet bulan ini...'),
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

    final attentionItems = wallet.currentMonthAttentionCategories;
    final allTransactions = wallet.transactions;
    final safeDaily = wallet.currentMonthSafeToSpendDaily;
    final remainingDays = wallet.remainingDaysCurrentMonth;
    final hasBudget = wallet.currentMonthTotalBudget > 0;
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    return SafeArea(
      bottom: false,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final availableHeight = constraints.maxHeight;
          final sheetClearance = (availableHeight * _sheetInitialSize) + 20;

          WidgetsBinding.instance.addPostFrameCallback((_) {
            _syncAdaptiveSheetSize(availableHeight, bottomInset);
          });

          return Stack(
            children: [
              RefreshIndicator(
                color: AppColors.charcoal,
                backgroundColor: AppColors.lime,
                onRefresh: () async {
                  await Future.wait([
                    wallet.loadAllData(),
                    rates.refreshRates(),
                  ]);
                },
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: EdgeInsets.fromLTRB(
                    20,
                    _topListPadding,
                    20,
                    sheetClearance,
                  ),
                  children: [
                    Column(
                      key: _topContentKey,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Halo, ${wallet.userDisplayName}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w500,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  const FittedBox(
                                    fit: BoxFit.scaleDown,
                                    alignment: Alignment.centerLeft,
                                    child: Text(
                                      'Ringkasan Bulan Ini',
                                      maxLines: 1,
                                      style: AppTheme.pageTitleStyle,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 12),
                            const HeaderNotificationButton(),
                          ],
                        ),
                        if (rates.isOffline) ...[
                          const SizedBox(height: 10),
                          Align(
                            alignment: Alignment.centerLeft,
                            child: InkWell(
                              borderRadius: BorderRadius.circular(8),
                              onTap: () => _openSettings(context),
                              child: RateStatusBadge(
                                isOffline: true,
                                lastUpdated: rates.lastUpdated,
                              ),
                            ),
                          ),
                        ],
                        const SizedBox(height: 14),
                        _HeroBalanceCard(
                          netBalance: wallet.currentMonthNetBalance,
                          income: wallet.currentMonthIncome,
                          expense: wallet.currentMonthExpense,
                          onAnalyticsTap: () => widget.onNavigateTab(3),
                        ),
                        const SizedBox(height: 12),
                        _ScanReceiptActionBar(
                          onTap: () => _openAddTransaction(
                            context,
                            triggerScan: true,
                          ),
                        ),
                        const SizedBox(height: 12),
                        _SafeToSpendStrip(
                          safeDaily: safeDaily,
                          remainingDays: remainingDays,
                          hasBudget: hasBudget,
                          onTap: () => widget.onNavigateTab(2),
                        ),
                        const SizedBox(height: 16),
                        const Text(
                          'Perlu Perhatian',
                          style: AppTheme.sectionTitleStyle,
                        ),
                        const SizedBox(height: 8),
                        _AttentionCard(
                          key: const ValueKey('home_attention_card'),
                          items: attentionItems,
                          onTapBudget: () => widget.onNavigateTab(2),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              DraggableScrollableSheet(
                controller: _sheetController,
                initialChildSize: _sheetInitialSize,
                minChildSize: _sheetInitialSize,
                maxChildSize: _sheetMaxSize,
                snap: true,
                snapSizes: [_sheetInitialSize, _sheetMaxSize],
                builder: (context, scrollController) {
                  return Listener(
                    onPointerSignal: (signal) {
                      if (signal is PointerScrollEvent) {
                        if (signal.scrollDelta.dy > 0) {
                          if (_sheetController.isAttached &&
                              _sheetController.size < _sheetMaxSize - 0.05) {
                            _expandSheetIfCollapsed();
                          }
                        } else if (signal.scrollDelta.dy < 0 &&
                            scrollController.hasClients &&
                            scrollController.offset <= 0) {
                          _collapseSheetIfExpanded();
                        }
                      }
                    },
                    child: NotificationListener<ScrollNotification>(
                      onNotification: (notification) {
                        if (notification is ScrollUpdateNotification &&
                            (notification.scrollDelta ?? 0) > 0 &&
                            notification.metrics.pixels > 2 &&
                            _sheetController.isAttached &&
                            _sheetController.size < _sheetMaxSize - 0.05) {
                          _expandSheetIfCollapsed();
                          if (scrollController.hasClients &&
                              scrollController.offset > 0) {
                            scrollController.jumpTo(0);
                          }
                        }
                        return false;
                      },
                      child: Container(
                        key: const ValueKey('home_recent_sheet'),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(28),
                          ),
                          border: const Border(
                            top: BorderSide(color: AppColors.cardBorder),
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.charcoal.withValues(alpha: 0.08),
                              blurRadius: 24,
                              offset: const Offset(0, -6),
                            ),
                          ],
                        ),
                        child: Column(
                          children: [
                            GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: _toggleSheetExpanded,
                              onVerticalDragUpdate: (details) {
                                if (!_sheetController.isAttached) return;
                                final deltaFraction =
                                    -(details.primaryDelta ?? 0) /
                                        availableHeight;
                                final nextSize =
                                    (_sheetController.size + deltaFraction)
                                        .clamp(
                                  _sheetInitialSize,
                                  _sheetMaxSize,
                                );
                                _sheetController.jumpTo(nextSize);
                              },
                              onVerticalDragEnd: (details) {
                                if (!_sheetController.isAttached) return;
                                final velocity = details.primaryVelocity ?? 0;
                                if (velocity < -250) {
                                  _animateSheetTo(_sheetMaxSize);
                                } else if (velocity > 250) {
                                  _animateSheetTo(_sheetInitialSize);
                                } else {
                                  final midpoint =
                                      (_sheetInitialSize + _sheetMaxSize) / 2;
                                  _animateSheetTo(
                                    _sheetController.size >= midpoint
                                        ? _sheetMaxSize
                                        : _sheetInitialSize,
                                  );
                                }
                              },
                              child: Padding(
                                padding:
                                    const EdgeInsets.fromLTRB(20, 12, 20, 4),
                                child: Column(
                                  children: [
                                    Semantics(
                                      button: true,
                                      label:
                                          'Tarik atau ketuk untuk memperluas Transaksi Terbaru',
                                      child: Padding(
                                        padding: const EdgeInsets.only(
                                          top: 2,
                                          bottom: 8,
                                        ),
                                        child: Center(
                                          child: Container(
                                            width: 42,
                                            height: 4.5,
                                            decoration: BoxDecoration(
                                              color: const Color(0xFFD0D5DD),
                                              borderRadius:
                                                  BorderRadius.circular(999),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                    Row(
                                      children: [
                                        const Expanded(
                                          child: Text(
                                            'Transaksi Terbaru',
                                            style: AppTheme.sectionTitleStyle,
                                          ),
                                        ),
                                        TextButton(
                                          onPressed: () =>
                                              widget.onNavigateTab(1),
                                          style: TextButton.styleFrom(
                                            foregroundColor: AppColors.amanText,
                                            minimumSize: const Size(44, 44),
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 8,
                                            ),
                                          ),
                                          child: const Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Text(
                                                'Semua',
                                                style: TextStyle(
                                                  fontWeight: FontWeight.w700,
                                                  fontSize: 13.5,
                                                ),
                                              ),
                                              SizedBox(width: 2),
                                              Icon(
                                                Icons.chevron_right_rounded,
                                                size: 18,
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            Expanded(
                              child: ListView(
                                controller: scrollController,
                                padding:
                                    const EdgeInsets.fromLTRB(20, 0, 20, 120),
                                children: [
                                  if (allTransactions.isEmpty)
                                    AppEmptyView(
                                      icon: Icons.receipt_long_outlined,
                                      title: 'Belum Ada Transaksi',
                                      description:
                                          'Catat pengeluaran atau pemasukan pertama Anda untuk melihat ringkasan saldo di sini.',
                                      actionLabel: 'Catat Transaksi',
                                      embedded: true,
                                      onAction: () =>
                                          _openAddTransaction(context),
                                    )
                                  else
                                    Column(
                                      children: [
                                        for (var i = 0;
                                            i < allTransactions.length;
                                            i++) ...[
                                          if (i > 0)
                                            const Divider(
                                              height: 1,
                                              color: AppColors.cardBorder,
                                            ),
                                          TransactionTile(
                                            transaction: allTransactions[i],
                                            category: wallet.findCategoryById(
                                              allTransactions[i].categoryId,
                                            ),
                                            showSourceBadge: false,
                                            showRelativeDate: true,
                                            horizontalPadding: 0,
                                            onTap: () =>
                                                Navigator.of(context).push(
                                              MaterialPageRoute<void>(
                                                builder: (_) =>
                                                    AddTransactionScreen(
                                                  existingTransaction:
                                                      allTransactions[i],
                                                ),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ],
          );
        },
      ),
    );
  }

  void _openSettings(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const SettingsScreen()),
    );
  }

  void _openAddTransaction(BuildContext context, {bool triggerScan = false}) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => AddTransactionScreen(triggerScanOnOpen: triggerScan),
      ),
    );
  }
}

class _HeroBalanceCard extends StatelessWidget {
  const _HeroBalanceCard({
    required this.netBalance,
    required this.income,
    required this.expense,
    required this.onAnalyticsTap,
  });

  final double netBalance;
  final double income;
  final double expense;
  final VoidCallback onAnalyticsTap;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: Container(
        width: double.infinity,
        decoration: const BoxDecoration(
          color: AppColors.charcoal,
        ),
        child: CustomPaint(
          painter: _OrbitAccentPainter(),
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Saldo Bersih Bulan Ini',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w500,
                          color: Color(0xFFD1D5DB),
                        ),
                      ),
                    ),
                    Semantics(
                      button: true,
                      label: 'Lihat Analitik Bulanan',
                      child: Material(
                        color: Colors.white.withValues(alpha: 0.10),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                          side: BorderSide(
                            color: Colors.white.withValues(alpha: 0.16),
                          ),
                        ),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(12),
                          onTap: onAnalyticsTap,
                          child: const SizedBox(
                            width: 44,
                            height: 44,
                            child: Icon(
                              Icons.north_east_rounded,
                              color: Colors.white,
                              size: 20,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    AppFormatters.formatRupiah(netBalance),
                    style: const TextStyle(
                      fontSize: 36,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -1.1,
                      color: Colors.white,
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: _FlowMiniCard(
                        icon: Icons.south_west_rounded,
                        label: 'Masuk +${AppFormatters.formatRupiah(income)}',
                        background: const Color(0xFF283324),
                        foreground: const Color(0xFFC5F667),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _FlowMiniCard(
                        icon: Icons.north_east_rounded,
                        label: 'Keluar -${AppFormatters.formatRupiah(expense)}',
                        background: const Color(0xFF362427),
                        foreground: const Color(0xFFFCA5A5),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _FlowMiniCard extends StatelessWidget {
  const _FlowMiniCard({
    required this.icon,
    required this.label,
    required this.background,
    required this.foreground,
  });

  final IconData icon;
  final String label;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(12),
      ),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: foreground),
            const SizedBox(width: 5),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: foreground,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OrbitAccentPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width * 0.90, size.height * 0.24);
    final arcPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.07)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;

    for (final radius in [34.0, 62.0, 92.0, 122.0]) {
      canvas.drawCircle(center, radius, arcPaint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _ScanReceiptActionBar extends StatelessWidget {
  const _ScanReceiptActionBar({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.lime,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: const SizedBox(
          width: double.infinity,
          height: 52,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.document_scanner_outlined,
                size: 20,
                color: AppColors.charcoal,
              ),
              SizedBox(width: 8),
              Text(
                'Scan Struk',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: AppColors.charcoal,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SafeToSpendStrip extends StatelessWidget {
  const _SafeToSpendStrip({
    required this.safeDaily,
    required this.remainingDays,
    required this.hasBudget,
    required this.onTap,
  });

  final double safeDaily;
  final int remainingDays;
  final bool hasBudget;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.amanBg,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: const Color(0xFFDDF5AA),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.check_circle_outline_rounded,
                  color: AppColors.amanText,
                  size: 21,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Aman Dipakai Hari Ini',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      hasBudget
                          ? 'sisa $remainingDays hari'
                          : 'Atur anggaran bulanan terlebih dahulu',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w500,
                        color: AppColors.amanText,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              RichText(
                text: TextSpan(
                  children: [
                    TextSpan(
                      text: AppFormatters.formatRupiah(safeDaily),
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const TextSpan(
                      text: '/hr',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.amanText,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AttentionCard extends StatelessWidget {
  const _AttentionCard({
    super.key,
    required this.items,
    required this.onTapBudget,
  });

  final List<CategoryBudgetSummary> items;
  final VoidCallback onTapBudget;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return Material(
        color: AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: const BorderSide(color: AppColors.cardBorder),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(22),
          onTap: onTapBudget,
          child: const Padding(
            padding: EdgeInsets.all(16),
            child: Row(
              children: [
                Icon(
                  Icons.check_circle_outline_rounded,
                  color: AppColors.amanText,
                  size: 22,
                ),
                SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Semua kategori anggaran bulan ini masih dalam batas aman.',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final displayItems = items.take(2).toList();

    return Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: const BorderSide(color: AppColors.cardBorder),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: onTapBudget,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              for (var i = 0; i < displayItems.length; i++) ...[
                if (i > 0)
                  Container(
                    width: 1,
                    height: 52,
                    margin: const EdgeInsets.symmetric(horizontal: 10),
                    color: AppColors.cardBorder,
                  ),
                Expanded(
                  child: _MiniRingMetric(summary: displayItems[i]),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _MiniRingMetric extends StatelessWidget {
  const _MiniRingMetric({required this.summary});

  final CategoryBudgetSummary summary;

  @override
  Widget build(BuildContext context) {
    final status = summary.status!;
    final barColor = StatusPill.barColorFor(status);
    final clamped = summary.usageRatio.clamp(0.0, 1.0);
    final remaining = (1.0 - clamped).clamp(0.0, 1.0);

    return Row(
      children: [
        SizedBox(
          width: 52,
          height: 52,
          child: Stack(
            alignment: Alignment.center,
            children: [
              PieChart(
                PieChartData(
                  startDegreeOffset: -90,
                  sectionsSpace: 0,
                  centerSpaceRadius: 19,
                  sections: [
                    PieChartSectionData(
                      value: clamped > 0 ? clamped * 100 : 0.1,
                      color: barColor,
                      radius: 6,
                      showTitle: false,
                    ),
                    if (remaining > 0)
                      PieChartSectionData(
                        value: remaining * 100,
                        color: AppColors.cardBorder,
                        radius: 6,
                        showTitle: false,
                      ),
                  ],
                ),
              ),
              Text(
                '${summary.usagePercent}%',
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                summary.category.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 5),
              StatusPill(status: status, compact: true),
            ],
          ),
        ),
      ],
    );
  }
}
