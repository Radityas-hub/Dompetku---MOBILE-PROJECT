import '../models/detected_notification_model.dart';
import '../models/transaction_model.dart';

class NotificationParser {
  const NotificationParser._();

  static const List<String> _promoKeywords = [
    'promo',
    'cashback',
    'diskon',
    'menangkan',
    'voucher',
    'gratis',
    'undian',
    'hadiah',
    'penawaran',
    'klaim sekarang',
    'kupon',
  ];

  static const List<String> _incomeKeywords = [
    'diterima',
    'uang masuk',
    'transfer masuk',
    'dana masuk',
    'saldo masuk',
    'masuk sebesar',
    'top up berhasil',
    'mengirimkan anda',
    'telah menerima',
    'kredit',
    'gaji',
  ];

  static const List<String> _expenseKeywords = [
    'berhasil dibayar',
    'pembayaran',
    'transaksi berhasil',
    'bayar',
    'pembelian',
    'debit',
    'transfer ke',
    'transfer berhasil ke',
    'potong saldo',
    'keluar',
    'qris',
    'belanja',
  ];

  static final RegExp _rupiahRegex = RegExp(
    r'(?:rp\.?|idr)\s*([0-9]{1,3}(?:[.,][0-9]{3})+|[0-9]+)(?:[.,]([0-9]{2}))?(?!\d)',
    caseSensitive: false,
  );

  static bool isPromotional(String text) {
    final lower = text.toLowerCase();
    for (final keyword in _promoKeywords) {
      if (lower.contains(keyword)) {
        return true;
      }
    }
    return false;
  }

  static DetectedNotificationModel? parseNotification({
    required String appName,
    required String title,
    required String body,
    DateTime? receivedAt,
  }) {
    final combined = '$title $body'.trim();
    if (combined.isEmpty || isPromotional(combined)) {
      return null;
    }

    final amount = extractAmountIdr(combined);
    if (amount == null || amount <= 0) {
      return null;
    }

    final type = detectTransactionType(combined);
    final merchant = extractMerchant(title: title, body: body, fallback: appName);

    return DetectedNotificationModel(
      appName: appName,
      title: title,
      rawMessage: body,
      detectedAmount: amount,
      currencyCode: 'IDR',
      detectedType: type,
      suggestedMerchant: merchant,
      receivedAt: receivedAt ?? DateTime.now(),
      isReviewed: false,
    );
  }

  static double? extractAmountIdr(String text) {
    final match = _rupiahRegex.firstMatch(text);
    if (match == null) {
      return null;
    }

    final integerPart = match.group(1)?.replaceAll(RegExp(r'[.,]'), '');
    if (integerPart == null || integerPart.isEmpty) {
      return null;
    }
    return double.tryParse(integerPart);
  }

  static TransactionType detectTransactionType(String text) {
    final lower = text.toLowerCase();
    for (final keyword in _incomeKeywords) {
      if (lower.contains(keyword)) {
        return TransactionType.income;
      }
    }
    for (final keyword in _expenseKeywords) {
      if (lower.contains(keyword)) {
        return TransactionType.expense;
      }
    }
    return TransactionType.expense;
  }

  static String extractMerchant({
    required String title,
    required String body,
    required String fallback,
  }) {
    final patterns = [
      RegExp(
        r'(?:di|ke|dari|merchant|penerima)\s+([A-Za-z0-9][A-Za-z0-9 &.\-]{1,36}?)(?=\s+(?:sebesar|senilai|berhasil|pada|tanggal|rp|idr)|[.,!\n]|$)',
        caseSensitive: false,
      ),
    ];

    for (final pattern in patterns) {
      final match = pattern.firstMatch(body);
      final candidate = match?.group(1)?.trim();
      if (candidate != null && candidate.length >= 2) {
        return candidate;
      }
    }

    final cleanedTitle = title.trim();
    if (cleanedTitle.isNotEmpty) {
      return cleanedTitle;
    }
    return fallback;
  }
}
