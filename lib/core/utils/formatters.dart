import 'package:expense_tracker/core/constants/app_constants.dart';
import 'package:expense_tracker/core/utils/thousands_separator_input_formatter.dart';
import 'package:expense_tracker/features/settings/domain/entities/exchange_rate_entities.dart';
import 'package:expense_tracker/features/transactions/domain/entities/transaction_enums.dart';
import 'package:intl/intl.dart';

/// Dual-currency amount pair formatted for primary/secondary display.
final class FormattedDualAmount {
  const FormattedDualAmount({
    required this.primary,
    required this.secondary,
  });

  final String primary;
  final String secondary;
}

/// Formatting and parsing utilities for dual-currency monetary values and dates.
///
/// All monetary outputs use ASCII comma thousands separators (`15,000`, `150,000`, `1,000,000`).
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

  /// Levantine / Syrian Arabic month names used in the app.
  static const List<String> monthsAr = [
    'كانون الثاني', 'شباط', 'آذار', 'نيسان', 'أيار', 'حزيران',
    'تموز', 'آب', 'أيلول', 'تشرين الأول', 'تشرين الثاني', 'كانون الأول',
  ];

  static const List<String> monthsShortAr = [
    'ك2', 'شباط', 'آذار', 'نيسان', 'أيار', 'حزيران',
    'تموز', 'آب', 'أيلول', 'ت1', 'ت2', 'ك1',
  ];

  /// Active SYP denomination synced by `AppSettingsController` so every SYP
  /// display across the app scales instantaneously between Old SYP (`15,000`)
  /// and New SYP (`150` = Old ÷ 100). Can be explicitly overridden per call.
  static SypDenomination activeSypDenomination = SypDenomination.oldSyp;

  static String formatUsd(double amount) => _usdFmt.format(amount);

  /// Formats a canonical Old SYP amount in the active (or specified) SYP
  /// denomination (`oldSyp`: `150,000 SYP`, `newSyp`: `1,500 SYP` or `154.75 SYP`).
  static String formatSyp(
    num amount, {
    required String languageCode,
    SypDenomination? sypDenomination,
  }) {
    final unit = sypDenomination ?? activeSypDenomination;
    final symbol = languageCode == 'ar' ? 'ل.س' : 'SYP';
    if (unit.isNew) {
      final scaled = unit.toDisplay(amount);
      return '${formatInputNumber(scaled, allowDecimal: true)} $symbol';
    }
    return '${_sypFmt.format(amount.round())} $symbol';
  }

  static String formatWholeNumber(num amount) => _sypFmt.format(amount.round());

  /// Formats a canonical Old SYP exchange rate in the active (or specified)
  /// SYP denomination (`oldSyp`: `15,475`, `newSyp`: `154.75`).
  static String formatRate(
    num rate, {
    SypDenomination? sypDenomination,
  }) {
    final unit = sypDenomination ?? activeSypDenomination;
    final safeCanonical =
        (rate > 0 ? rate.toDouble() : AppConstants.defaultExchangeRate);
    if (unit.isNew) {
      return formatInputNumber(
        unit.toDisplay(safeCanonical),
        allowDecimal: true,
      );
    }
    return _sypFmt.format(safeCanonical.round());
  }

  /// Formats a numeric value for prefilling a comma-formatted monetary/rate text field
  /// (e.g. `150000` -> `150,000`, `1250.5` -> `1,250.5`, `1250.0` -> `1,250`).
  static String formatInputNumber(
    num value, {
    bool allowDecimal = true,
  }) {
    if (!allowDecimal) {
      return _sypFmt.format(value.round());
    }
    final isNeg = value < 0;
    final fixed = value.abs().toDouble().toStringAsFixed(2);
    final parts = fixed.split('.');
    final intFormatted = _sypFmt.format(int.parse(parts[0]));
    final frac = parts[1].replaceFirst(RegExp(r'0+$'), '');
    final core = frac.isEmpty ? intFormatted : '$intFormatted.$frac';
    return isNeg && core != '0' ? '-$core' : core;
  }

  /// Parses a user-entered monetary/rate string that may include commas, spaces,
  /// or Arabic-Indic numerals into a [double].
  static double? parseFormattedNumber(String raw) {
    final normalized = ThousandsSeparatorInputFormatter.normalizeDigits(raw)
        .replaceAll(',', '')
        .replaceAll(' ', '')
        .trim();
    if (normalized.isEmpty) return null;
    return double.tryParse(normalized);
  }

  static String formatCompactAxis(
    double value, {
    required bool isSyp,
    SypDenomination? sypDenomination,
  }) {
    if (value == 0) return isSyp ? '0' : r'$0';
    if (isSyp) {
      final unit = sypDenomination ?? activeSypDenomination;
      return _compactFmt.format(unit.toDisplay(value));
    }
    return '\$${_compactFmt.format(value)}';
  }

  static String formatAmountForCurrency({
    required double usd,
    required num syp,
    required CurrencyCode currency,
    required String languageCode,
  }) {
    if (currency == CurrencyCode.syp) {
      return formatSyp(syp, languageCode: languageCode);
    }
    return formatUsd(usd);
  }

  static FormattedDualAmount formatDualAmounts({
    required double usd,
    required double syp,
    required CurrencyCode primaryCurrency,
    required String languageCode,
  }) {
    if (primaryCurrency == CurrencyCode.syp) {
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
