import 'package:expense_tracker/core/error/exceptions.dart';
import 'package:expense_tracker/features/settings/domain/entities/exchange_rate_entities.dart';

/// Serialization & API-response mapper for [LiveExchangeRateEntity].
///
/// LiraScope's `/api/v1/rates/latest` returns redenominated **New SYP** values
/// (e.g. `154.75` mid = `15,475` Old SYP). This mapper converts incoming API
/// figures into exact canonical **Old SYP** (`× 100`) so the app can switch
/// losslessly between Old SYP and New SYP with zero precision drift.
abstract final class LiveExchangeRateModel {
  static LiveExchangeRateEntity fromApiJson(
    Map<String, dynamic> json, {
    DateTime? fetchedAtUtc,
  }) {
    final now = (fetchedAtUtc ?? DateTime.now()).toUtc();
    final topTimestamp = _parseUtc(json['timestampUtc']) ?? now;

    final effectiveList = _asMapList(json['effectiveRates']);
    final marketList = _asMapList(json['marketRates']);
    final cbsList = _asMapList(json['cbsRates']);

    final rawMarket = _findUsd(effectiveList) ?? _findUsd(marketList);
    if (rawMarket == null) {
      throw const ExchangeRateApiException(
        'USD rate missing from live API response.',
        code: 'parse',
      );
    }

    final marketQuote = _parseApiQuote(rawMarket, fallbackTime: topTimestamp);
    final rawCbs = _findUsd(cbsList);
    final cbsQuote = rawCbs != null
        ? _parseApiQuote(rawCbs, fallbackTime: topTimestamp)
        : null;

    return LiveExchangeRateEntity(
      currency: 'USD',
      market: marketQuote,
      centralBank: cbsQuote,
      timestampUtc: topTimestamp,
      fetchedAtUtc: now,
    );
  }

  static Map<String, dynamic> toCacheJson(LiveExchangeRateEntity entity) {
    return <String, dynamic>{
      'currency': entity.currency,
      'timestampUtc': entity.timestampUtc.toUtc().toIso8601String(),
      'fetchedAtUtc': entity.fetchedAtUtc.toUtc().toIso8601String(),
      'market': _quoteToJson(entity.market),
      if (entity.centralBank != null)
        'centralBank': _quoteToJson(entity.centralBank!),
    };
  }

  static LiveExchangeRateEntity? fromCacheJson(Map<dynamic, dynamic>? raw) {
    if (raw == null) return null;
    try {
      final marketMap = raw['market'];
      if (marketMap is! Map) return null;
      final market = _quoteFromCacheJson(marketMap);
      if (market == null) return null;

      final cbsMap = raw['centralBank'];
      final cbs = cbsMap is Map ? _quoteFromCacheJson(cbsMap) : null;

      final now = DateTime.now().toUtc();
      return LiveExchangeRateEntity(
        currency: (raw['currency'] as String?) ?? 'USD',
        market: market,
        centralBank: cbs,
        timestampUtc: _parseUtc(raw['timestampUtc']) ?? market.timestampUtc,
        fetchedAtUtc: _parseUtc(raw['fetchedAtUtc']) ?? now,
      );
    } catch (_) {
      return null;
    }
  }

  static ExchangeRateQuote _parseApiQuote(
    Map<String, dynamic> map, {
    required DateTime fallbackTime,
  }) {
    final buyNew = _asPositiveDouble(map['buy']);
    final sellNew = _asPositiveDouble(map['sell']);
    final midNew = _asPositiveDouble(map['mid']) ??
        ((buyNew != null && sellNew != null) ? (buyNew + sellNew) / 2.0 : null);

    if (midNew == null || midNew <= 0) {
      throw const ExchangeRateApiException(
        'Invalid numeric quote in live API response.',
        code: 'parse',
      );
    }

    final resolvedBuy = buyNew ?? midNew;
    final resolvedSell = sellNew ?? midNew;

    return ExchangeRateQuote(
      buyCanonical: SypDenomination.newSyp.toCanonical(resolvedBuy),
      sellCanonical: SypDenomination.newSyp.toCanonical(resolvedSell),
      midCanonical: SypDenomination.newSyp.toCanonical(midNew),
      timestampUtc: _parseUtc(map['timestampUtc']) ?? fallbackTime,
    );
  }

  static Map<String, dynamic> _quoteToJson(ExchangeRateQuote quote) {
    return <String, dynamic>{
      'buyCanonical': quote.buyCanonical,
      'sellCanonical': quote.sellCanonical,
      'midCanonical': quote.midCanonical,
      'timestampUtc': quote.timestampUtc.toUtc().toIso8601String(),
    };
  }

  static ExchangeRateQuote? _quoteFromCacheJson(Map<dynamic, dynamic> map) {
    final buy = _asPositiveDouble(map['buyCanonical']);
    final sell = _asPositiveDouble(map['sellCanonical']);
    final mid = _asPositiveDouble(map['midCanonical']);
    if (buy == null || sell == null || mid == null) return null;
    return ExchangeRateQuote(
      buyCanonical: buy,
      sellCanonical: sell,
      midCanonical: mid,
      timestampUtc: _parseUtc(map['timestampUtc']) ?? DateTime.now().toUtc(),
    );
  }

  static List<Map<String, dynamic>> _asMapList(Object? raw) {
    if (raw is! List) return const [];
    return raw
        .whereType<Map<dynamic, dynamic>>()
        .map((m) => Map<String, dynamic>.from(m))
        .toList();
  }

  static Map<String, dynamic>? _findUsd(List<Map<String, dynamic>> list) {
    for (final item in list) {
      final code = (item['currency'] as String?)?.trim().toUpperCase();
      if (code == 'USD') return item;
    }
    return null;
  }

  static double? _asPositiveDouble(Object? raw) {
    if (raw is num && raw.isFinite && raw > 0) return raw.toDouble();
    if (raw is String) {
      final parsed = double.tryParse(raw.trim());
      if (parsed != null && parsed.isFinite && parsed > 0) return parsed;
    }
    return null;
  }

  static DateTime? _parseUtc(Object? raw) {
    if (raw is! String || raw.trim().isEmpty) return null;
    return DateTime.tryParse(raw.trim())?.toUtc();
  }
}
