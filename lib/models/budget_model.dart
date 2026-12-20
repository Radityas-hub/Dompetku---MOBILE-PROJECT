class BudgetModel {
  final int? id;
  final int categoryId;
  final int year;
  final int month;
  final double limitAmount;

  const BudgetModel({
    this.id,
    required this.categoryId,
    required this.year,
    required this.month,
    required this.limitAmount,
  });

  BudgetModel copyWith({
    int? id,
    int? categoryId,
    int? year,
    int? month,
    double? limitAmount,
  }) {
    return BudgetModel(
      id: id ?? this.id,
      categoryId: categoryId ?? this.categoryId,
      year: year ?? this.year,
      month: month ?? this.month,
      limitAmount: limitAmount ?? this.limitAmount,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'category_id': categoryId,
      'year': year,
      'month': month,
      'limit_amount': limitAmount,
    };
  }

  factory BudgetModel.fromMap(Map<String, dynamic> map) {
    return BudgetModel(
      id: map['id'] as int?,
      categoryId: (map['category_id'] as num).toInt(),
      year: (map['year'] as num).toInt(),
      month: (map['month'] as num).toInt(),
      limitAmount: (map['limit_amount'] as num).toDouble(),
    );
  }

  Map<String, dynamic> toJson() => toMap();

  factory BudgetModel.fromJson(Map<String, dynamic> json) =>
      BudgetModel.fromMap(json);
}
