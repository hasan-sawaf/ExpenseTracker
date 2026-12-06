import 'package:expense_tracker/features/settings/domain/entities/app_settings.dart';
import 'package:expense_tracker/features/transactions/domain/entities/transaction_enums.dart';
import 'package:material_ui/material_ui.dart';

abstract interface class SettingsRepository {
  /// Loads device-scoped settings (`locale`, `themeMode`) combined with
  /// account-scoped defaults (or active user's Hive preferences if open).
  AppSettings loadSettings({String? uid});

  Future<void> saveLocale(Locale locale);
  Future<void> saveThemeMode(ThemeMode mode);
  Future<void> saveBalanceCurrency(CurrencyCode currency, {String? uid});
  Future<void> saveDailyRate(double rate, {String? uid});
}
