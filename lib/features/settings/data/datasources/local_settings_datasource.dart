import 'package:expense_tracker/core/constants/app_constants.dart';
import 'package:expense_tracker/core/storage/account_hive_storage.dart';
import 'package:expense_tracker/features/settings/domain/entities/app_settings.dart';
import 'package:expense_tracker/features/settings/domain/entities/exchange_rate_entities.dart';
import 'package:expense_tracker/features/transactions/domain/entities/transaction_enums.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Persists device-scoped preferences (`locale`, `themeMode`) in
/// [SharedPreferences] and strictly account-scoped financial preferences
/// (`dailyRate`, `manualDailyRate`, `sypDenomination`, `exchangeRateMode`,
/// `liveFeedSource`, `cachedLiveRate`, `balanceCurrency`) inside each user's
/// encrypted Hive box.
class LocalSettingsDataSource {
  const LocalSettingsDataSource(
    this._prefs, {
    required this.accountStorage,
  });

  final SharedPreferences _prefs;
  final AccountHiveStorage accountStorage;

  AppSettings load({String? uid}) {
    final lang = _prefs.getString(AppConstants.prefLangKey) ?? 'en';
    final themeStr = _prefs.getString(AppConstants.prefThemeKey);

    final themeMode = switch (themeStr) {
      'dark' => ThemeMode.dark,
      'light' => ThemeMode.light,
      _ => ThemeMode.system,
    };

    final activeUid = uid?.trim() ?? '';
    final rate = activeUid.isNotEmpty
        ? (accountStorage.readDailyRate(activeUid) ??
            AppConstants.defaultExchangeRate)
        : AppConstants.defaultExchangeRate;
    final safeRate = rate > 0 ? rate : AppConstants.defaultExchangeRate;

    final manualRate = activeUid.isNotEmpty
        ? (accountStorage.readManualDailyRate(activeUid) ?? safeRate)
        : AppConstants.defaultExchangeRate;
    final safeManualRate =
        manualRate > 0 ? manualRate : AppConstants.defaultExchangeRate;

    final balanceCurrency = activeUid.isNotEmpty
        ? (accountStorage.readBalanceCurrency(activeUid) ?? CurrencyCode.usd)
        : CurrencyCode.usd;

    final sypDenomination = activeUid.isNotEmpty
        ? (accountStorage.readSypDenomination(activeUid) ??
            SypDenomination.oldSyp)
        : SypDenomination.oldSyp;

    final rateMode = activeUid.isNotEmpty
        ? (accountStorage.readExchangeRateMode(activeUid) ??
            ExchangeRateMode.manual)
        : ExchangeRateMode.manual;

    final feedSource = activeUid.isNotEmpty
        ? (accountStorage.readLiveFeedSource(activeUid) ??
            ExchangeRateFeedSource.market)
        : ExchangeRateFeedSource.market;

    final cachedLive =
        activeUid.isNotEmpty ? accountStorage.readCachedLiveRate(activeUid) : null;

    return AppSettings(
      locale: Locale(lang == 'ar' ? 'ar' : 'en'),
      themeMode: themeMode,
      balanceCurrency: balanceCurrency,
      dailyRate: safeRate,
      manualDailyRate: safeManualRate,
      sypDenomination: sypDenomination,
      exchangeRateMode: rateMode,
      liveFeedSource: feedSource,
      cachedLiveRate: cachedLive,
    );
  }

  Future<void> saveLocale(Locale locale) =>
      _prefs.setString(AppConstants.prefLangKey, locale.languageCode);

  Future<void> saveThemeMode(ThemeMode mode) {
    final raw = switch (mode) {
      ThemeMode.dark => 'dark',
      ThemeMode.light => 'light',
      ThemeMode.system => 'system',
    };
    return _prefs.setString(AppConstants.prefThemeKey, raw);
  }

  String _resolveActiveUid(String? uid) {
    final activeUid = uid?.trim() ?? accountStorage.activeUid ?? '';
    if (activeUid.isEmpty || accountStorage.activeUid != activeUid) return '';
    return activeUid;
  }

  Future<void> saveBalanceCurrency(
    CurrencyCode currency, {
    String? uid,
  }) async {
    final activeUid = _resolveActiveUid(uid);
    if (activeUid.isEmpty) return;
    await accountStorage.saveBalanceCurrency(activeUid, currency);
  }

  Future<void> saveDailyRate(double rate, {String? uid}) async {
    final activeUid = _resolveActiveUid(uid);
    if (activeUid.isEmpty) return;
    await accountStorage.saveDailyRate(activeUid, rate);
  }

  Future<void> saveManualDailyRate(double rate, {String? uid}) async {
    final activeUid = _resolveActiveUid(uid);
    if (activeUid.isEmpty) return;
    await accountStorage.saveManualDailyRate(activeUid, rate);
  }

  Future<void> saveSypDenomination(
    SypDenomination unit, {
    String? uid,
  }) async {
    final activeUid = _resolveActiveUid(uid);
    if (activeUid.isEmpty) return;
    await accountStorage.saveSypDenomination(activeUid, unit);
  }

  Future<void> saveExchangeRateMode(
    ExchangeRateMode mode, {
    String? uid,
  }) async {
    final activeUid = _resolveActiveUid(uid);
    if (activeUid.isEmpty) return;
    await accountStorage.saveExchangeRateMode(activeUid, mode);
  }

  Future<void> saveLiveFeedSource(
    ExchangeRateFeedSource source, {
    String? uid,
  }) async {
    final activeUid = _resolveActiveUid(uid);
    if (activeUid.isEmpty) return;
    await accountStorage.saveLiveFeedSource(activeUid, source);
  }

  Future<void> saveCachedLiveRate(
    LiveExchangeRateEntity rate, {
    String? uid,
  }) async {
    final activeUid = _resolveActiveUid(uid);
    if (activeUid.isEmpty) return;
    await accountStorage.saveCachedLiveRate(activeUid, rate);
  }
}
