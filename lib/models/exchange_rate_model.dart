class ExchangeRateModel {
  final String currencyCode;
  final double rateToIdr;
  final DateTime lastUpdated;
  final bool isOfflineFallback;

  const ExchangeRateModel({
    required this.currencyCode,
    required this.rateToIdr,
    required this.lastUpdated,
    this.isOfflineFallback = false,
  });

  ExchangeRateModel copyWith({
    String? currencyCode,
    double? rateToIdr,
    DateTime? lastUpdated,
    bool? isOfflineFallback,
  }) {
    return ExchangeRateModel(
      currencyCode: currencyCode ?? this.currencyCode,
      rateToIdr: rateToIdr ?? this.rateToIdr,
      lastUpdated: lastUpdated ?? this.lastUpdated,
      isOfflineFallback: isOfflineFallback ?? this.isOfflineFallback,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'currency_code': currencyCode.toUpperCase(),
      'rate_to_idr': rateToIdr,
      'last_updated': lastUpdated.toIso8601String(),
    };
  }

  factory ExchangeRateModel.fromMap(
    Map<String, dynamic> map, {
    bool isOfflineFallback = false,
  }) {
    return ExchangeRateModel(
      currencyCode: (map['currency_code'] as String).toUpperCase(),
      rateToIdr: (map['rate_to_idr'] as num).toDouble(),
      lastUpdated: DateTime.parse(map['last_updated'] as String),
      isOfflineFallback: isOfflineFallback,
    );
  }

  Map<String, dynamic> toJson() => {
        ...toMap(),
        'is_offline_fallback': isOfflineFallback,
      };

  factory ExchangeRateModel.fromJson(Map<String, dynamic> json) {
    return ExchangeRateModel.fromMap(
      json,
      isOfflineFallback: json['is_offline_fallback'] as bool? ?? false,
    );
  }
}
