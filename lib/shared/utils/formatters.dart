import 'package:intl/intl.dart';

class AppFormatters {
  static final DateFormat _dateFormat = DateFormat('yyyy-MM-dd');
  static final DateFormat _displayDateFormat = DateFormat('d MMM yyyy');
  static final DateFormat _monthFormat = DateFormat('yyyy-MM');
  static final DateFormat _displayMonthFormat = DateFormat('MMMM yyyy');
  static final NumberFormat _currencyFormat = NumberFormat('#,##0.00');
  static final NumberFormat _qtyFormat = NumberFormat('#,##0.0');

  static String toDbDate(DateTime date) => _dateFormat.format(date);

  static String toDbMonth(DateTime date) => _monthFormat.format(date);

  static DateTime parseDbDate(String date) => _dateFormat.parse(date);

  static DateTime parseDbMonth(String month) => _monthFormat.parse(month);

  static String formatDisplayDate(DateTime date) => _displayDateFormat.format(date);

  static String formatDisplayDate2(String dbDate) =>
      _displayDateFormat.format(_dateFormat.parse(dbDate));

  static String formatDisplayMonth(DateTime date) => _displayMonthFormat.format(date);

  static String formatDisplayMonth2(String dbMonth) =>
      _displayMonthFormat.format(_monthFormat.parse(dbMonth));

  static String formatCurrency(double amount) => 'Rs. ${_currencyFormat.format(amount)}';

  static String formatQty(double qty) => '${_qtyFormat.format(qty)} L';

  static String currentDbDate() => toDbDate(DateTime.now());

  static String currentDbMonth() => toDbMonth(DateTime.now());

  static String getInitials(String name) {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts[0][0].toUpperCase();
    return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
  }
}
