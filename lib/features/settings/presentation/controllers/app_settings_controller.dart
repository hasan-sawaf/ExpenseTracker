import 'dart:async';

import 'package:expense_tracker/core/constants/app_constants.dart';
import 'package:expense_tracker/core/error/exceptions.dart';
import 'package:expense_tracker/core/sync/connectivity_monitor.dart';
import 'package:expense_tracker/core/sync/offline_sync_engine.dart';
import 'package:expense_tracker/core/utils/formatters.dart';
import 'package:expense_tracker/features/settings/domain/entities/app_settings.dart';
import 'package:expense_tracker/features/settings/domain/entities/exchange_rate_entities.dart';
import 'package:expense_tracker/features/settings/domain/repositories/settings_repository.dart';
import 'package:expense_tracker/features/settings/domain/usecases/fetch_live_exchange_rate_usecase.dart';
import 'package:expense_tracker/features/transactions/domain/entities/transaction_enums.dart';
import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';

/// GetX ViewModel managing device-scoped appearance (`themeMode`, EN/AR `locale`),
/// strictly account-scoped financial preferences (`balanceCurrency`, `dailyRate`,
/// `manualDailyRate`, `sypDenomination`, `exchangeRateMode`, `liveFeedSource`,
/// `cachedLiveRate`), live LiraScope API integration, and network status.
class AppSettingsController extends GetxController {
  AppSettingsController({
    required this.repository,
    required this.connectivityMonitor,
    this.syncEngine,
    this.fetchLiveExchangeRate,
  });

  final SettingsRepository repository;
  final ConnectivityMonitor connectivityMonitor;
  final OfflineSyncEngine? syncEngine;
  final FetchLiveExchangeRateUseCase? fetchLiveExchangeRate;

  late final Rx<AppSettings> settings;
  final RxBool isFetchingLiveRate = false.obs;
  final RxnString liveRateErrorCode = RxnString();

  String? _activeUid;
  Worker? _connectivityWorker;

  RxBool get isOnline => connectivityMonitor.isOnline;

  Locale get locale => settings.value.locale;
  String get languageCode => settings.value.locale.languageCode;
  bool get isArabic => settings.value.isArabic;
  ThemeMode get themeMode => settings.value.themeMode;
  CurrencyCode get balanceCurrency => settings.value.balanceCurrency;
  double get dailyRate => settings.value.dailyRate;
  double get manualDailyRate => settings.value.manualDailyRate;
  SypDenomination get sypDenomination => settings.value.sypDenomination;
  bool get isNewSyp => settings.value.isNewSyp;
  ExchangeRateMode get exchangeRateMode => settings.value.exchangeRateMode;
  bool get isLiveApiMode => settings.value.isLiveApiMode;
  ExchangeRateFeedSource get liveFeedSource => settings.value.liveFeedSource;
  LiveExchangeRateEntity? get cachedLiveRate => settings.value.cachedLiveRate;

  @override
  void onInit() {
    super.onInit();
    final loaded = repository.loadSettings();
    AppFormatters.activeSypDenomination = loaded.sypDenomination;
    settings = loaded.obs;

    // Automatically refresh live API rate when connectivity returns online.
    _connectivityWorker = ever<bool>(connectivityMonitor.isOnline, (online) {
      if (online && isLiveApiMode && _activeUid != null) {
        unawaited(refreshLiveRate(applyIfActive: true));
      }
    });
  }

  /// Loads account-scoped preferences from [uid]'s isolated encrypted Hive box
  /// while preserving device-level theme and language.
  void loadAccountScopedSettings(String uid) {
    _activeUid = uid;
    final loaded = repository.loadSettings(uid: uid);
    AppFormatters.activeSypDenomination = loaded.sypDenomination;
    liveRateErrorCode.value = null;

    var resolvedDailyRate = loaded.dailyRate;
    if (loaded.exchangeRateMode.isLiveApi && loaded.cachedLiveRate != null) {
      resolvedDailyRate =
          loaded.cachedLiveRate!.canonicalRateFor(loaded.liveFeedSource);
    }

    settings.value = settings.value.copyWith(
      dailyRate: resolvedDailyRate,
      manualDailyRate: loaded.manualDailyRate,
      balanceCurrency: loaded.balanceCurrency,
      sypDenomination: loaded.sypDenomination,
      exchangeRateMode: loaded.exchangeRateMode,
      liveFeedSource: loaded.liveFeedSource,
      cachedLiveRate: () => loaded.cachedLiveRate,
    );

    if (loaded.exchangeRateMode.isLiveApi && connectivityMonitor.isOnline.value) {
      unawaited(refreshLiveRate(applyIfActive: true));
    }
  }

  /// Hydrates a cloud-stored `defaultDailyRate` when signing in on a device
  /// without pending local rate changes.
  Future<void> applyRemoteDailyRate(String uid, double rate) async {
    if (_activeUid != uid) return;
    final rounded = rate.roundToDouble();
    if (rounded <= 0) return;

    // Preserve live API rate when user explicitly selected Live API mode.
    if (isLiveApiMode && cachedLiveRate != null) {
      settings.value = settings.value.copyWith(manualDailyRate: rounded);
      await repository.saveManualDailyRate(rounded, uid: uid);
      return;
    }

    settings.value = settings.value.copyWith(
      dailyRate: rounded,
      manualDailyRate: rounded,
    );
    await repository.saveDailyRate(rounded, uid: uid);
    await repository.saveManualDailyRate(rounded, uid: uid);
  }

  /// Resets account-scoped financial preferences back to neutral defaults on
  /// sign-out / account switch so zero data leaks into the next account.
  void resetAccountScopedSettings() {
    _activeUid = null;
    isFetchingLiveRate.value = false;
    liveRateErrorCode.value = null;
    AppFormatters.activeSypDenomination = SypDenomination.oldSyp;
    settings.value = settings.value.copyWith(
      dailyRate: AppConstants.defaultExchangeRate,
      manualDailyRate: AppConstants.defaultExchangeRate,
      balanceCurrency: CurrencyCode.usd,
      sypDenomination: SypDenomination.oldSyp,
      exchangeRateMode: ExchangeRateMode.manual,
      liveFeedSource: ExchangeRateFeedSource.market,
      cachedLiveRate: () => null,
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

  /// Switches the entire application instantaneously between Old SYP (`15,000`)
  /// and New SYP (`150` = Old ÷ 100) with zero database mutation.
  Future<void> setSypDenomination(SypDenomination unit) async {
    if (sypDenomination == unit) return;
    AppFormatters.activeSypDenomination = unit;
    settings.value = settings.value.copyWith(sypDenomination: unit);

    final uid = _activeUid ?? syncEngine?.activeUid;
    if (uid == null || uid.isEmpty) return;
    await repository.saveSypDenomination(unit, uid: uid);
  }

  /// Sets a manual custom exchange rate (always passed in canonical Old SYP)
  /// and activates [ExchangeRateMode.manual].
  Future<void> setDailyRate(double canonicalRate) async {
    final rounded = canonicalRate.roundToDouble();
    if (rounded <= 0) return;

    settings.value = settings.value.copyWith(
      dailyRate: rounded,
      manualDailyRate: rounded,
      exchangeRateMode: ExchangeRateMode.manual,
    );

    final uid = _activeUid ?? syncEngine?.activeUid;
    if (uid == null || uid.isEmpty) return;

    await repository.saveDailyRate(rounded, uid: uid);
    await repository.saveManualDailyRate(rounded, uid: uid);
    await repository.saveExchangeRateMode(ExchangeRateMode.manual, uid: uid);
    await syncEngine?.enqueueProfileRateUpdate(uid: uid, dailyRate: rounded);
  }

  /// Switches between [ExchangeRateMode.manual] and [ExchangeRateMode.liveApi].
  ///
  /// - Switching to [ExchangeRateMode.manual] immediately restores the user's
  ///   saved [manualDailyRate].
  /// - Switching to [ExchangeRateMode.liveApi] immediately applies any cached
  ///   live rate and triggers a fresh fetch from LiraScope when online.
  Future<void> setExchangeRateMode(
    ExchangeRateMode mode, {
    ExchangeRateFeedSource? feedSource,
  }) async {
    final targetSource = feedSource ?? liveFeedSource;
    final uid = _activeUid ?? syncEngine?.activeUid;

    if (mode == ExchangeRateMode.manual) {
      final restored = manualDailyRate > 0
          ? manualDailyRate
          : AppConstants.defaultExchangeRate;
      settings.value = settings.value.copyWith(
        exchangeRateMode: ExchangeRateMode.manual,
        dailyRate: restored,
      );
      if (uid != null && uid.isNotEmpty) {
        await repository.saveExchangeRateMode(ExchangeRateMode.manual, uid: uid);
        await repository.saveDailyRate(restored, uid: uid);
        await syncEngine?.enqueueProfileRateUpdate(uid: uid, dailyRate: restored);
      }
      return;
    }

    final cached = cachedLiveRate;
    final nextDailyRate = cached != null
        ? cached.canonicalRateFor(targetSource)
        : dailyRate;

    settings.value = settings.value.copyWith(
      exchangeRateMode: ExchangeRateMode.liveApi,
      liveFeedSource: targetSource,
      dailyRate: nextDailyRate,
    );

    if (uid != null && uid.isNotEmpty) {
      await repository.saveExchangeRateMode(ExchangeRateMode.liveApi, uid: uid);
      await repository.saveLiveFeedSource(targetSource, uid: uid);
      if (cached != null) {
        await repository.saveDailyRate(nextDailyRate, uid: uid);
        await syncEngine?.enqueueProfileRateUpdate(
          uid: uid,
          dailyRate: nextDailyRate,
        );
      }
    }

    if (cached == null || connectivityMonitor.isOnline.value) {
      await refreshLiveRate(applyIfActive: true);
    }
  }

  /// Switches the live feed source (`Market` vs `Central Bank`) and immediately
  /// updates `dailyRate` if Live API mode is active.
  Future<void> setLiveFeedSource(ExchangeRateFeedSource source) async {
    if (liveFeedSource == source) return;

    final cached = cachedLiveRate;
    final shouldUpdateActiveRate = isLiveApiMode && cached != null;
    final nextRate =
        shouldUpdateActiveRate ? cached.canonicalRateFor(source) : dailyRate;

    settings.value = settings.value.copyWith(
      liveFeedSource: source,
      dailyRate: nextRate,
    );

    final uid = _activeUid ?? syncEngine?.activeUid;
    if (uid == null || uid.isEmpty) return;

    await repository.saveLiveFeedSource(source, uid: uid);
    if (shouldUpdateActiveRate) {
      await repository.saveDailyRate(nextRate, uid: uid);
      await syncEngine?.enqueueProfileRateUpdate(uid: uid, dailyRate: nextRate);
    }
  }

  /// Fetches the latest USD/SYP quote from LiraScope, caches it in encrypted
  /// Hive, and updates the active [dailyRate] when [applyIfActive] is true and
  /// Live API mode is active (or when [forceApply] is true).
  Future<LiveExchangeRateEntity?> refreshLiveRate({
    bool forceRefresh = false,
    bool applyIfActive = true,
    bool forceApply = false,
    ExchangeRateFeedSource? feedSource,
  }) async {
    final useCase = fetchLiveExchangeRate;
    if (useCase == null) return cachedLiveRate;

    final requestUid = _activeUid;
    isFetchingLiveRate.value = true;
    liveRateErrorCode.value = null;

    try {
      final fetched = await useCase(
        lang: languageCode,
        forceRefresh: forceRefresh,
      );

      // Guard against account switch while request was in flight.
      if (requestUid != _activeUid) return null;

      final targetSource = feedSource ?? liveFeedSource;
      final shouldApply = forceApply || (applyIfActive && isLiveApiMode);
      final nextDailyRate =
          shouldApply ? fetched.canonicalRateFor(targetSource) : dailyRate;

      settings.value = settings.value.copyWith(
        cachedLiveRate: () => fetched,
        liveFeedSource: targetSource,
        exchangeRateMode: forceApply ? ExchangeRateMode.liveApi : null,
        dailyRate: nextDailyRate,
      );

      final uid = _activeUid ?? syncEngine?.activeUid;
      if (uid != null && uid.isNotEmpty) {
        await repository.saveCachedLiveRate(fetched, uid: uid);
        if (forceApply) {
          await repository.saveExchangeRateMode(
            ExchangeRateMode.liveApi,
            uid: uid,
          );
          await repository.saveLiveFeedSource(targetSource, uid: uid);
        }
        if (shouldApply) {
          await repository.saveDailyRate(nextDailyRate, uid: uid);
          await syncEngine?.enqueueProfileRateUpdate(
            uid: uid,
            dailyRate: nextDailyRate,
          );
        }
      }

      return fetched;
    } on ExchangeRateApiException catch (e) {
      if (requestUid == _activeUid) {
        liveRateErrorCode.value = e.code;
      }
      return cachedLiveRate;
    } catch (_) {
      if (requestUid == _activeUid) {
        liveRateErrorCode.value = 'network';
      }
      return cachedLiveRate;
    } finally {
      if (requestUid == _activeUid) {
        isFetchingLiveRate.value = false;
      }
    }
  }

  Future<void> incrementDailyRate() =>
      setDailyRate(dailyRate + AppConstants.exchangeRateStep);

  Future<void> decrementDailyRate() {
    final next = dailyRate - AppConstants.exchangeRateStep;
    return setDailyRate(
      next < AppConstants.minStepperRate ? AppConstants.minStepperRate : next,
    );
  }

  @override
  void onClose() {
    _connectivityWorker?.dispose();
    super.onClose();
  }
}
