import 'package:intl/intl.dart';

class AppFormatters {
  const AppFormatters._();

  static const List<String> _fullMonthsId = [
    'Januari',
    'Februari',
    'Maret',
    'April',
    'Mei',
    'Juni',
    'Juli',
    'Agustus',
    'September',
    'Oktober',
    'November',
    'Desember',
  ];

  static const List<String> _shortMonthsId = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];

  static String formatRupiah(double amount, {bool withSign = false}) {
    final isNegative = amount < 0;
    final absValue = amount.abs().round();
    final formattedDigits = NumberFormat('#,##0', 'en_US')
        .format(absValue)
        .replaceAll(',', '.');

    if (isNegative) {
      return '-Rp$formattedDigits';
    }
    if (withSign && absValue > 0) {
      return '+Rp$formattedDigits';
    }
    return 'Rp$formattedDigits';
  }

  static String formatForeignAmount(double amount, String currencyCode) {
    final code = currencyCode.toUpperCase();
    if (code == 'IDR') {
      return formatRupiah(amount);
    }
    if (code == 'JPY') {
      final rounded = NumberFormat('#,##0', 'en_US').format(amount.round());
      return '$code $rounded';
    }
    return '$code ${amount.toStringAsFixed(2)}';
  }

  static String formatMonthYear(int year, int month) {
    return '${_fullMonthsId[month - 1]} $year';
  }

  static String formatShortMonth(int month) {
    return _shortMonthsId[month - 1];
  }

  static String formatFullDate(DateTime date) {
    return '${date.day} ${_fullMonthsId[date.month - 1]} ${date.year}';
  }

  static String formatShortDate(DateTime date) {
    return '${date.day} ${_shortMonthsId[date.month - 1]} ${date.year}';
  }

  static String formatDayShortMonth(DateTime date) {
    return '${date.day} ${_shortMonthsId[date.month - 1]}';
  }

  static String formatRelativeDateHeader(DateTime date, {DateTime? now}) {
    final today = now ?? DateTime.now();
    final targetDay = DateTime(date.year, date.month, date.day);
    final todayDay = DateTime(today.year, today.month, today.day);
    final diffDays = todayDay.difference(targetDay).inDays;

    if (diffDays == 0) {
      return 'Hari Ini · ${formatDayShortMonth(date)}';
    }
    if (diffDays == 1) {
      return 'Kemarin · ${formatDayShortMonth(date)}';
    }
    return formatShortDate(date);
  }

  static String formatRelativeDayLabel(DateTime date, {DateTime? now}) {
    final today = now ?? DateTime.now();
    final targetDay = DateTime(date.year, date.month, date.day);
    final todayDay = DateTime(today.year, today.month, today.day);
    final diffDays = todayDay.difference(targetDay).inDays;

    if (diffDays == 0) return 'Hari ini';
    if (diffDays == 1) return 'Kemarin';
    return formatDayShortMonth(date);
  }
}
