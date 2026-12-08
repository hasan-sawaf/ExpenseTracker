import 'package:expense_tracker/features/settings/domain/entities/exchange_rate_entities.dart';

/// Pure domain contract for fetching live USD <-> SYP exchange rates.
abstract interface class LiveExchangeRateRepository {
  Future<LiveExchangeRateEntity> fetchLatestUsdRate({
    String lang = 'en',
    bool forceRefresh = false,
  });
}
