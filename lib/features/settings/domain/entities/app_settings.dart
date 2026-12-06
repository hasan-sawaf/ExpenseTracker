import 'package:equatable/equatable.dart';
import 'package:expense_tracker/core/constants/app_constants.dart';
import 'package:expense_tracker/features/transactions/domain/entities/transaction_enums.dart';
import 'package:material_ui/material_ui.dart';

/// Persisted global user preferences mirrored from localStorage keys in main.js.
class AppSettings extends Equatable {
  const AppSettings({
    this.locale = const Locale('en'),
    this.themeMode = ThemeMode.system,
    this.displayCurrency = DisplayCurrencyMode.both,
    this.dailyRate = AppConstants.defaultExchangeRate,
  });

  final Locale locale;
  final ThemeMode themeMode;
  final DisplayCurrencyMode displayCurrency;
  final double dailyRate;

  bool get isArabic => locale.languageCode == 'ar';

  AppSettings copyWith({
    Locale? locale,
    ThemeMode? themeMode,
    DisplayCurrencyMode? displayCurrency,
    double? dailyRate,
  }) {
    return AppSettings(
      locale: locale ?? this.locale,
      themeMode: themeMode ?? this.themeMode,
      displayCurrency: displayCurrency ?? this.displayCurrency,
      dailyRate: dailyRate ?? this.dailyRate,
    );
  }

  @override
  List<Object?> get props => [locale, themeMode, displayCurrency, dailyRate];
}
