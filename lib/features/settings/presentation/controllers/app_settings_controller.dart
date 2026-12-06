import 'package:expense_tracker/core/constants/app_constants.dart';
import 'package:expense_tracker/core/sync/connectivity_monitor.dart';
import 'package:expense_tracker/core/sync/offline_sync_engine.dart';
import 'package:expense_tracker/features/settings/domain/entities/app_settings.dart';
import 'package:expense_tracker/features/settings/domain/repositories/settings_repository.dart';
import 'package:expense_tracker/features/transactions/domain/entities/transaction_enums.dart';
import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';

/// GetX ViewModel managing device-scoped appearance (`themeMode`, EN/AR `locale`),
/// strictly account-scoped financial preferences (`balanceCurrency`, `dailyRate`),
/// and reactive network status.
class AppSettingsController extends GetxController {
  AppSettingsController({
    required this.repository,
    required this.connectivityMonitor,
    this.syncEngine,
  });

  final SettingsRepository repository;
  final ConnectivityMonitor connectivityMonitor;
  final OfflineSyncEngine? syncEngine;

  late final Rx<AppSettings> settings;
  String? _activeUid;

  RxBool get isOnline => connectivityMonitor.isOnline;

  Locale get locale => settings.value.locale;
  String get languageCode => settings.value.locale.languageCode;
  bool get isArabic => settings.value.isArabic;
  ThemeMode get themeMode => settings.value.themeMode;
  CurrencyCode get balanceCurrency => settings.value.balanceCurrency;
  double get dailyRate => settings.value.dailyRate;

  @override
  void onInit() {
    super.onInit();
    settings = repository.loadSettings().obs;
  }

  /// Loads account-scoped `dailyRate` and `balanceCurrency` from [uid]'s
  /// isolated Hive box while preserving device-level theme and language.
  void loadAccountScopedSettings(String uid) {
    _activeUid = uid;
    final loaded = repository.loadSettings(uid: uid);
    settings.value = settings.value.copyWith(
      dailyRate: loaded.dailyRate,
      balanceCurrency: loaded.balanceCurrency,
    );
  }

  /// Hydrates a cloud-stored `defaultDailyRate` when signing in on a device
  /// without pending local rate changes.
  Future<void> applyRemoteDailyRate(String uid, double rate) async {
    if (_activeUid != uid) return;
    final rounded = rate.roundToDouble();
    if (rounded <= 0) return;
    settings.value = settings.value.copyWith(dailyRate: rounded);
    await repository.saveDailyRate(rounded, uid: uid);
  }

  /// Resets account-scoped financial preferences back to neutral defaults on
  /// sign-out / account switch so zero data leaks into the next account.
  void resetAccountScopedSettings() {
    _activeUid = null;
    settings.value = settings.value.copyWith(
      dailyRate: AppConstants.defaultExchangeRate,
      balanceCurrency: CurrencyCode.usd,
    );
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    if (themeMode == mode) return;
    settings.value = settings.value.copyWith(themeMode: mode);
    await repository.saveThemeMode(mode);
  }

  Future<void> toggleTheme(Brightness platformBrightness) async {
    final currentlyDark = themeMode == ThemeMode.dark ||
        (themeMode == ThemeMode.system && platformBrightness == Brightness.dark);
    final nextMode = currentlyDark ? ThemeMode.light : ThemeMode.dark;
    await setThemeMode(nextMode);
  }

  Future<void> setLocale(Locale nextLocale) async {
    if (locale.languageCode == nextLocale.languageCode) return;
    settings.value = settings.value.copyWith(locale: nextLocale);
    await repository.saveLocale(nextLocale);
  }

  Future<void> toggleLanguage() async {
    final nextLocale = isArabic ? const Locale('en') : const Locale('ar');
    await setLocale(nextLocale);
  }

  Future<void> setBalanceCurrency(CurrencyCode currency) async {
    if (balanceCurrency == currency) return;
    settings.value = settings.value.copyWith(balanceCurrency: currency);
    await repository.saveBalanceCurrency(currency, uid: _activeUid);
  }

  Future<void> setDailyRate(double rate) async {
    final rounded = rate.roundToDouble();
    if (rounded <= 0) return;
    settings.value = settings.value.copyWith(dailyRate: rounded);

    final uid = _activeUid ?? syncEngine?.activeUid;
    if (uid == null || uid.isEmpty) return;

    await repository.saveDailyRate(rounded, uid: uid);
    await syncEngine?.enqueueProfileRateUpdate(uid: uid, dailyRate: rounded);
  }

  Future<void> incrementDailyRate() =>
      setDailyRate(dailyRate + AppConstants.exchangeRateStep);

  Future<void> decrementDailyRate() {
    final next = dailyRate - AppConstants.exchangeRateStep;
    return setDailyRate(
      next < AppConstants.minStepperRate ? AppConstants.minStepperRate : next,
    );
  }
}
