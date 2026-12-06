import '../l10n/strings.dart';

class D {
  static const _en = [
    'January', 'February', 'March', 'April', 'May', 'June',
    'July', 'August', 'September', 'October', 'November', 'December'
  ];
  static const _ur = [
    'جنوری', 'فروری', 'مارچ', 'اپریل', 'مئی', 'جون',
    'جولائی', 'اگست', 'ستمبر', 'اکتوبر', 'نومبر', 'دسمبر'
  ];
  static const _wdEn = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  static const _wdUr = ['پیر', 'منگل', 'بدھ', 'جمعرات', 'جمعہ', 'ہفتہ', 'اتوار'];

  static String _2(int n) => n.toString().padLeft(2, '0');

  static DateTime today() {
    final n = DateTime.now();
    return DateTime(n.year, n.month, n.day);
  }

  static String key(DateTime d) => '${d.year}-${_2(d.month)}-${_2(d.day)}';

  static DateTime parse(String k) {
    final p = k.split('-');
    return DateTime(int.parse(p[0]), int.parse(p[1]), int.parse(p[2]));
  }

  static bool sameMonth(String k, int y, int m) {
    final p = k.split('-');
    return int.parse(p[0]) == y && int.parse(p[1]) == m;
  }

  /// UI کے لیے (زبان کے مطابق)
  static String monthName(int m) => S.ur ? _ur[m - 1] : _en[m - 1];

  /// PDF اور انگریزی متن کے لیے
  static String monthEn(int m) => _en[m - 1];
  static String monthShortEn(int m) => _en[m - 1].substring(0, 3);

  static String weekday(DateTime d) => S.ur ? _wdUr[d.weekday - 1] : _wdEn[d.weekday - 1];
  static String weekdayEn(DateTime d) => _wdEn[d.weekday - 1];

  static String pretty(DateTime d) => '${d.day} ${S.ur ? _ur[d.month - 1] : _en[d.month - 1].substring(0, 3)} ${d.year}';
  static String prettyEn(DateTime d) => '${d.day} ${_en[d.month - 1].substring(0, 3)} ${d.year}';
  static String full(DateTime d) => '${weekday(d)}, ${pretty(d)}';

  static int daysIn(int y, int m) => DateTime(y, m + 1, 0).day;
}
