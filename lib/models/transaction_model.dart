enum TransactionType {
  expense,
  income;

  String get dbValue => name;

  String get label => this == TransactionType.expense ? 'Pengeluaran' : 'Pemasukan';

  static TransactionType fromString(String value) {
    return value == 'income' ? TransactionType.income : TransactionType.expense;
  }
}

enum TransactionSource {
  manual,
  receipt,
  notification;

  String get dbValue => name;

  String get label {
    switch (this) {
      case TransactionSource.manual:
        return 'Manual';
      case TransactionSource.receipt:
        return 'Struk';
      case TransactionSource.notification:
        return 'Notif';
    }
  }

  static TransactionSource fromString(String value) {
    switch (value) {
      case 'receipt':
        return TransactionSource.receipt;
      case 'notification':
        return TransactionSource.notification;
      default:
        return TransactionSource.manual;
    }
  }
}

class TransactionModel {
  final int? id;
  final TransactionType type;
  final int categoryId;
  final double originalAmount;
  final String currencyCode;
  final double exchangeRateUsed;
  final double amountInIdr;
  final DateTime date;
  final String note;
  final TransactionSource source;

  const TransactionModel({
    this.id,
    required this.type,
    required this.categoryId,
    required this.originalAmount,
    required this.currencyCode,
    required this.exchangeRateUsed,
    required this.amountInIdr,
    required this.date,
    required this.note,
    this.source = TransactionSource.manual,
  });

  bool get isForeignCurrency => currencyCode.toUpperCase() != 'IDR';

  TransactionModel copyWith({
    int? id,
    TransactionType? type,
    int? categoryId,
    double? originalAmount,
    String? currencyCode,
    double? exchangeRateUsed,
    double? amountInIdr,
    DateTime? date,
    String? note,
    TransactionSource? source,
  }) {
    return TransactionModel(
      id: id ?? this.id,
      type: type ?? this.type,
      categoryId: categoryId ?? this.categoryId,
      originalAmount: originalAmount ?? this.originalAmount,
      currencyCode: currencyCode ?? this.currencyCode,
      exchangeRateUsed: exchangeRateUsed ?? this.exchangeRateUsed,
      amountInIdr: amountInIdr ?? this.amountInIdr,
      date: date ?? this.date,
      note: note ?? this.note,
      source: source ?? this.source,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'type': type.dbValue,
      'category_id': categoryId,
      'original_amount': originalAmount,
      'currency_code': currencyCode.toUpperCase(),
      'exchange_rate_used': exchangeRateUsed,
      'amount_in_idr': amountInIdr,
      'date': date.toIso8601String(),
      'note': note,
      'source': source.dbValue,
    };
  }

  factory TransactionModel.fromMap(Map<String, dynamic> map) {
    return TransactionModel(
      id: map['id'] as int?,
      type: TransactionType.fromString(map['type'] as String? ?? 'expense'),
      categoryId: (map['category_id'] as num).toInt(),
      originalAmount: (map['original_amount'] as num).toDouble(),
      currencyCode: (map['currency_code'] as String? ?? 'IDR').toUpperCase(),
      exchangeRateUsed: (map['exchange_rate_used'] as num?)?.toDouble() ?? 1.0,
      amountInIdr: (map['amount_in_idr'] as num).toDouble(),
      date: DateTime.parse(map['date'] as String),
      note: map['note'] as String? ?? '',
      source: TransactionSource.fromString(map['source'] as String? ?? 'manual'),
    );
  }

  Map<String, dynamic> toJson() => toMap();

  factory TransactionModel.fromJson(Map<String, dynamic> json) =>
      TransactionModel.fromMap(json);
}
