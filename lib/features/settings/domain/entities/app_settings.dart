import 'package:equatable/equatable.dart';
import 'package:expense_tracker/core/constants/app_constants.dart';
import 'package:expense_tracker/features/transactions/domain/entities/transaction_enums.dart';
import 'package:material_ui/material_ui.dart';

/// Persisted global user preferences (locale, theme, daily rate, and Overview balance currency).
class AppSettings extends Equatable {
  const AppSettings({
    this.locale = const Locale('en'),
    this.themeMode = ThemeMode.system,
    this.balanceCurrency = CurrencyCode.usd,
    this.dailyRate = AppConstants.defaultExchangeRate,
  });

  final Locale locale;
  final ThemeMode themeMode;
  final CurrencyCode balanceCurrency;
  final double dailyRate;

  bool get isArabic => locale.languageCode == 'ar';

  AppSettings copyWith({
    Locale? locale,
    ThemeMode? themeMode,
    CurrencyCode? balanceCurrency,
    double? dailyRate,
  }) {
    return AppSettings(
      locale: locale ?? this.locale,
      themeMode: themeMode ?? this.themeMode,
      balanceCurrency: balanceCurrency ?? this.balanceCurrency,
      dailyRate: dailyRate ?? this.dailyRate,
    );
  }

  @override
  List<Object?> get props => [locale, themeMode, balanceCurrency, dailyRate];
}
