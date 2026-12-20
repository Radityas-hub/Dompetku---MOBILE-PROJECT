import '../models/category_model.dart';
import '../models/transaction_model.dart';

class CsvExporter {
  const CsvExporter._();

  static const String utf8Bom = '\uFEFF';

  static const String header =
      'Tanggal,Tipe,Kategori,NominalAsli,MataUang,Kurs,NominalIDR,Sumber,Catatan';

  static String withUtf8Bom(String csvContent) {
    if (csvContent.startsWith(utf8Bom)) return csvContent;
    return '$utf8Bom$csvContent';
  }

  static String buildFileName({
    String labelSlug = 'semua',
    DateTime? now,
    bool includeDateStamp = true,
  }) {
    final cleanedSlug = labelSlug
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
        .replaceAll(RegExp(r'^_+|_+$'), '');
    final safeSlug = cleanedSlug.isEmpty ? 'transaksi' : cleanedSlug;
    if (!includeDateStamp) {
      return 'dompetku_$safeSlug.csv';
    }
    final date = now ?? DateTime.now();
    final stamp =
        '${date.year}${date.month.toString().padLeft(2, '0')}${date.day.toString().padLeft(2, '0')}';
    return 'dompetku_${safeSlug}_$stamp.csv';
  }

  static String generateCsv({
    required List<TransactionModel> transactions,
    required Map<int, CategoryModel> categoriesById,
  }) {
    final buffer = StringBuffer()..writeln(header);

    for (final tx in transactions) {
      final categoryName = categoriesById[tx.categoryId]?.name ?? 'Lainnya';
      final row = [
        _formatIsoDate(tx.date),
        tx.type.label,
        categoryName,
        _formatNumber(tx.originalAmount),
        tx.currencyCode.toUpperCase(),
        _formatNumber(tx.exchangeRateUsed),
        _formatNumber(tx.amountInIdr),
        tx.source.label,
        tx.note,
      ].map(_escapeCell).join(',');
      buffer.writeln(row);
    }

    return buffer.toString();
  }

  static String _formatIsoDate(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  static String _formatNumber(double value) {
    if (value == value.roundToDouble()) {
      return value.round().toString();
    }
    return value.toStringAsFixed(2);
  }

  static String _escapeCell(String value) {
    final needsQuotes = value.contains(',') ||
        value.contains('"') ||
        value.contains('\n') ||
        value.contains('\r');
    if (!needsQuotes) return value;
    final escaped = value.replaceAll('"', '""');
    return '"$escaped"';
  }
}
