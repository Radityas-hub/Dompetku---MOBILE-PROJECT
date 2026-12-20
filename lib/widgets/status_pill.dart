import 'package:flutter/material.dart';

import '../logic/budget_calculator.dart';
import '../logic/formatters.dart';
import '../theme/app_theme.dart';

class StatusPill extends StatelessWidget {
  const StatusPill({
    super.key,
    required this.status,
    this.compact = false,
  });

  final BudgetStatus status;
  final bool compact;

  static Color backgroundFor(BudgetStatus status) {
    switch (status) {
      case BudgetStatus.aman:
        return AppColors.amanBg;
      case BudgetStatus.hampirHabis:
        return AppColors.hampirBg;
      case BudgetStatus.melebihi:
        return AppColors.melebihiBg;
    }
  }

  static Color foregroundFor(BudgetStatus status) {
    switch (status) {
      case BudgetStatus.aman:
        return AppColors.amanText;
      case BudgetStatus.hampirHabis:
        return AppColors.hampirText;
      case BudgetStatus.melebihi:
        return AppColors.melebihiText;
    }
  }

  static Color barColorFor(BudgetStatus status) {
    switch (status) {
      case BudgetStatus.aman:
        return AppColors.amanBar;
      case BudgetStatus.hampirHabis:
        return AppColors.hampirBar;
      case BudgetStatus.melebihi:
        return AppColors.melebihiBar;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 8 : 10,
        vertical: compact ? 3 : 4,
      ),
      decoration: BoxDecoration(
        color: backgroundFor(status),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        status.label,
        style: TextStyle(
          color: foregroundFor(status),
          fontSize: compact ? 11.5 : 12,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class RateStatusBadge extends StatelessWidget {
  const RateStatusBadge({
    super.key,
    required this.isOffline,
    required this.lastUpdated,
    this.prefix = 'Kurs',
  });

  final bool isOffline;
  final DateTime lastUpdated;
  final String? prefix;

  @override
  Widget build(BuildContext context) {
    final bg = isOffline ? AppColors.hampirBg : AppColors.amanBg;
    final fg = isOffline ? AppColors.hampirText : AppColors.amanText;
    final dotColor = isOffline ? AppColors.hampirBar : AppColors.amanBar;
    final dateText = AppFormatters.formatShortDate(lastUpdated);
    final label = isOffline
        ? (prefix != null ? 'Offline · $prefix $dateText' : 'Offline · $dateText')
        : (prefix != null ? 'Online · $prefix $dateText' : 'Online · $dateText');

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              color: dotColor,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: fg,
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class DompetkuBrandMark extends StatelessWidget {
  const DompetkuBrandMark({super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 24,
          height: 24,
          decoration: BoxDecoration(
            color: AppColors.lime,
            borderRadius: BorderRadius.circular(8),
          ),
          child: const Icon(
            Icons.account_balance_wallet_outlined,
            size: 15,
            color: AppColors.charcoal,
          ),
        ),
        const SizedBox(width: 8),
        const Text(
          'Dompetku',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
      ],
    );
  }
}
