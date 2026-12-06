import 'package:expense_tracker/features/settings/data/datasources/local_settings_datasource.dart';
import 'package:expense_tracker/features/settings/domain/entities/app_settings.dart';
import 'package:expense_tracker/features/settings/domain/repositories/settings_repository.dart';
import 'package:expense_tracker/features/transactions/domain/entities/transaction_enums.dart';
import 'package:material_ui/material_ui.dart';

class SettingsRepositoryImpl implements SettingsRepository {
  const SettingsRepositoryImpl(this._localDataSource);
  final LocalSettingsDataSource _localDataSource;

  @override
  AppSettings loadSettings({String? uid}) => _localDataSource.load(uid: uid);

  @override
  Future<void> saveLocale(Locale locale) =>
      _localDataSource.saveLocale(locale);

  @override
  Future<void> saveThemeMode(ThemeMode mode) =>
      _localDataSource.saveThemeMode(mode);

  @override
  Future<void> saveBalanceCurrency(
    CurrencyCode currency, {
    String? uid,
  }) =>
      _localDataSource.saveBalanceCurrency(currency, uid: uid);

  @override
  Future<void> saveDailyRate(double rate, {String? uid}) =>
      _localDataSource.saveDailyRate(rate, uid: uid);
}
