import 'package:expense_tracker/features/settings/data/datasources/lirascope_api_datasource.dart';
import 'package:expense_tracker/features/settings/domain/entities/exchange_rate_entities.dart';
import 'package:expense_tracker/features/settings/domain/repositories/live_exchange_rate_repository.dart';

class LiveExchangeRateRepositoryImpl implements LiveExchangeRateRepository {
  const LiveExchangeRateRepositoryImpl(this._apiDataSource);

  final LiraScopeApiDataSource _apiDataSource;

  @override
  Future<LiveExchangeRateEntity> fetchLatestUsdRate({
    String lang = 'en',
    bool forceRefresh = false,
  }) {
    return _apiDataSource.fetchLatestUsdRate(
      lang: lang,
      forceRefresh: forceRefresh,
    );
  }
}
