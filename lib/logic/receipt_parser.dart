class ReceiptParseResult {
  final double? amount;
  final String currencyCode;
  final DateTime? date;
  final String? merchantName;
  final List<double> candidateAmounts;

  const ReceiptParseResult({
    this.amount,
    this.currencyCode = 'IDR',
    this.date,
    this.merchantName,
    this.candidateAmounts = const [],
  });
}

class ReceiptParser {
  const ReceiptParser._();

  static const Map<String, int> _monthMap = {
    'jan': 1,
    'januari': 1,
    'feb': 2,
    'februari': 2,
    'mar': 3,
    'maret': 3,
    'apr': 4,
    'april': 4,
    'mei': 5,
    'may': 5,
    'jun': 6,
    'juni': 6,
    'jul': 7,
    'juli': 7,
    'agu': 8,
    'ags': 8,
    'aug': 8,
    'agustus': 8,
    'sep': 9,
    'september': 9,
    'okt': 10,
    'oct': 10,
    'oktober': 10,
    'nov': 11,
    'november': 11,
    'des': 12,
    'dec': 12,
    'desember': 12,
  };

  static final RegExp _numericToken = RegExp(
    r'(?:rp\.?|idr|usd|sgd|eur|jpy|\$)?\s*([0-9]{1,3}(?:[.,][0-9]{3})+(?:[.,][0-9]{2})?|[0-9]+(?:[.,][0-9]{2})?)',
    caseSensitive: false,
  );

  static ReceiptParseResult parseText(String ocrText) {
    final lines = ocrText
        .split(RegExp(r'\r?\n'))
        .map((line) => line.trim())
        .where((line) => line.isNotEmpty)
        .toList();

    if (lines.isEmpty) {
      return const ReceiptParseResult();
    }

    final currencyCode = _detectCurrency(ocrText);
    final candidates = <double>[];
    double? grandTotal;
    double? totalCandidate;
    double? subtotalCandidate;
    double? currencyPrefixedCandidate;

    for (final line in lines) {
      final upper = line.toUpperCase();
      final amountsOnLine = _extractAmountsFromLine(line, currencyCode);
      if (amountsOnLine.isEmpty) continue;

      final lineMax = amountsOnLine.reduce((a, b) => a > b ? a : b);
      candidates.addAll(amountsOnLine);

      if (upper.contains('GRAND TOTAL') ||
          upper.contains('TOTAL BAYAR') ||
          upper.contains('TOTAL TAGIHAN') ||
          upper.contains('AMOUNT DUE')) {
        grandTotal = lineMax;
      } else if (upper.contains('SUBTOTAL') || upper.contains('SUB TOTAL')) {
        subtotalCandidate = lineMax;
      } else if (upper.contains('TOTAL')) {
        totalCandidate = lineMax;
      } else if (upper.contains('RP') ||
          upper.contains('IDR') ||
          upper.contains('USD') ||
          upper.contains('\$')) {
        if (currencyPrefixedCandidate == null || lineMax > currencyPrefixedCandidate) {
          currencyPrefixedCandidate = lineMax;
        }
      }
    }

    final selectedAmount = grandTotal ??
        totalCandidate ??
        subtotalCandidate ??
        currencyPrefixedCandidate ??
        (candidates.isNotEmpty
            ? candidates.reduce((a, b) => a > b ? a : b)
            : null);

    return ReceiptParseResult(
      amount: selectedAmount,
      currencyCode: currencyCode,
      date: extractDate(ocrText),
      merchantName: _extractMerchant(lines),
      candidateAmounts: candidates.toSet().toList()..sort((a, b) => b.compareTo(a)),
    );
  }

  static DateTime? extractDate(String text) {
    final isoMatch = RegExp(r'\b(20\d{2})[-/](\d{1,2})[-/](\d{1,2})\b').firstMatch(text);
    if (isoMatch != null) {
      return _safeDate(
        int.parse(isoMatch.group(1)!),
        int.parse(isoMatch.group(2)!),
        int.parse(isoMatch.group(3)!),
      );
    }

    final dmyMatch = RegExp(r'\b(\d{1,2})[-/](\d{1,2})[-/](20\d{2})\b').firstMatch(text);
    if (dmyMatch != null) {
      return _safeDate(
        int.parse(dmyMatch.group(3)!),
        int.parse(dmyMatch.group(2)!),
        int.parse(dmyMatch.group(1)!),
      );
    }

    final textMonthMatch = RegExp(
      r'\b(\d{1,2})\s+([A-Za-z]{3,10})\s+(20\d{2})\b',
      caseSensitive: false,
    ).firstMatch(text);
    if (textMonthMatch != null) {
      final month = _monthMap[textMonthMatch.group(2)!.toLowerCase()];
      if (month != null) {
        return _safeDate(
          int.parse(textMonthMatch.group(3)!),
          month,
          int.parse(textMonthMatch.group(1)!),
        );
      }
    }

    return null;
  }

  static String _detectCurrency(String text) {
    final upper = text.toUpperCase();
    if (upper.contains('USD') || upper.contains('US\$')) return 'USD';
    if (upper.contains('SGD') || upper.contains('S\$')) return 'SGD';
    if (upper.contains('EUR') || upper.contains('€')) return 'EUR';
    if (upper.contains('JPY') || upper.contains('¥')) return 'JPY';
    if (upper.contains('\$') && !upper.contains('RP')) return 'USD';
    return 'IDR';
  }

  static List<double> _extractAmountsFromLine(String line, String currencyCode) {
    final matches = _numericToken.allMatches(line);
    final results = <double>[];

    for (final match in matches) {
      final raw = match.group(1);
      if (raw == null) continue;
      final parsed = _parseNumber(raw, isForeignDecimal: currencyCode != 'IDR');
      if (parsed != null && parsed > 0) {
        if (currencyCode == 'IDR' && parsed < 500) continue;
        results.add(parsed);
      }
    }
    return results;
  }

  static double? _parseNumber(String raw, {required bool isForeignDecimal}) {
    if (isForeignDecimal && RegExp(r'^\d+\.\d{2}$').hasMatch(raw)) {
      return double.tryParse(raw);
    }

    // Strip trailing ,00 or .00 decimals on Indonesian amounts like 45.000,00.
    var cleaned = raw;
    if (RegExp(r'^[0-9]{1,3}(\.[0-9]{3})+,[0-9]{2}$').hasMatch(cleaned)) {
      cleaned = cleaned.split(',').first.replaceAll('.', '');
      return double.tryParse(cleaned);
    }
    if (RegExp(r'^[0-9]{1,3}(,[0-9]{3})+\.[0-9]{2}$').hasMatch(cleaned)) {
      cleaned = cleaned.replaceAll(',', '');
      return double.tryParse(cleaned);
    }
    if (RegExp(r'^[0-9]{1,3}([.,][0-9]{3})+$').hasMatch(cleaned)) {
      cleaned = cleaned.replaceAll(RegExp(r'[.,]'), '');
      return double.tryParse(cleaned);
    }

    return double.tryParse(cleaned.replaceAll(',', '.'));
  }

  static String? _extractMerchant(List<String> lines) {
    for (final line in lines.take(4)) {
      final hasLetters = RegExp(r'[A-Za-z]{3,}').hasMatch(line);
      final looksLikeMeta = RegExp(
        r'(tanggal|date|kasir|no\.|nota|struk|jl\.|jalan|telp|npwp)',
        caseSensitive: false,
      ).hasMatch(line);
      if (hasLetters && !looksLikeMeta) {
        return line.length > 36 ? line.substring(0, 36).trim() : line;
      }
    }
    return null;
  }

  static DateTime? _safeDate(int year, int month, int day) {
    if (month < 1 || month > 12 || day < 1 || day > 31) return null;
    final date = DateTime(year, month, day);
    if (date.year != year || date.month != month || date.day != day) return null;
    return date;
  }
}
