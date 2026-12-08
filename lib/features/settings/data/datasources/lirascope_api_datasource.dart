import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:expense_tracker/core/error/exceptions.dart';
import 'package:expense_tracker/features/settings/data/models/live_exchange_rate_model.dart';
import 'package:expense_tracker/features/settings/domain/entities/exchange_rate_entities.dart';
import 'package:http/http.dart' as http;

/// Public REST data source for the LiraScope Syrian Pound Exchange Rate API.
///
/// Endpoint: `GET https://lirascope.syria-cloud.sy/api/v1/rates/latest?currencies=USD&lang={lang}`
/// - Public endpoint (no API key required; `60 req/min` per IP).
/// - Applies a short in-memory cooldown cache ([cacheTtl]) unless `forceRefresh`
///   is requested, protecting against unnecessary rapid requests.
class LiraScopeApiDataSource {
  LiraScopeApiDataSource({
    http.Client? client,
    this.baseUrl = defaultBaseUrl,
    this.timeout = const Duration(seconds: 10),
    this.cacheTtl = const Duration(seconds: 60),
    DateTime Function()? clock,
  })  : _client = client ?? http.Client(),
        _ownsClient = client == null,
        _clock = clock ?? _defaultClock;

  static const String defaultBaseUrl = 'https://lirascope.syria-cloud.sy/api/v1';

  final http.Client _client;
  final bool _ownsClient;
  final String baseUrl;
  final Duration timeout;
  final Duration cacheTtl;
  final DateTime Function() _clock;

  LiveExchangeRateEntity? _memoryCache;

  static DateTime _defaultClock() => DateTime.now().toUtc();

  Future<LiveExchangeRateEntity> fetchLatestUsdRate({
    String lang = 'en',
    bool forceRefresh = false,
  }) async {
    final now = _clock().toUtc();
    final cached = _memoryCache;
    if (!forceRefresh &&
        cached != null &&
        now.difference(cached.fetchedAtUtc) < cacheTtl) {
      return cached;
    }

    final normalizedLang = lang.trim().toLowerCase() == 'ar' ? 'ar' : 'en';
    final uri = Uri.parse('$baseUrl/rates/latest').replace(
      queryParameters: <String, String>{
        'currencies': 'USD',
        'lang': normalizedLang,
      },
    );

    http.Response response;
    try {
      response = await _client.get(
        uri,
        headers: const <String, String>{
          'Accept': 'application/json',
        },
      ).timeout(timeout);
    } on TimeoutException {
      throw const ExchangeRateApiException(
        'Live exchange rate request timed out.',
        code: 'network',
      );
    } on SocketException {
      throw const ExchangeRateApiException(
        'No network connection available.',
        code: 'network',
      );
    } on http.ClientException {
      throw const ExchangeRateApiException(
        'Network client failed to reach exchange rate service.',
        code: 'network',
      );
    } catch (_) {
      throw const ExchangeRateApiException(
        'Unexpected network error while fetching exchange rate.',
        code: 'network',
      );
    }

    if (response.statusCode == 429) {
      int? retryAfter;
      try {
        final decoded = jsonDecode(response.body);
        if (decoded is Map && decoded['retryAfter'] is num) {
          retryAfter = (decoded['retryAfter'] as num).toInt();
        }
      } catch (_) {}
      throw ExchangeRateApiException(
        'Rate limit exceeded.',
        code: 'rate_limited',
        retryAfterSeconds: retryAfter,
      );
    }

    if (response.statusCode != 200) {
      throw ExchangeRateApiException(
        'Exchange rate service returned HTTP ${response.statusCode}.',
        code: 'server',
      );
    }

    try {
      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) {
        throw const ExchangeRateApiException(
          'Unexpected JSON root in exchange rate response.',
          code: 'parse',
        );
      }
      final entity = LiveExchangeRateModel.fromApiJson(
        decoded,
        fetchedAtUtc: now,
      );
      _memoryCache = entity;
      return entity;
    } on ExchangeRateApiException {
      rethrow;
    } catch (_) {
      throw const ExchangeRateApiException(
        'Failed to parse live exchange rate payload.',
        code: 'parse',
      );
    }
  }

  void clearMemoryCache() => _memoryCache = null;

  void dispose() {
    if (_ownsClient) {
      _client.close();
    }
  }
}
