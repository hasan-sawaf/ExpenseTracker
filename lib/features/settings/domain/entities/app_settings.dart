import 'package:equatable/equatable.dart';
import 'package:expense_tracker/core/constants/app_constants.dart';
import 'package:expense_tracker/features/settings/domain/entities/exchange_rate_entities.dart';
import 'package:expense_tracker/features/transactions/domain/entities/transaction_enums.dart';
import 'package:material_ui/material_ui.dart';

/// Persisted global user preferences (locale, theme, daily rate, SYP
/// denomination, live API rate mode/feed, and Overview balance currency).
///
/// Both [dailyRate] and [manualDailyRate] are always stored in canonical
/// **Old SYP** (`1 New SYP = 100 Old SYP`) for lossless switching.
class AppSettings extends Equatable {
  const AppSettings({
    this.locale = const Locale('en'),
    this.themeMode = ThemeMode.system,
    this.balanceCurrency = CurrencyCode.usd,
    this.dailyRate = AppConstants.defaultExchangeRate,
    this.manualDailyRate = AppConstants.defaultExchangeRate,
    this.sypDenomination = SypDenomination.oldSyp,
    this.exchangeRateMode = ExchangeRateMode.manual,
    this.liveFeedSource = ExchangeRateFeedSource.market,
    this.cachedLiveRate,
  });

  final Locale locale;
  final ThemeMode themeMode;
  final CurrencyCode balanceCurrency;
  final double dailyRate;
  final double manualDailyRate;
  final SypDenomination sypDenomination;
  final ExchangeRateMode exchangeRateMode;
  final ExchangeRateFeedSource liveFeedSource;
  final LiveExchangeRateEntity? cachedLiveRate;

  bool get isArabic => locale.languageCode == 'ar';
  bool get isNewSyp => sypDenomination.isNew;
  bool get isLiveApiMode => exchangeRateMode.isLiveApi;

  AppSettings copyWith({
    Locale? locale,
    ThemeMode? themeMode,
    CurrencyCode? balanceCurrency,
    double? dailyRate,
    double? manualDailyRate,
    SypDenomination? sypDenomination,
    ExchangeRateMode? exchangeRateMode,
    ExchangeRateFeedSource? liveFeedSource,
    LiveExchangeRateEntity? Function()? cachedLiveRate,
  }) {
    return AppSettings(
      locale: locale ?? this.locale,
      themeMode: themeMode ?? this.themeMode,
      balanceCurrency: balanceCurrency ?? this.balanceCurrency,
      dailyRate: dailyRate ?? this.dailyRate,
      manualDailyRate: manualDailyRate ?? this.manualDailyRate,
      sypDenomination: sypDenomination ?? this.sypDenomination,
      exchangeRateMode: exchangeRateMode ?? this.exchangeRateMode,
      liveFeedSource: liveFeedSource ?? this.liveFeedSource,
      cachedLiveRate:
          cachedLiveRate != null ? cachedLiveRate() : this.cachedLiveRate,
    );
  }

  @override
  List<Object?> get props => [
        locale,
        themeMode,
        balanceCurrency,
        dailyRate,
        manualDailyRate,
        sypDenomination,
        exchangeRateMode,
        liveFeedSource,
        cachedLiveRate,
      ];
}
