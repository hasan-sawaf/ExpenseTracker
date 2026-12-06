import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:expense_tracker/core/constants/app_constants.dart';
import 'package:expense_tracker/features/settings/domain/entities/app_settings.dart';
import 'package:expense_tracker/features/settings/domain/repositories/settings_repository.dart';
import 'package:expense_tracker/features/transactions/data/datasources/firestore_transaction_datasource.dart';
import 'package:expense_tracker/features/transactions/domain/entities/transaction_enums.dart';
import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';

/// GetX ViewModel managing global theme, EN/AR locale, display currency mode,
/// daily USD -> SYP exchange rate, and network connectivity status.
class AppSettingsController extends GetxController {
  AppSettingsController({
    required this.repository,
    this.firestoreDataSource,
    Connectivity? connectivity,
  }) : _connectivity = connectivity ?? Connectivity();

  final SettingsRepository repository;
  final FirestoreTransactionDataSource? firestoreDataSource;
  final Connectivity _connectivity;

  late final Rx<AppSettings> settings;
  final RxBool isOnline = true.obs;

  StreamSubscription<List<ConnectivityResult>>? _connectivitySub;

  Locale get locale => settings.value.locale;
  String get languageCode => settings.value.locale.languageCode;
  bool get isArabic => settings.value.isArabic;
  ThemeMode get themeMode => settings.value.themeMode;
  DisplayCurrencyMode get displayCurrency => settings.value.displayCurrency;
  double get dailyRate => settings.value.dailyRate;

  @override
  void onInit() {
    super.onInit();
    settings = repository.loadSettings().obs;
    _connectivitySub = _connectivity.onConnectivityChanged.listen((results) {
      isOnline.value = !results.contains(ConnectivityResult.none);
    });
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

  Future<void> setDisplayCurrency(DisplayCurrencyMode mode) async {
    settings.value = settings.value.copyWith(displayCurrency: mode);
    await repository.saveDisplayCurrency(mode);
    _syncRemoteProfile();
  }

  Future<void> setDailyRate(double rate) async {
    final rounded = rate.roundToDouble();
    if (rounded <= 0) return;
    settings.value = settings.value.copyWith(dailyRate: rounded);
    await repository.saveDailyRate(rounded);
    _syncRemoteProfile();
  }

  Future<void> incrementDailyRate() =>
      setDailyRate(dailyRate + AppConstants.exchangeRateStep);

  Future<void> decrementDailyRate() {
    final next = dailyRate - AppConstants.exchangeRateStep;
    return setDailyRate(
      next < AppConstants.minStepperRate ? AppConstants.minStepperRate : next,
    );
  }

  void _syncRemoteProfile() {
    firestoreDataSource?.upsertUserProfile(
      defaultDailyRate: dailyRate,
      displayCurrency: displayCurrency.value,
    );
  }

  @override
  void onClose() {
    _connectivitySub?.cancel();
    super.onClose();
  }
}
