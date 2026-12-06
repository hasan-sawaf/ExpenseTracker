import 'package:expense_tracker/core/constants/app_constants.dart';
import 'package:expense_tracker/features/settings/domain/entities/app_settings.dart';
import 'package:expense_tracker/features/transactions/domain/entities/transaction_enums.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

class LocalSettingsDataSource {
  const LocalSettingsDataSource(this._prefs);
  final SharedPreferences _prefs;

  AppSettings load() {
    final lang = _prefs.getString(AppConstants.prefLangKey) ?? 'en';
    final themeStr = _prefs.getString(AppConstants.prefThemeKey);
    final displayStr = _prefs.getString(AppConstants.prefDisplayCurrencyKey);
    final rate = _prefs.getDouble(AppConstants.prefDailyRateKey) ??
        AppConstants.defaultExchangeRate;

    final themeMode = switch (themeStr) {
      'dark' => ThemeMode.dark,
      'light' => ThemeMode.light,
      _ => ThemeMode.system,
    };

    return AppSettings(
      locale: Locale(lang == 'ar' ? 'ar' : 'en'),
      themeMode: themeMode,
      displayCurrency: DisplayCurrencyMode.fromValue(displayStr),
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

  Future<void> saveDisplayCurrency(DisplayCurrencyMode mode) =>
      _prefs.setString(AppConstants.prefDisplayCurrencyKey, mode.value);

  Future<void> saveDailyRate(double rate) =>
      _prefs.setDouble(AppConstants.prefDailyRateKey, rate);
}
