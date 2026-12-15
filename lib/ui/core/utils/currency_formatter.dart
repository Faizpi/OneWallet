import 'package:intl/intl.dart';

class CurrencyFormatter {
  static final NumberFormat _dotFormat = NumberFormat('#,##0', 'id_ID');

  static String formatRupiah(int amount, {bool withPrefix = true}) {
    final isNeg = amount < 0;
    final formatted = _dotFormat.format(amount.abs()).replaceAll(',', '.');
    final prefix = withPrefix ? 'Rp' : '';
    return isNeg ? '-$prefix$formatted' : '$prefix$formatted';
  }

  static String formatNumberOnly(int amount) {
    final isNeg = amount < 0;
    final formatted = _dotFormat.format(amount.abs()).replaceAll(',', '.');
    return isNeg ? '-$formatted' : formatted;
  }

  static String formatFullDate(DateTime d) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${months[d.month - 1]} ${d.day}, ${d.year}';
  }

  static String formatShortDate(DateTime d) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${months[d.month - 1]} ${d.day}';
  }

  static String formatMonthYear(DateTime d) {
    const months = [
      'JAN',
      'FEB',
      'MAR',
      'APR',
      'MAY',
      'JUN',
      'JUL',
      'AUG',
      'SEP',
      'OCT',
      'NOV',
      'DEC',
    ];
    return '${months[d.month - 1]} ${d.year}';
  }
}
