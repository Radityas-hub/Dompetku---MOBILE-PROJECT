import 'package:flutter/foundation.dart';

import '../logic/currency_converter.dart';
import '../models/exchange_rate_model.dart';
import '../services/exchange_rate_service.dart';

class ExchangeRateProvider extends ChangeNotifier {
  ExchangeRateProvider({ExchangeRateService? service})
      : _service = service ?? ExchangeRateService();

  final ExchangeRateService _service;

  Map<String, ExchangeRateModel> _rates =
      CurrencyConverter.defaultRateModels(DateTime.now());
  bool _isLoading = false;
  bool _isOffline = true;
  DateTime _lastUpdated = DateTime.now();
  String? _statusMessage;
  bool _initialized = false;

  Map<String, ExchangeRateModel> get rates => Map.unmodifiable(_rates);
  bool get isLoading => _isLoading;
  bool get isOffline => _isOffline;
  DateTime get lastUpdated => _lastUpdated;
  String? get statusMessage => _statusMessage;
  bool get isInitialized => _initialized;

  double rateToIdrFor(String currencyCode) {
    final code = currencyCode.toUpperCase();
    if (code == 'IDR') return 1.0;
    return _rates[code]?.rateToIdr ??
        CurrencyConverter.defaultFallbackRatesToIdr[code] ??
        1.0;
  }

  Future<void> initialize({bool awaitNetwork = true}) async {
    if (_initialized) return;
    _initialized = true;

    // Load local cache immediately so UI has values before network responds.
    final cached = await _service.loadCachedOrDefaultRates();
    _rates = cached.rates;
    _isOffline = cached.isOffline;
    _lastUpdated = cached.lastUpdated;
    notifyListeners();

    if (awaitNetwork) {
      await refreshRates();
    } else {
      refreshRates();
    }
  }

  Future<void> refreshRates() async {
    _isLoading = true;
    _statusMessage = null;
    notifyListeners();

    try {
      final result = await _service.fetchLatestRates();
      _rates = result.rates;
      _isOffline = result.isOffline;
      _lastUpdated = result.lastUpdated;
      _statusMessage = result.warningMessage;
    } catch (_) {
      _isOffline = true;
      _statusMessage = 'Gagal memuat kurs terbaru. Menggunakan kurs tersimpan.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  ConversionResult convertToIdr({
    required double amount,
    required String currencyCode,
  }) {
    return CurrencyConverter.convertToIdr(
      amount: amount,
      currencyCode: currencyCode,
      rates: _rates,
      isOffline: _isOffline,
      fallbackDate: _lastUpdated,
    );
  }

  double convertBetween({
    required double amount,
    required String fromCurrency,
    required String toCurrency,
  }) {
    return CurrencyConverter.convertBetween(
      amount: amount,
      fromCurrency: fromCurrency,
      toCurrency: toCurrency,
      rates: _rates,
    );
  }
}
