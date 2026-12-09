import 'package:intl/intl.dart';

final NumberFormat _currency = NumberFormat.currency(
  locale: 'id_ID',
  symbol: 'Rp ',
  decimalDigits: 0,
);

final DateFormat _longDate = DateFormat('d MMMM yyyy', 'id_ID');
final DateFormat _longDateWithDay = DateFormat('EEEE, d MMM yyyy', 'id_ID');
final DateFormat _shortDate = DateFormat('d MMM yyyy', 'id_ID');

String formatCurrency(num value) => _currency.format(value);

/// Compact rupiah for dashboard cards, e.g. `Rp 186 jt`.
String formatCompactCurrency(num value) {
  final amount = value.abs();
  final sign = value < 0 ? '-' : '';

  if (amount >= 1000000000) {
    final text = (amount / 1000000000).toStringAsFixed(
      amount >= 10000000000 ? 0 : 1,
    );
    return '${sign}Rp ${text.replaceAll('.', ',')} M';
  }
  if (amount >= 1000000) {
    final text = (amount / 1000000).toStringAsFixed(amount >= 10000000 ? 0 : 1);
    return '${sign}Rp ${text.replaceAll('.', ',')} jt';
  }
  if (amount >= 1000) {
    return '${sign}Rp ${(amount / 1000).toStringAsFixed(0)} rb';
  }

  return formatCurrency(value);
}

String formatLongDate(DateTime date) => _longDate.format(date);

String formatLongDateWithDay(DateTime date) => _longDateWithDay.format(date);

String formatShortDate(DateTime date) => _shortDate.format(date);
