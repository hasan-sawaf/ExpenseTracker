# Core Domain Logic Specification

This document is the authoritative specification of the Money Tracker business logic ported from the original Node.js/MongoDB backend.

---

## 1. Dual-Currency Snapshot Calculation

Every transaction stores its entered `amount`, `currency` (`USD` or `SYP`), and `exchangeRate` (SYP per `$1` on that date), plus precomputed snapshots `amountUSD` and `amountSYP`:

- **When `currency == SYP`**:
  - `amountSYP = round2(amount)`
  - `amountUSD = round2(amount / exchangeRate)`
- **When `currency == USD`**:
  - `amountUSD = round2(amount)`
  - `amountSYP = round(amount * exchangeRate)`

Whenever `amount`, `currency`, or `exchangeRate` changes on update, `amountUSD` and `amountSYP` MUST be recomputed.

---

## 2. USD Income → SYP Cash Conversions

A `USD` income transaction (`type == income && currency == USD`) may have 0..N embedded `ConversionEntity` items:

- `usdAmount`: positive (`>= 0.01`), rounded to 2 decimals
- `exchangeRate`: positive (`> 0`) — actual rate used at the exchange office
- `sypAmount`: `round(usdAmount * exchangeRate)`
- `date`: UTC timestamp
- `notes`: optional trimmed string (`<= 200` chars)

### Invariants
1. Non-USD or expense transactions cannot hold conversions.
2. Total converted USD must never exceed the income's `amount`:
   $$\sum c.\text{usdAmount} \le \text{income.amount} + 0.001$$
3. `remainingUSD = max(0, round2(income.amount - convertedUSD))`.
4. Updating a USD income with existing conversions must not violate the cap or change its type/currency without handling conversions.

---

## 3. Monthly Summary & Cash Wallets

For a target UTC `(year, month)`:
- **Current Month Window**: `[DateTime.utc(year, month, 1), DateTime.utc(year, month + 1, 1))`
- **6-Month Trend Window**: `[DateTime.utc(year, month - 5, 1), DateTime.utc(year, month + 1, 1))`

### Accounting Totals
- `totalIncomeUSD`, `totalIncomeSYP`, `incomeCount`
- `totalSpentUSD`, `totalSpentSYP`, `expenseCount`
- `netBalanceUSD = totalIncomeUSD - totalSpentUSD`
- `netBalanceSYP = totalIncomeSYP - totalSpentSYP`
- `spentPercentage = totalIncomeUSD > 0 ? round1((totalSpentUSD / totalIncomeUSD) * 100) : null`

### Real Physical Cash Wallets
- `usdIncomeTotal` = sum of `tx.amount` for USD incomes
- `sypIncomeTotal` = sum of `tx.amount` for SYP incomes
- `convertedUSD` = sum of `c.usdAmount` across all USD incomes in the month
- `convertedSYP` = sum of `c.sypAmount` across all USD incomes in the month
- `usdExpensesTotal` = sum of `tx.amount` for USD expenses
- `sypExpensesTotal` = sum of `tx.amount` for SYP expenses
- **`walletUSD`** = `usdIncomeTotal - convertedUSD - usdExpensesTotal`
- **`walletSYP`** = `sypIncomeTotal + convertedSYP - sypExpensesTotal`
- **`remainingUnconvertedUSD`** = `usdIncomeTotal - convertedUSD`

### Time Series & Breakdowns
- `dailyFlow`: contiguous `1..daysInMonth` zero-filled entries (`day`, `isoDate`, `incomeUSD`, `spentUSD`, `incomeSYP`, `spentSYP`)
- `monthlyTrend`: contiguous 6 months ending at `(year, month)` (`year`, `month`, `incomeUSD`, `spentUSD`, `netUSD`, `incomeSYP`, `spentSYP`, `netSYP`)
- `expenseByCategory` & `incomeByCategory`: grouped by category, sorted descending by `totalUSD`

---

## 4. Filtering, Search, Sorting & Filtered Summary

All filters combine with logical `AND`:
- `type`: `null` (all), `expense`, `income`
- `categories`: multi-select `Set<TransactionCategory>`
- `currency`: `null` (all), `USD`, `SYP`
- `search`: case-insensitive substring match in `title` OR `notes` (debounced `250ms`)
- `startDate` / `endDate`: inclusive UTC day boundaries (`00:00:00.000` to `23:59:59.999`)
- `minAmountUSD` / `maxAmountUSD`: inclusive USD range
- `sort`: `dateDesc` (tie-break `createdAt` desc), `dateAsc`, `amountDesc`, `amountAsc`

Returns both the matched list and its `FilteredSummaryEntity` (`totalIncomeUSD/SYP`, `totalSpentUSD/SYP`, `netBalanceUSD/SYP`).
