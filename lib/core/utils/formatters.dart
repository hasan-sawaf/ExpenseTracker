import 'package:expense_tracker/core/constants/app_constants.dart';
import 'package:expense_tracker/features/transactions/domain/entities/transaction_enums.dart';
import 'package:intl/intl.dart';

/// Dual-currency amount pair formatted according to [DisplayCurrencyMode].
final class FormattedDualAmount {
  const FormattedDualAmount({
    required this.primary,
    required this.secondary,
  });

  final String primary;
  final String secondary;
}

/// Formatting utilities mirroring frontend/js/ui.js and frontend/js/charts.js.
abstract final class AppFormatters {
  static final NumberFormat _usdFmt = NumberFormat.currency(
    locale: 'en_US',
    symbol: r'$',
    decimalDigits: 2,
  );

  static final NumberFormat _sypFmt = NumberFormat('#,##0', 'en_US');

  static final NumberFormat _compactFmt = NumberFormat.compact(locale: 'en_US');

  static const List<String> monthsEn = [
    'January', 'February', 'March', 'April', 'May', 'June',
    'July', 'August', 'September', 'October', 'November', 'December',
  ];

  static const List<String> monthsShortEn = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];

  /// Levantine / Syrian Arabic month names used in the original web app.
  static const List<String> monthsAr = [
    'كانون الثاني', 'شباط', 'آذار', 'نيسان', 'أيار', 'حزيران',
    'تموز', 'آب', 'أيلول', 'تشرين الأول', 'تشرين الثاني', 'كانون الأول',
  ];

  static const List<String> monthsShortAr = [
    'ك2', 'شباط', 'آذار', 'نيسان', 'أيار', 'حزيران',
    'تموز', 'آب', 'أيلول', 'ت1', 'ت2', 'ك1',
  ];

  static String formatUsd(double amount) => _usdFmt.format(amount);

  static String formatSyp(num amount, {required String languageCode}) {
    final symbol = languageCode == 'ar' ? 'ل.س' : 'SYP';
    return '${_sypFmt.format(amount.round())} $symbol';
  }

  static String formatRate(num rate) =>
      _sypFmt.format(rate > 0 ? rate : AppConstants.defaultExchangeRate);

  static String formatCompactAxis(double value, {required bool isSyp}) {
    if (value == 0) return isSyp ? '0' : r'$0';
    return isSyp ? _compactFmt.format(value) : '\$${_compactFmt.format(value)}';
  }

  static FormattedDualAmount formatDualAmounts({
    required double usd,
    required double syp,
    required DisplayCurrencyMode displayMode,
    required String languageCode,
  }) {
    if (displayMode == DisplayCurrencyMode.syp) {
      return FormattedDualAmount(
        primary: formatSyp(syp, languageCode: languageCode),
        secondary: formatUsd(usd),
      );
    }
    return FormattedDualAmount(
      primary: formatUsd(usd),
      secondary: formatSyp(syp, languageCode: languageCode),
    );
  }

  static String monthName(int month, {required String languageCode}) {
    final idx = (month - 1).clamp(0, 11);
    return languageCode == 'ar' ? monthsAr[idx] : monthsEn[idx];
  }

  static String monthShortName(int month, {required String languageCode}) {
    final idx = (month - 1).clamp(0, 11);
    return languageCode == 'ar' ? monthsShortAr[idx] : monthsShortEn[idx];
  }

  static String formatUtcDate(DateTime date, {required String languageCode}) {
    final utc = date.toUtc();
    final monthStr = monthShortName(utc.month, languageCode: languageCode);
    return languageCode == 'ar'
        ? '${utc.day} $monthStr ${utc.year}'
        : '$monthStr ${utc.day}, ${utc.year}';
  }

  static String toIsoDateOnly(DateTime date) {
    final utc = date.toUtc();
    final y = utc.year.toString().padLeft(4, '0');
    final m = utc.month.toString().padLeft(2, '0');
    final d = utc.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }
}
