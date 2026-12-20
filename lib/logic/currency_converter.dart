import '../models/exchange_rate_model.dart';

class ConversionResult {
  final double originalAmount;
  final String currencyCode;
  final double exchangeRateUsed;
  final double amountInIdr;
  final DateTime rateDate;
  final bool isOfflineFallback;

  const ConversionResult({
    required this.originalAmount,
    required this.currencyCode,
    required this.exchangeRateUsed,
    required this.amountInIdr,
    required this.rateDate,
    required this.isOfflineFallback,
  });
}

class CurrencyConverter {
  const CurrencyConverter._();

  static const List<String> supportedCurrencies = [
    'IDR',
    'USD',
    'SGD',
    'EUR',
    'JPY',
  ];

  static const List<String> foreignCurrencies = [
    'USD',
    'SGD',
    'EUR',
    'JPY',
  ];

  // Fallback used only before any live API fetch or local cache exists.
  static const Map<String, double> defaultFallbackRatesToIdr = {
    'IDR': 1.0,
    'USD': 16000.0,
    'SGD': 11900.0,
    'EUR': 16850.0,
    'JPY': 104.0,
  };

  static Map<String, ExchangeRateModel> defaultRateModels(DateTime timestamp) {
    return {
      for (final entry in defaultFallbackRatesToIdr.entries)
        entry.key: ExchangeRateModel(
          currencyCode: entry.key,
          rateToIdr: entry.value,
          lastUpdated: timestamp,
          isOfflineFallback: true,
        ),
    };
  }

  /// Parses Frankfurter `/v1/latest?base=USD&symbols=IDR,SGD,EUR,JPY` into rate-to-IDR models.
  static Map<String, ExchangeRateModel> parseFrankfurterResponse(
    Map<String, dynamic> json,
  ) {
    final base = (json['base'] as String? ?? 'USD').toUpperCase();
    final rawDate = json['date'] as String?;
    final parsedDate =
        rawDate != null ? DateTime.tryParse(rawDate) ?? DateTime.now() : DateTime.now();
    final rawRates = json['rates'] as Map<String, dynamic>? ?? const {};

    final result = <String, ExchangeRateModel>{
      'IDR': ExchangeRateModel(
        currencyCode: 'IDR',
        rateToIdr: 1.0,
        lastUpdated: parsedDate,
        isOfflineFallback: false,
      ),
    };

    if (base == 'IDR') {
      for (final entry in rawRates.entries) {
        final code = entry.key.toUpperCase();
        final ratePerIdr = (entry.value as num).toDouble();
        if (ratePerIdr > 0) {
          result[code] = ExchangeRateModel(
            currencyCode: code,
            rateToIdr: 1.0 / ratePerIdr,
            lastUpdated: parsedDate,
            isOfflineFallback: false,
          );
        }
      }
      return result;
    }

    final baseToIdr = (rawRates['IDR'] as num?)?.toDouble();
    if (baseToIdr == null || baseToIdr <= 0) {
      throw const FormatException('Respons kurs tidak memiliki nilai IDR yang valid.');
    }

    result[base] = ExchangeRateModel(
      currencyCode: base,
      rateToIdr: baseToIdr,
      lastUpdated: parsedDate,
      isOfflineFallback: false,
    );

    for (final entry in rawRates.entries) {
      final code = entry.key.toUpperCase();
      if (code == 'IDR') continue;
      final baseToCurrency = (entry.value as num).toDouble();
      if (baseToCurrency > 0) {
        result[code] = ExchangeRateModel(
          currencyCode: code,
          rateToIdr: baseToIdr / baseToCurrency,
          lastUpdated: parsedDate,
          isOfflineFallback: false,
        );
      }
    }

    return result;
  }

  static ConversionResult convertToIdr({
    required double amount,
    required String currencyCode,
    required Map<String, ExchangeRateModel> rates,
    bool isOffline = false,
    DateTime? fallbackDate,
  }) {
    final normalizedCode = currencyCode.toUpperCase();
    final now = fallbackDate ?? DateTime.now();

    if (normalizedCode == 'IDR') {
      return ConversionResult(
        originalAmount: amount,
        currencyCode: 'IDR',
        exchangeRateUsed: 1.0,
        amountInIdr: amount,
        rateDate: now,
        isOfflineFallback: false,
      );
    }

    final cachedModel = rates[normalizedCode];
    if (cachedModel != null && cachedModel.rateToIdr > 0) {
      final converted = (amount * cachedModel.rateToIdr).roundToDouble();
      return ConversionResult(
        originalAmount: amount,
        currencyCode: normalizedCode,
        exchangeRateUsed: cachedModel.rateToIdr,
        amountInIdr: converted,
        rateDate: cachedModel.lastUpdated,
        isOfflineFallback: isOffline || cachedModel.isOfflineFallback,
      );
    }

    final fallbackRate = defaultFallbackRatesToIdr[normalizedCode] ?? 1.0;
    return ConversionResult(
      originalAmount: amount,
      currencyCode: normalizedCode,
      exchangeRateUsed: fallbackRate,
      amountInIdr: (amount * fallbackRate).roundToDouble(),
      rateDate: now,
      isOfflineFallback: true,
    );
  }

  static double convertBetween({
    required double amount,
    required String fromCurrency,
    required String toCurrency,
    required Map<String, ExchangeRateModel> rates,
  }) {
    final fromCode = fromCurrency.toUpperCase();
    final toCode = toCurrency.toUpperCase();
    if (fromCode == toCode) return amount;

    final fromRate = _rateToIdr(fromCode, rates);
    final toRate = _rateToIdr(toCode, rates);
    if (toRate <= 0) return 0.0;

    final inIdr = amount * fromRate;
    return inIdr / toRate;
  }

  static double _rateToIdr(String code, Map<String, ExchangeRateModel> rates) {
    if (code == 'IDR') return 1.0;
    return rates[code]?.rateToIdr ?? defaultFallbackRatesToIdr[code] ?? 1.0;
  }
}
