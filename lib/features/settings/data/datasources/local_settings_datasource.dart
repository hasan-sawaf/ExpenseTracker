import 'package:expense_tracker/core/constants/app_constants.dart';
import 'package:expense_tracker/core/storage/account_hive_storage.dart';
import 'package:expense_tracker/features/settings/domain/entities/app_settings.dart';
import 'package:expense_tracker/features/transactions/domain/entities/transaction_enums.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Persists device-scoped preferences (`locale`, `themeMode`) in
/// [SharedPreferences] and strictly account-scoped financial preferences
/// (`dailyRate`, `balanceCurrency`) inside each user's encrypted Hive box.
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
    final balanceCurrency = activeUid.isNotEmpty
        ? (accountStorage.readBalanceCurrency(activeUid) ?? CurrencyCode.usd)
        : CurrencyCode.usd;

    return AppSettings(
      locale: Locale(lang == 'ar' ? 'ar' : 'en'),
      themeMode: themeMode,
      balanceCurrency: balanceCurrency,
      dailyRate: rate > 0 ? rate : AppConstants.defaultExchangeRate,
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

  Future<void> saveBalanceCurrency(
    CurrencyCode currency, {
    String? uid,
  }) async {
    final activeUid = uid?.trim() ?? accountStorage.activeUid ?? '';
    if (activeUid.isEmpty || accountStorage.activeUid != activeUid) return;
    await accountStorage.saveBalanceCurrency(activeUid, currency);
  }

  Future<void> saveDailyRate(double rate, {String? uid}) async {
    final activeUid = uid?.trim() ?? accountStorage.activeUid ?? '';
    if (activeUid.isEmpty || accountStorage.activeUid != activeUid) return;
    await accountStorage.saveDailyRate(activeUid, rate);
  }
}
