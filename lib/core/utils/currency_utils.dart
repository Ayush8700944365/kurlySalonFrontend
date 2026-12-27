import 'package:intl/intl.dart';

class CurrencyUtils {
  CurrencyUtils._();

  static final NumberFormat _inrWhole =
      NumberFormat.currency(locale: 'en_IN', symbol: '₹', decimalDigits: 0);
  static final NumberFormat _inrDecimal =
      NumberFormat.currency(locale: 'en_IN', symbol: '₹', decimalDigits: 2);

  static String formatInr(num? amount) {
    if (amount == null) return '₹0';
    if (amount == amount.roundToDouble()) {
      return _inrWhole.format(amount);
    }
    return _inrDecimal.format(amount);
  }
}
