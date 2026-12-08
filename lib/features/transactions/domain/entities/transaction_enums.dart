/// Core domain enums for ExpenseTracker.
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

/// Income source categories (expenses use a free-form title instead of a category).
enum TransactionCategory {
  salary('salary'),
  gift('gift'),
  other('other');

  const TransactionCategory(this.value);
  final String value;

  static const List<TransactionCategory> incomeCategories = [
    salary,
    gift,
    other,
  ];

  /// Maps stored strings safely; any legacy category gracefully maps to [other].
  static TransactionCategory fromValue(String? raw) {
    final normalized = raw?.trim().toLowerCase();
    return switch (normalized) {
      'salary' => TransactionCategory.salary,
      'gift' => TransactionCategory.gift,
      _ => TransactionCategory.other,
    };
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

/// Time horizon for Overview analytics & Net Balance aggregation.
enum BalancePeriodScope { month, year, allTime }

enum DatePreset { all, today, week, month, custom }
