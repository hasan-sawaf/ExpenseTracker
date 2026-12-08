import 'package:expense_tracker/features/settings/domain/entities/exchange_rate_entities.dart';
import 'package:expense_tracker/features/settings/domain/repositories/live_exchange_rate_repository.dart';

/// Fetches the latest live USD -> SYP quote (Market & Central Bank) from the
/// configured public exchange-rate repository.
class FetchLiveExchangeRateUseCase {
  const FetchLiveExchangeRateUseCase(this._repository);

  final LiveExchangeRateRepository _repository;

  Future<LiveExchangeRateEntity> call({
    String lang = 'en',
    bool forceRefresh = false,
  }) {
    return _repository.fetchLatestUsdRate(
      lang: lang,
      forceRefresh: forceRefresh,
    );
  }
}
