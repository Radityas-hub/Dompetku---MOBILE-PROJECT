import 'package:flutter/material.dart';

import '../logic/formatters.dart';
import '../models/category_model.dart';
import '../models/transaction_model.dart';
import '../theme/app_theme.dart';

class TransactionTile extends StatelessWidget {
  const TransactionTile({
    super.key,
    required this.transaction,
    required this.category,
    required this.onTap,
    this.showSourceBadge = true,
    this.showRelativeDate = false,
    this.horizontalPadding = 16,
  });

  final TransactionModel transaction;
  final CategoryModel? category;
  final VoidCallback onTap;
  final bool showSourceBadge;
  final bool showRelativeDate;
  final double horizontalPadding;

  @override
  Widget build(BuildContext context) {
    final categoryColor = category != null
        ? Color(category!.colorValue)
        : AppColors.pastelSlate;
    final categoryName = category?.name ?? 'Lainnya';
    final isIncome = transaction.type == TransactionType.income;
    final amountText = isIncome
        ? '+${AppFormatters.formatRupiah(transaction.amountInIdr)}'
        : '-${AppFormatters.formatRupiah(transaction.amountInIdr)}';

    final title = transaction.note.trim().isNotEmpty
        ? transaction.note.trim()
        : categoryName;

    final subtitle = showRelativeDate
        ? '$categoryName · ${AppFormatters.formatRelativeDayLabel(transaction.date)}'
        : (showSourceBadge
            ? '$categoryName · ${transaction.source.label}'
            : categoryName);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: horizontalPadding,
          vertical: 13,
        ),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final maxAmountWidth = constraints.maxWidth >= 260
                ? (constraints.maxWidth * 0.44).clamp(112.0, 168.0)
                : (constraints.maxWidth * 0.42).clamp(40.0, 112.0);

            return Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: AppColors.softTint(categoryColor),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(
                    AppIcons.fromName(category?.iconName ?? 'more_horiz'),
                    size: 21,
                    color: AppColors.iconOnPastel(categoryColor),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          height: 1.25,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 3),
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
                const SizedBox(width: 12),
                ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: maxAmountWidth),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerRight,
                        child: Text(
                          amountText,
                          maxLines: 1,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            height: 1.25,
                            color: isIncome
                                ? AppColors.amanText
                                : AppColors.textPrimary,
                          ),
                        ),
                      ),
                      if (transaction.isForeignCurrency) ...[
                        const SizedBox(height: 3),
                        Text(
                          '${AppFormatters.formatForeignAmount(transaction.originalAmount, transaction.currencyCode)} · kurs ${AppFormatters.formatRupiah(transaction.exchangeRateUsed)}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.right,
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w500,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
