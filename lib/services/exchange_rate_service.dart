import 'dart:convert';

import 'package:http/http.dart' as http;

import '../logic/currency_converter.dart';
import '../models/exchange_rate_model.dart';
import 'database_service.dart';

class ExchangeRateFetchResult {
  final Map<String, ExchangeRateModel> rates;
  final bool isOffline;
  final DateTime lastUpdated;
  final String? warningMessage;

  const ExchangeRateFetchResult({
    required this.rates,
    required this.isOffline,
    required this.lastUpdated,
    this.warningMessage,
  });
}

class ExchangeRateService {
  ExchangeRateService({
    http.Client? httpClient,
    DatabaseService? databaseService,
  })  : _httpClient = httpClient ?? http.Client(),
        _databaseService = databaseService ?? DatabaseService.instance;

  static final Uri frankfurterEndpoint = Uri.parse(
    'https://api.frankfurter.dev/v1/latest?base=USD&symbols=IDR,SGD,EUR,JPY',
  );

  final http.Client _httpClient;
  final DatabaseService _databaseService;

  Future<ExchangeRateFetchResult> fetchLatestRates() async {
    try {
      final response = await _httpClient
          .get(frankfurterEndpoint)
          .timeout(const Duration(seconds: 10));

      if (response.statusCode != 200) {
        throw Exception('HTTP ${response.statusCode}');
      }

      final decoded = jsonDecode(response.body) as Map<String, dynamic>;
      final parsedRates = CurrencyConverter.parseFrankfurterResponse(decoded);
      await _databaseService.saveExchangeRates(parsedRates);

      final latestDate = _resolveLatestDate(parsedRates);
      return ExchangeRateFetchResult(
        rates: parsedRates,
        isOffline: false,
        lastUpdated: latestDate,
      );
    } catch (_) {
      return loadCachedOrDefaultRates(
        warningMessage: 'Gagal terhubung ke Frankfurter API. Menggunakan kurs tersimpan.',
      );
    }
  }

  Future<ExchangeRateFetchResult> loadCachedOrDefaultRates({
    String? warningMessage,
  }) async {
    final cached = await _databaseService.getExchangeRates(markOffline: true);
    if (cached.isNotEmpty) {
      return ExchangeRateFetchResult(
        rates: cached,
        isOffline: true,
        lastUpdated: _resolveLatestDate(cached),
        warningMessage: warningMessage,
      );
    }

    final now = DateTime.now();
    final defaults = CurrencyConverter.defaultRateModels(now);
    await _databaseService.saveExchangeRates(defaults);
    return ExchangeRateFetchResult(
      rates: defaults,
      isOffline: true,
      lastUpdated: now,
      warningMessage: warningMessage,
    );
  }

  DateTime _resolveLatestDate(Map<String, ExchangeRateModel> rates) {
    final usd = rates['USD'];
    if (usd != null) return usd.lastUpdated;
    if (rates.isNotEmpty) return rates.values.first.lastUpdated;
    return DateTime.now();
  }
}
