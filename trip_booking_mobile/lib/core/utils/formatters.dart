import 'package:intl/intl.dart';

class Formatters {
  static final NumberFormat _currencyFormat = NumberFormat('#,###', 'en_US');
  static final DateFormat _dateFormat = DateFormat('dd MMM yyyy');
  static final DateFormat _dateTimeFormat = DateFormat('dd MMM yyyy, hh:mm a');

  /// Formats amount in Myanmar Kyat (e.g. 300,000 MMK)
  static String formatCurrency(num amount) {
    return '${_currencyFormat.format(amount)} MMK';
  }

  /// Alias for formatCurrency
  static String currency(num amount) => formatCurrency(amount);

  /// Formats date (e.g. 15 Oct 2024)
  static String formatDate(DateTime? date) {
    if (date == null) return '';
    return _dateFormat.format(date);
  }

  /// Formats date string from ISO or DB (e.g. "2024-08-19" -> "19 Aug 2024")
  static String formatDateString(String? dateStr) {
    if (dateStr == null || dateStr.isEmpty) return '';
    try {
      final date = DateTime.parse(dateStr);
      return _dateFormat.format(date);
    } catch (_) {
      return dateStr;
    }
  }

  /// Formats date & time string
  static String formatDateTimeString(String? dateStr) {
    if (dateStr == null || dateStr.isEmpty) return '';
    try {
      final date = DateTime.parse(dateStr);
      return _dateTimeFormat.format(date);
    } catch (_) {
      return dateStr;
    }
  }
}
