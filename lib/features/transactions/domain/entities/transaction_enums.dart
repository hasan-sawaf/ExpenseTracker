/// Core domain enums for Money Tracker.
enum TransactionType {
  expense('expense'),
  income('income');

  const TransactionType(this.value);
  final String value;

  static TransactionType fromValue(String? raw) =>
      raw == 'income' ? TransactionType.income : TransactionType.expense;
}

enum CurrencyCode {
  usd('USD'),
  syp('SYP');

  const CurrencyCode(this.value);
  final String value;

  static CurrencyCode fromValue(String? raw) =>
      raw?.toUpperCase() == 'SYP' ? CurrencyCode.syp : CurrencyCode.usd;
}

enum DisplayCurrencyMode {
  both('both'),
  usd('USD'),
  syp('SYP');

  const DisplayCurrencyMode(this.value);
  final String value;

  static DisplayCurrencyMode fromValue(String? raw) {
    return switch (raw) {
      'USD' => DisplayCurrencyMode.usd,
      'SYP' => DisplayCurrencyMode.syp,
      _ => DisplayCurrencyMode.both,
    };
  }
}

enum TransactionCategory {
  food('food'),
  transport('transport'),
  utilities('utilities'),
  entertainment('entertainment'),
  shopping('shopping'),
  health('health'),
  education('education'),
  salary('salary'),
  freelance('freelance'),
  business('business'),
  gift('gift'),
  investment('investment'),
  other('other');

  const TransactionCategory(this.value);
  final String value;

  static const List<TransactionCategory> expenseCategories = [
    food,
    transport,
    utilities,
    entertainment,
    shopping,
    health,
    education,
    other,
  ];

  static const List<TransactionCategory> incomeCategories = [
    salary,
    freelance,
    business,
    gift,
    investment,
    other,
  ];

  static List<TransactionCategory> forType(TransactionType type) =>
      type == TransactionType.income ? incomeCategories : expenseCategories;

  static TransactionCategory fromValue(String? raw) {
    final normalized = raw?.trim().toLowerCase();
    return TransactionCategory.values.firstWhere(
      (c) => c.value == normalized,
      orElse: () => TransactionCategory.other,
    );
  }
}

enum TransactionSort {
  dateDesc('date_desc'),
  dateAsc('date_asc'),
  amountDesc('amount_desc'),
  amountAsc('amount_asc');

  const TransactionSort(this.value);
  final String value;

  static TransactionSort fromValue(String? raw) {
    return TransactionSort.values.firstWhere(
      (s) => s.value == raw,
      orElse: () => TransactionSort.dateDesc,
    );
  }
}

enum CashFlowMode { daily, monthly }

enum DatePreset { all, today, week, month, custom }
