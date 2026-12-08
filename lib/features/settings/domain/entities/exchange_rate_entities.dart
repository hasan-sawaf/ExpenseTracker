import 'package:equatable/equatable.dart';

/// SYP currency denomination across the entire application.
///
/// Internally, all SYP amounts and exchange rates are stored losslessly in
/// canonical **Old SYP** (`1 New SYP = 100 Old SYP`, analogous to storing USD
/// in cents). Switching between [oldSyp] and [newSyp] rescales display,
/// input, steppers, and live API quotes instantaneously with zero migration.
enum SypDenomination {
  oldSyp('old'),
  newSyp('new');

  const SypDenomination(this.value);
  final String value;

  static const double newSypFactor = 100.0;

  double get divisor => this == SypDenomination.newSyp ? newSypFactor : 1.0;

  bool get isNew => this == SypDenomination.newSyp;

  bool get allowsDecimals => isNew;

  /// Step increment in display units (`500` Old SYP / `5` New SYP).
  double get rateStepperStep => isNew ? 5.0 : 500.0;

  /// Minimum allowed rate in display units (`500` Old SYP / `5` New SYP).
  double get minStepperRate => isNew ? 5.0 : 500.0;

  /// Default placeholder rate string (`15,000` Old SYP / `150` New SYP).
  String get rateHint => isNew ? '150' : '15,000';

  /// Converts a canonical Old SYP value to the active display unit.
  double toDisplay(num canonicalOldSyp) => canonicalOldSyp.toDouble() / divisor;

  /// Converts a user-entered value in the active display unit back into
  /// canonical Old SYP (rounded to the nearest whole Old SYP).
  double toCanonical(num displayValue) =>
      (displayValue.toDouble() * divisor).roundToDouble();

  static SypDenomination fromValue(String? raw) =>
      raw?.trim().toLowerCase() == 'new'
          ? SypDenomination.newSyp
          : SypDenomination.oldSyp;
}

/// Active source mode for the app's USD <-> SYP exchange rate.
enum ExchangeRateMode {
  manual('manual'),
  liveApi('live_api');

  const ExchangeRateMode(this.value);
  final String value;

  bool get isLiveApi => this == ExchangeRateMode.liveApi;

  static ExchangeRateMode fromValue(String? raw) =>
      raw?.trim().toLowerCase() == 'live_api'
          ? ExchangeRateMode.liveApi
          : ExchangeRateMode.manual;
}

/// Live exchange-rate feed source returned by LiraScope.
enum ExchangeRateFeedSource {
  market('market'),
  centralBank('cbs');

  const ExchangeRateFeedSource(this.value);
  final String value;

  static ExchangeRateFeedSource fromValue(String? raw) =>
      raw?.trim().toLowerCase() == 'cbs'
          ? ExchangeRateFeedSource.centralBank
          : ExchangeRateFeedSource.market;
}

/// Single buy/mid/sell quote stored in canonical Old SYP per 1 USD.
class ExchangeRateQuote extends Equatable {
  const ExchangeRateQuote({
    required this.buyCanonical,
    required this.sellCanonical,
    required this.midCanonical,
    required this.timestampUtc,
  });

  final double buyCanonical;
  final double sellCanonical;
  final double midCanonical;
  final DateTime timestampUtc;

  double buy(SypDenomination unit) => unit.toDisplay(buyCanonical);
  double sell(SypDenomination unit) => unit.toDisplay(sellCanonical);
  double mid(SypDenomination unit) => unit.toDisplay(midCanonical);

  @override
  List<Object?> get props => [
        buyCanonical,
        sellCanonical,
        midCanonical,
        timestampUtc,
      ];
}

/// Live USD -> SYP exchange rate snapshot returned by the LiraScope API.
class LiveExchangeRateEntity extends Equatable {
  const LiveExchangeRateEntity({
    this.currency = 'USD',
    required this.market,
    this.centralBank,
    required this.timestampUtc,
    required this.fetchedAtUtc,
  });

  final String currency;
  final ExchangeRateQuote market;
  final ExchangeRateQuote? centralBank;
  final DateTime timestampUtc;
  final DateTime fetchedAtUtc;

  /// Returns the quote for [source], gracefully falling back to [market] if CBS
  /// is unavailable.
  ExchangeRateQuote quoteFor(ExchangeRateFeedSource source) {
    if (source == ExchangeRateFeedSource.centralBank && centralBank != null) {
      return centralBank!;
    }
    return market;
  }

  /// Canonical Old SYP mid rate for [source] (e.g., `15475.0` for `154.75` New SYP).
  double canonicalRateFor(ExchangeRateFeedSource source) =>
      quoteFor(source).midCanonical;

  @override
  List<Object?> get props => [
        currency,
        market,
        centralBank,
        timestampUtc,
        fetchedAtUtc,
      ];
}
