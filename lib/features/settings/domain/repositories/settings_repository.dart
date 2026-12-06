import 'package:expense_tracker/features/settings/domain/entities/app_settings.dart';
import 'package:expense_tracker/features/transactions/domain/entities/transaction_enums.dart';
import 'package:material_ui/material_ui.dart';

abstract interface class SettingsRepository {
  AppSettings loadSettings();
  Future<void> saveLocale(Locale locale);
  Future<void> saveThemeMode(ThemeMode mode);
  Future<void> saveDisplayCurrency(DisplayCurrencyMode mode);
  Future<void> saveDailyRate(double rate);
}
