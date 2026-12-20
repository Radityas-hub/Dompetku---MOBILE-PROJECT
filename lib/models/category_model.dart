import 'transaction_model.dart';

class CategoryModel {
  final int? id;
  final String name;
  final TransactionType type;
  final String iconName;
  final int colorValue;
  final double? defaultMonthlyBudget;

  const CategoryModel({
    this.id,
    required this.name,
    required this.type,
    required this.iconName,
    required this.colorValue,
    this.defaultMonthlyBudget,
  });

  CategoryModel copyWith({
    int? id,
    String? name,
    TransactionType? type,
    String? iconName,
    int? colorValue,
    double? defaultMonthlyBudget,
    bool clearDefaultBudget = false,
  }) {
    return CategoryModel(
      id: id ?? this.id,
      name: name ?? this.name,
      type: type ?? this.type,
      iconName: iconName ?? this.iconName,
      colorValue: colorValue ?? this.colorValue,
      defaultMonthlyBudget: clearDefaultBudget
          ? null
          : (defaultMonthlyBudget ?? this.defaultMonthlyBudget),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'name': name,
      'type': type.dbValue,
      'icon_name': iconName,
      'color_value': colorValue,
      'default_monthly_budget': defaultMonthlyBudget,
    };
  }

  factory CategoryModel.fromMap(Map<String, dynamic> map) {
    final rawBudget = map['default_monthly_budget'];
    return CategoryModel(
      id: map['id'] as int?,
      name: map['name'] as String? ?? 'Lainnya',
      type: TransactionType.fromString(map['type'] as String? ?? 'expense'),
      iconName: map['icon_name'] as String? ?? 'more_horiz',
      colorValue: (map['color_value'] as num?)?.toInt() ?? 0xFFD9DCE2,
      defaultMonthlyBudget: rawBudget == null ? null : (rawBudget as num).toDouble(),
    );
  }

  Map<String, dynamic> toJson() => toMap();

  factory CategoryModel.fromJson(Map<String, dynamic> json) =>
      CategoryModel.fromMap(json);
}
