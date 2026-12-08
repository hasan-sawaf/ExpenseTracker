import 'dart:convert';

import 'package:expense_tracker/core/error/exceptions.dart';
import 'package:expense_tracker/core/sync/connectivity_monitor.dart';
import 'package:expense_tracker/core/utils/formatters.dart';
import 'package:expense_tracker/features/settings/data/datasources/lirascope_api_datasource.dart';
import 'package:expense_tracker/features/settings/data/repositories/live_exchange_rate_repository_impl.dart';
import 'package:expense_tracker/features/settings/domain/entities/app_settings.dart';
import 'package:expense_tracker/features/settings/domain/entities/exchange_rate_entities.dart';
import 'package:expense_tracker/features/settings/domain/repositories/settings_repository.dart';
import 'package:expense_tracker/features/settings/domain/usecases/fetch_live_exchange_rate_usecase.dart';
import 'package:expense_tracker/features/settings/presentation/controllers/app_settings_controller.dart';
import 'package:expense_tracker/features/transactions/domain/entities/transaction_enums.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';

const String _sampleLiraScopePayload = '''
{
  "disclaimer": "Disclaimer: LiraScope displays exchange rates as is.",
  "timestampUtc": "2026-12-08T13:24:49.8945081Z",
  "cbsRates": [
    {
      "currency": "USD",
      "buy": 134.000000,
      "sell": 135.000000,
      "mid": 134.500000,
      "timestampUtc": "2026-12-08T02:11:50.270457Z",
      "isManualOverride": false,
      "isCalculated": false
    }
  ],
  "marketRates": [
    {
      "currency": "EUR",
      "buy": 168.000000,
      "sell": 169.900000,
      "mid": 168.950000,
      "timestampUtc": "2026-12-07T14:58:57.988027Z"
    },
    {
      "currency": "USD",
      "buy": 154.500000,
      "sell": 155.000000,
      "mid": 154.750000,
      "timestampUtc": "2026-12-07T14:56:53.593534Z"
    }
  ],
  "effectiveRates": [
    {
      "currency": "USD",
      "buy": 154.500000,
      "sell": 155.000000,
      "mid": 154.750000,
      "timestampUtc": "2026-12-07T14:56:53.593534Z"
    }
  ]
}
''';

void main() {
  tearDown(() {
    AppFormatters.activeSypDenomination = SypDenomination.oldSyp;
  });

  group('LiraScopeApiDataSource', () {
    test('parses live Market & CBS USD quotes into lossless canonical Old SYP',
        () async {
      var requestCount = 0;
      Uri? capturedUri;

      final client = MockClient((request) async {
        requestCount++;
        capturedUri = request.url;
        return http.Response(_sampleLiraScopePayload, 200);
      });

      var now = DateTime.utc(2026, 12, 8, 13, 30);
      final ds = LiraScopeApiDataSource(
        client: client,
        clock: () => now,
      );

      final result = await ds.fetchLatestUsdRate(lang: 'en');

      expect(capturedUri?.path, '/api/v1/rates/latest');
      expect(capturedUri?.queryParameters['currencies'], 'USD');
      expect(capturedUri?.queryParameters['lang'], 'en');

      // Market quote: 154.50 / 154.75 / 155.00 New SYP == 15,450 / 15,475 / 15,500 Old SYP
      expect(result.market.buyCanonical, 15450);
      expect(result.market.midCanonical, 15475);
      expect(result.market.sellCanonical, 15500);
      expect(result.market.mid(SypDenomination.newSyp), 154.75);
      expect(result.market.mid(SypDenomination.oldSyp), 15475);

      // Central Bank quote: 134.00 / 134.50 / 135.00 New SYP == 13,400 / 13,450 / 13,500 Old SYP
      expect(result.centralBank, isNotNull);
      expect(result.centralBank!.buyCanonical, 13400);
      expect(result.centralBank!.midCanonical, 13450);
      expect(result.centralBank!.sellCanonical, 13500);
      expect(result.centralBank!.mid(SypDenomination.newSyp), 134.5);

      // Cooldown cache avoids duplicate HTTP hit within 60s
      await ds.fetchLatestUsdRate(lang: 'en');
      expect(requestCount, 1);

      // forceRefresh bypasses cooldown cache
      await ds.fetchLatestUsdRate(lang: 'en', forceRefresh: true);
      expect(requestCount, 2);

      // Advancing clock past 60s expires cache naturally
      now = now.add(const Duration(seconds: 65));
      await ds.fetchLatestUsdRate(lang: 'en');
      expect(requestCount, 3);
    });

    test('maps HTTP 429 rate-limit and malformed payloads cleanly', () async {
      final rateLimitClient = MockClient(
        (_) async => http.Response(
          jsonEncode({'error': 'Rate limit exceeded.', 'retryAfter': 45}),
          429,
        ),
      );
      final ds429 = LiraScopeApiDataSource(client: rateLimitClient);

      expect(
        () => ds429.fetchLatestUsdRate(),
        throwsA(
          isA<ExchangeRateApiException>()
              .having((e) => e.code, 'code', 'rate_limited')
              .having((e) => e.retryAfterSeconds, 'retryAfter', 45),
        ),
      );

      final badJsonClient = MockClient((_) async => http.Response('{}', 200));
      final dsBad = LiraScopeApiDataSource(client: badJsonClient);
      expect(
        () => dsBad.fetchLatestUsdRate(),
        throwsA(
          isA<ExchangeRateApiException>()
              .having((e) => e.code, 'code', 'parse'),
        ),
      );
    });
  });

  group('SypDenomination & AppFormatters (Old SYP <-> New SYP ÷100)', () {
    test('formats rates and balances accurately across Old and New SYP', () {
      expect(
        AppFormatters.formatRate(15000, sypDenomination: SypDenomination.oldSyp),
        '15,000',
      );
      expect(
        AppFormatters.formatRate(15000, sypDenomination: SypDenomination.newSyp),
        '150',
      );
      expect(
        AppFormatters.formatRate(15475, sypDenomination: SypDenomination.oldSyp),
        '15,475',
      );
      expect(
        AppFormatters.formatRate(15475, sypDenomination: SypDenomination.newSyp),
        '154.75',
      );

      expect(
        AppFormatters.formatSyp(
          150000,
          languageCode: 'en',
          sypDenomination: SypDenomination.oldSyp,
        ),
        '150,000 SYP',
      );
      expect(
        AppFormatters.formatSyp(
          150000,
          languageCode: 'en',
          sypDenomination: SypDenomination.newSyp,
        ),
        '1,500 SYP',
      );
      expect(
        AppFormatters.formatSyp(
          15475,
          languageCode: 'ar',
          sypDenomination: SypDenomination.newSyp,
        ),
        '154.75 ل.س',
      );
    });
  });

  group('AppSettingsController Live API & Denomination Lifecycle', () {
    test(
        'switches Manual <-> Live API preserving manual rate, switches Market <-> CBS, and resets cleanly on sign-out',
        () async {
      final client = MockClient(
        (_) async => http.Response(_sampleLiraScopePayload, 200),
      );
      final apiDs = LiraScopeApiDataSource(client: client);
      final liveRepo = LiveExchangeRateRepositoryImpl(apiDs);
      final fetchUseCase = FetchLiveExchangeRateUseCase(liveRepo);
      final repo = _FakeSettingsRepo();
      final connectivity = ConnectivityMonitor();

      final ctrl = AppSettingsController(
        repository: repo,
        connectivityMonitor: connectivity,
        fetchLiveExchangeRate: fetchUseCase,
      )..onInit();
      addTearDown(() {
        ctrl.onClose();
        connectivity.dispose();
      });

      ctrl.loadAccountScopedSettings('user_1');
      await ctrl.setDailyRate(14500);
      expect(ctrl.dailyRate, 14500);
      expect(ctrl.manualDailyRate, 14500);

      // Switch to New SYP globally
      await ctrl.setSypDenomination(SypDenomination.newSyp);
      expect(ctrl.sypDenomination, SypDenomination.newSyp);
      expect(AppFormatters.activeSypDenomination, SypDenomination.newSyp);
      expect(AppFormatters.formatRate(ctrl.dailyRate), '145');

      // Switch to Live API -> fetches LiraScope Market mid (15,475 canonical / 154.75 New)
      await ctrl.setExchangeRateMode(ExchangeRateMode.liveApi);
      expect(ctrl.isLiveApiMode, isTrue);
      expect(ctrl.dailyRate, 15475);
      expect(AppFormatters.formatRate(ctrl.dailyRate), '154.75');

      // Switch live feed source to Central Bank -> 13,450 canonical / 134.5 New
      await ctrl.setLiveFeedSource(ExchangeRateFeedSource.centralBank);
      expect(ctrl.dailyRate, 13450);
      expect(AppFormatters.formatRate(ctrl.dailyRate), '134.5');

      // Switch back to Manual -> restores user's exact 14,500 manual rate!
      await ctrl.setExchangeRateMode(ExchangeRateMode.manual);
      expect(ctrl.isLiveApiMode, isFalse);
      expect(ctrl.dailyRate, 14500);

      // Sign-out resets all account-scoped state back to clean defaults
      ctrl.resetAccountScopedSettings();
      expect(ctrl.sypDenomination, SypDenomination.oldSyp);
      expect(AppFormatters.activeSypDenomination, SypDenomination.oldSyp);
      expect(ctrl.exchangeRateMode, ExchangeRateMode.manual);
      expect(ctrl.cachedLiveRate, isNull);
    });
  });
}

class _FakeSettingsRepo implements SettingsRepository {
  AppSettings _state = const AppSettings();

  @override
  AppSettings loadSettings({String? uid}) => _state;

  @override
  Future<void> saveLocale(Locale locale) async =>
      _state = _state.copyWith(locale: locale);

  @override
  Future<void> saveThemeMode(ThemeMode mode) async =>
      _state = _state.copyWith(themeMode: mode);

  @override
  Future<void> saveBalanceCurrency(CurrencyCode currency, {String? uid}) async =>
      _state = _state.copyWith(balanceCurrency: currency);

  @override
  Future<void> saveDailyRate(double rate, {String? uid}) async =>
      _state = _state.copyWith(dailyRate: rate);

  @override
  Future<void> saveManualDailyRate(double rate, {String? uid}) async =>
      _state = _state.copyWith(manualDailyRate: rate);

  @override
  Future<void> saveSypDenomination(SypDenomination unit, {String? uid}) async =>
      _state = _state.copyWith(sypDenomination: unit);

  @override
  Future<void> saveExchangeRateMode(
    ExchangeRateMode mode, {
    String? uid,
  }) async =>
      _state = _state.copyWith(exchangeRateMode: mode);

  @override
  Future<void> saveLiveFeedSource(
    ExchangeRateFeedSource source, {
    String? uid,
  }) async =>
      _state = _state.copyWith(liveFeedSource: source);

  @override
  Future<void> saveCachedLiveRate(
    LiveExchangeRateEntity rate, {
    String? uid,
  }) async =>
      _state = _state.copyWith(cachedLiveRate: () => rate);
}
