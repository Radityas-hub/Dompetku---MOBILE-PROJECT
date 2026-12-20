import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../logic/budget_calculator.dart';
import '../logic/formatters.dart';
import '../models/category_model.dart';
import '../models/transaction_model.dart';
import '../providers/wallet_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/empty_loading_error_views.dart';
import '../widgets/header_notification_button.dart';
import '../widgets/status_pill.dart';

class BudgetScreen extends StatelessWidget {
  const BudgetScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final wallet = context.watch<WalletProvider>();

    if (wallet.isLoading && wallet.categories.isEmpty) {
      return const SafeArea(
        child: AppLoadingView(message: 'Memuat data anggaran dan kategori...'),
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

    final now = DateTime.now();
    final year = now.year;
    final month = now.month;
    final summaries = wallet.budgetSummariesForMonth(year, month);
    final totalLimit = wallet.totalBudgetLimitForMonth(year, month);
    final totalExpense = wallet.totalExpenseForMonth(year, month);

    final overallPercent =
        totalLimit > 0 ? ((totalExpense / totalLimit) * 100).round() : 0;
    final remaining = totalLimit - totalExpense;

    final amanTotal = summaries
        .where((s) => s.status == BudgetStatus.aman)
        .fold(0.0, (sum, s) => sum + s.spent);
    final hampirTotal = summaries
        .where((s) => s.status == BudgetStatus.hampirHabis)
        .fold(0.0, (sum, s) => sum + s.spent);
    final melebihiTotal = summaries
        .where((s) => s.status == BudgetStatus.melebihi)
        .fold(0.0, (sum, s) => sum + s.spent);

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
                    'Anggaran',
                    style: AppTheme.pageTitleStyle,
                  ),
                ),
                SizedBox(width: 12),
                HeaderNotificationButton(),
              ],
            ),
            const SizedBox(height: 16),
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
                          'Total Anggaran Terpakai',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: totalLimit > 0 && overallPercent >= 100
                              ? AppColors.melebihiBg
                              : AppColors.limeSoft,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          totalLimit > 0 ? '$overallPercent%' : '0%',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
                            color: totalLimit > 0 && overallPercent >= 100
                                ? AppColors.melebihiText
                                : AppColors.amanText,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    crossAxisAlignment: WrapCrossAlignment.end,
                    spacing: 6,
                    runSpacing: 4,
                    children: [
                      Text(
                        AppFormatters.formatRupiah(totalExpense),
                        style: const TextStyle(
                          fontSize: 30,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.9,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      Text(
                        totalLimit > 0
                            ? '/ ${AppFormatters.formatRupiah(totalLimit)}'
                            : '/ Belum ada batas',
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  _SegmentedSummaryBar(
                    totalBudget: totalLimit,
                    amanSpent: amanTotal,
                    hampirSpent: hampirTotal,
                    melebihiSpent: melebihiTotal,
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Text(
                        totalLimit <= 0
                            ? 'Tap salah satu kategori di bawah untuk menetapkan batas bulanan.'
                            : (remaining >= 0
                                ? 'Sisa ${AppFormatters.formatRupiah(remaining)}'
                                : 'Melebihi ${AppFormatters.formatRupiah(remaining.abs())}'),
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: totalLimit <= 0
                              ? AppColors.textSecondary
                              : (remaining >= 0
                                  ? AppColors.textPrimary
                                  : AppColors.melebihiText),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            _AddCategoryActionBar(
              onTap: () => _openCategoryEditor(
                context,
                year: year,
                month: month,
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'Kategori anggaran',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 10),
            if (summaries.isEmpty)
              AppEmptyView(
                icon: Icons.account_balance_wallet_outlined,
                title: 'Belum Ada Kategori Pengeluaran',
                description:
                    'Tambahkan kategori seperti Makan, Transportasi, atau Tagihan untuk memantau batas anggaran bulanan.',
                actionLabel: 'Tambah Kategori',
                onAction: () => _openCategoryEditor(
                  context,
                  year: year,
                  month: month,
                ),
              )
            else
              for (final summary in summaries) ...[
                _CategoryBudgetCard(
                  summary: summary,
                  onTap: () => _openCategoryEditor(
                    context,
                    year: year,
                    month: month,
                    existingCategory: summary.category,
                    existingBudgetLimit: summary.budgetLimit,
                  ),
                ),
                const SizedBox(height: 12),
              ],
          ],
        ),
      ),
    );
  }

  Future<void> _openCategoryEditor(
    BuildContext context, {
    required int year,
    required int month,
    CategoryModel? existingCategory,
    double? existingBudgetLimit,
  }) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _CategoryBudgetEditorSheet(
        year: year,
        month: month,
        existingCategory: existingCategory,
        existingBudgetLimit: existingBudgetLimit,
      ),
    );
  }
}

class _AddCategoryActionBar extends StatelessWidget {
  const _AddCategoryActionBar({required this.onTap});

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
                Icons.add_rounded,
                size: 21,
                color: AppColors.charcoal,
              ),
              SizedBox(width: 6),
              Text(
                'Tambah Kategori',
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

class _SegmentedSummaryBar extends StatelessWidget {
  const _SegmentedSummaryBar({
    required this.totalBudget,
    required this.amanSpent,
    required this.hampirSpent,
    required this.melebihiSpent,
  });

  final double totalBudget;
  final double amanSpent;
  final double hampirSpent;
  final double melebihiSpent;

  @override
  Widget build(BuildContext context) {
    if (totalBudget <= 0) {
      return Container(
        height: 10,
        decoration: BoxDecoration(
          color: const Color(0xFFECEEF2),
          borderRadius: BorderRadius.circular(999),
        ),
      );
    }

    final totalTracked = amanSpent + hampirSpent + melebihiSpent;
    final denominator = totalTracked > totalBudget ? totalTracked : totalBudget;
    final amanFlex = ((amanSpent / denominator) * 1000).round();
    final hampirFlex = ((hampirSpent / denominator) * 1000).round();
    final melebihiFlex = ((melebihiSpent / denominator) * 1000).round();
    final emptyFlex = (1000 - amanFlex - hampirFlex - melebihiFlex).clamp(0, 1000);

    return ClipRRect(
      borderRadius: BorderRadius.circular(999),
      child: SizedBox(
        height: 10,
        child: Row(
          children: [
            if (amanFlex > 0)
              Expanded(
                flex: amanFlex,
                child: Container(
                  margin: const EdgeInsets.only(right: 2),
                  decoration: BoxDecoration(
                    color: AppColors.amanBar,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
            if (hampirFlex > 0)
              Expanded(
                flex: hampirFlex,
                child: Container(
                  margin: const EdgeInsets.only(right: 2),
                  decoration: BoxDecoration(
                    color: AppColors.hampirBar,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
            if (melebihiFlex > 0)
              Expanded(
                flex: melebihiFlex,
                child: Container(
                  margin: const EdgeInsets.only(right: 2),
                  decoration: BoxDecoration(
                    color: AppColors.melebihiBar,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
            if (emptyFlex > 0)
              Expanded(
                flex: emptyFlex,
                child: Container(
                  color: const Color(0xFFECEEF2),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _CategoryBudgetCard extends StatelessWidget {
  const _CategoryBudgetCard({
    required this.summary,
    required this.onTap,
  });

  final CategoryBudgetSummary summary;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final categoryColor = Color(summary.category.colorValue);
    final hasBudget = summary.budgetLimit != null && summary.status != null;

    return Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: const BorderSide(color: AppColors.cardBorder),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Row(
                children: [
                  Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      color: AppColors.softTint(categoryColor),
                      borderRadius: BorderRadius.circular(15),
                    ),
                    child: Icon(
                      AppIcons.fromName(summary.category.iconName),
                      size: 22,
                      color: AppColors.iconOnPastel(categoryColor),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          summary.category.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 3),
                        RichText(
                          text: TextSpan(
                            children: [
                              TextSpan(
                                text: AppFormatters.formatRupiah(summary.spent),
                                style: const TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              if (hasBudget)
                                TextSpan(
                                  text:
                                      ' / ${AppFormatters.formatRupiah(summary.budgetLimit!)}',
                                  style: const TextStyle(
                                    fontSize: 13,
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
                  const SizedBox(width: 8),
                  if (hasBudget)
                    StatusPill(status: summary.status!)
                  else
                    const Text(
                      'Tanpa anggaran',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textSecondary,
                      ),
                    ),
                ],
              ),
              if (hasBudget) ...[
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(999),
                        child: LinearProgressIndicator(
                          value: summary.usageRatio.clamp(0.0, 1.0),
                          minHeight: 8,
                          backgroundColor: const Color(0xFFECEEF2),
                          valueColor: AlwaysStoppedAnimation<Color>(
                            StatusPill.barColorFor(summary.status!),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    SizedBox(
                      width: 46,
                      child: Text(
                        '${summary.usagePercent}%',
                        textAlign: TextAlign.right,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          color: StatusPill.foregroundFor(summary.status!),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _CategoryBudgetEditorSheet extends StatefulWidget {
  const _CategoryBudgetEditorSheet({
    required this.year,
    required this.month,
    this.existingCategory,
    this.existingBudgetLimit,
  });

  final int year;
  final int month;
  final CategoryModel? existingCategory;
  final double? existingBudgetLimit;

  @override
  State<_CategoryBudgetEditorSheet> createState() =>
      _CategoryBudgetEditorSheetState();
}

class _CategoryBudgetEditorSheetState
    extends State<_CategoryBudgetEditorSheet> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _budgetController = TextEditingController();

  late String _selectedIcon;
  late Color _selectedColor;
  String? _nameError;
  String? _budgetError;

  bool get _isEditing => widget.existingCategory != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.existingCategory;
    _nameController.text = existing?.name ?? '';
    if (widget.existingBudgetLimit != null && widget.existingBudgetLimit! > 0) {
      _budgetController.text = widget.existingBudgetLimit!.round().toString();
    }
    _selectedIcon = existing?.iconName ?? 'restaurant';
    _selectedColor = existing != null
        ? Color(existing.colorValue)
        : AppColors.pastelPeach;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _budgetController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _nameController.text.trim();
    final rawBudget = _budgetController.text.trim().replaceAll(RegExp(r'[.,\s]'), '');
    double? budgetLimit;

    String? nameErr;
    String? budgetErr;

    if (name.isEmpty) {
      nameErr = 'Nama kategori wajib diisi.';
    }

    if (rawBudget.isNotEmpty) {
      budgetLimit = double.tryParse(rawBudget);
      if (budgetLimit == null || budgetLimit < 0) {
        budgetErr = 'Masukkan angka anggaran yang valid atau kosongkan.';
      } else if (budgetLimit == 0) {
        budgetLimit = null;
      }
    }

    if (nameErr != null || budgetErr != null) {
      setState(() {
        _nameError = nameErr;
        _budgetError = budgetErr;
      });
      return;
    }

    final wallet = context.read<WalletProvider>();
    if (_isEditing) {
      await wallet.updateCategoryWithBudget(
        category: widget.existingCategory!.copyWith(
          name: name,
          iconName: _selectedIcon,
          colorValue: _selectedColor.toARGB32(),
        ),
        year: widget.year,
        month: widget.month,
        budgetLimit: budgetLimit,
      );
    } else {
      await wallet.addCategoryWithBudget(
        category: CategoryModel(
          name: name,
          type: TransactionType.expense,
          iconName: _selectedIcon,
          colorValue: _selectedColor.toARGB32(),
          defaultMonthlyBudget: budgetLimit,
        ),
        year: widget.year,
        month: widget.month,
        budgetLimit: budgetLimit,
      );
    }

    if (!mounted) return;
    Navigator.of(context).pop();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          _isEditing
              ? 'Kategori & anggaran diperbarui.'
              : 'Kategori "$name" berhasil ditambahkan.',
        ),
      ),
    );
  }

  Future<void> _deleteCategory() async {
    final existing = widget.existingCategory;
    if (existing?.id == null) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Text(
          'Hapus Kategori?',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        content: Text(
          'Kategori "${existing!.name}" beserta batas anggarannya akan dihapus.',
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
    await context.read<WalletProvider>().deleteCategory(existing!.id!);
    if (!mounted) return;
    Navigator.of(context).pop();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Kategori "${existing.name}" dihapus.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final iconChoices = [
      'restaurant',
      'sports_esports',
      'directions_bike',
      'shopping_bag',
      'receipt_long',
      'local_cafe',
      'school',
      'medical_services',
      'home',
      'more_horiz',
    ];

    return Container(
      padding: EdgeInsets.fromLTRB(20, 14, 20, 24 + bottomInset),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: SingleChildScrollView(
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
            Row(
              children: [
                Expanded(
                  child: Text(
                    _isEditing ? 'Ubah Kategori & Anggaran' : 'Kategori Baru',
                    style: const TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                if (_isEditing)
                  IconButton(
                    tooltip: 'Hapus kategori',
                    onPressed: _deleteCategory,
                    icon: const Icon(
                      Icons.delete_outline_rounded,
                      color: AppColors.melebihiText,
                    ),
                  ),
                IconButton(
                  tooltip: 'Tutup form kategori',
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
            const SizedBox(height: 14),
            const Text(
              'Nama Kategori',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            TextField(
              controller: _nameController,
              onChanged: (_) {
                if (_nameError != null) setState(() => _nameError = null);
              },
              decoration: InputDecoration(
                hintText: 'Contoh: Makan & Minum',
                errorText: _nameError,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              'Anggaran ${AppFormatters.formatMonthYear(widget.year, widget.month)} (IDR, opsional)',
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            TextField(
              controller: _budgetController,
              keyboardType: TextInputType.number,
              onChanged: (_) {
                if (_budgetError != null) setState(() => _budgetError = null);
              },
              decoration: InputDecoration(
                prefixText: 'Rp ',
                hintText: 'Kosongkan untuk Tanpa anggaran',
                errorText: _budgetError,
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Warna Pastel',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 10,
              children: AppColors.categoryPalette.map((color) {
                final selected = color.toARGB32() == _selectedColor.toARGB32();
                return InkWell(
                  customBorder: const CircleBorder(),
                  onTap: () => setState(() => _selectedColor = color),
                  child: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: color,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: selected ? AppColors.charcoal : Colors.transparent,
                        width: 2.5,
                      ),
                    ),
                    child: selected
                        ? const Icon(
                            Icons.check_rounded,
                            size: 18,
                            color: AppColors.charcoal,
                          )
                        : null,
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 16),
            const Text(
              'Ikon Kategori',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: iconChoices.map((iconKey) {
                final selected = iconKey == _selectedIcon;
                return InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: () => setState(() => _selectedIcon = iconKey),
                  child: Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      color: selected
                          ? AppColors.lime
                          : AppColors.subtleSurface,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: selected
                            ? AppColors.charcoal
                            : AppColors.cardBorder,
                      ),
                    ),
                    child: Icon(
                      AppIcons.fromName(iconKey),
                      size: 21,
                      color: AppColors.charcoal,
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 22),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _save,
                child: Text(_isEditing ? 'Simpan Perubahan' : 'Simpan Kategori'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
