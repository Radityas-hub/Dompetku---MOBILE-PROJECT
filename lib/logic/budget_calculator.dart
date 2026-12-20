const double hampirHabisThreshold = 0.80;
const double melebihiThreshold = 1.00;

enum BudgetStatus {
  aman,
  hampirHabis,
  melebihi;

  String get label {
    switch (this) {
      case BudgetStatus.aman:
        return 'Aman';
      case BudgetStatus.hampirHabis:
        return 'Hampir Habis';
      case BudgetStatus.melebihi:
        return 'Melebihi';
    }
  }
}

class BudgetImpactPreview {
  final double currentSpent;
  final double projectedSpent;
  final double budgetLimit;
  final double beforeRatio;
  final double afterRatio;
  final BudgetStatus beforeStatus;
  final BudgetStatus afterStatus;

  const BudgetImpactPreview({
    required this.currentSpent,
    required this.projectedSpent,
    required this.budgetLimit,
    required this.beforeRatio,
    required this.afterRatio,
    required this.beforeStatus,
    required this.afterStatus,
  });

  int get beforePercent => (beforeRatio * 100).round();
  int get afterPercent => (afterRatio * 100).round();
}

class BudgetCalculator {
  const BudgetCalculator._();

  static BudgetStatus? calculateBudgetStatus({
    required double spent,
    required double? budgetLimit,
  }) {
    if (budgetLimit == null || budgetLimit <= 0) {
      return null;
    }

    final ratio = spent / budgetLimit;
    if (ratio >= melebihiThreshold) {
      return BudgetStatus.melebihi;
    }
    if (ratio >= hampirHabisThreshold) {
      return BudgetStatus.hampirHabis;
    }
    return BudgetStatus.aman;
  }

  static double calculateUsageRatio({
    required double spent,
    required double? budgetLimit,
  }) {
    if (budgetLimit == null || budgetLimit <= 0) {
      return 0.0;
    }
    return spent / budgetLimit;
  }

  static double calculateSafeToSpendDaily({
    required double totalBudget,
    required double totalSpent,
    required int remainingDaysInMonth,
  }) {
    if (remainingDaysInMonth <= 0) {
      return 0.0;
    }
    final remainingBudget = totalBudget - totalSpent;
    if (remainingBudget <= 0) {
      return 0.0;
    }
    return remainingBudget / remainingDaysInMonth;
  }

  static int remainingDaysInMonth(DateTime referenceDate) {
    final daysInMonth = DateTime(referenceDate.year, referenceDate.month + 1, 0).day;
    final remaining = daysInMonth - referenceDate.day;
    return remaining < 1 ? 1 : remaining;
  }

  static BudgetImpactPreview? calculateBudgetImpact({
    required double currentSpent,
    required double additionalAmount,
    required double? budgetLimit,
  }) {
    if (budgetLimit == null || budgetLimit <= 0 || additionalAmount <= 0) {
      return null;
    }

    final projectedSpent = currentSpent + additionalAmount;
    final beforeRatio = currentSpent / budgetLimit;
    final afterRatio = projectedSpent / budgetLimit;
    final beforeStatus = calculateBudgetStatus(
      spent: currentSpent,
      budgetLimit: budgetLimit,
    )!;
    final afterStatus = calculateBudgetStatus(
      spent: projectedSpent,
      budgetLimit: budgetLimit,
    )!;

    return BudgetImpactPreview(
      currentSpent: currentSpent,
      projectedSpent: projectedSpent,
      budgetLimit: budgetLimit,
      beforeRatio: beforeRatio,
      afterRatio: afterRatio,
      beforeStatus: beforeStatus,
      afterStatus: afterStatus,
    );
  }

  static double? calculateMonthOverMonthDelta({
    required double currentAmount,
    required double previousAmount,
  }) {
    if (previousAmount <= 0) {
      return null;
    }
    return ((currentAmount - previousAmount) / previousAmount) * 100.0;
  }
}
