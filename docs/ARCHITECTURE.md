# Architecture Guide — Clean Architecture + MVVM (GetX + GoRouter)

## Layer Responsibilities

```text
Presentation (MVVM: Views + GetX Controllers + GoRouter Shell)
        │
        ▼
Domain (Pure Dart: Entities, Repository Interfaces, UseCases)
        ▲
        │ (implements)
Data (Firebase Data Connect SDK, Firebase Auth, SharedPreferences)
```

### 1. Core (`lib/core/`)
- `constants/app_constants.dart` — Exchange rate defaults (`15000`), steppers (`±500`), debounce (`250ms`), breakpoints (`640 / 960 / 1120`), storage keys.
- `di/app_bindings.dart` — GetX dependency injection (`Get.put` / `Get.find`).
- `router/app_router.dart` — `GoRouter` with `StatefulShellRoute.indexedStack` (`/overview`, `/add`, `/transactions`).
- `error/` — `AppException` (Data layer) and `Failure` (Domain/Presentation).
- `l10n/` — ARB bilingual files (`app_en.arb`, `app_ar.arb`) + generated `AppLocalizations`.
- `theme/` — `AppTheme` (Light/Dark), `GlassThemeTokens`, `CategoryStyles` (13 categories).
- `utils/` — `CurrencyCalculator` and `AppFormatters` (USD, SYP, compact chart axes, Levantine Arabic months).
- `widgets/` — Liquid Glass design system (`AmbientBackground`, `GlassCard`, `GlassSegmentedControl`, `GlassPillButton`, `AnimatedThemeToggle`, `AnimatedLangToggle`, `LtrNumberText`, `showAppToast`).

### 2. Features (`lib/features/`)

| Feature | ViewModel (GetX) | Key Responsibilities |
| :--- | :--- | :--- |
| `auth` | `AuthController` | Firebase Auth reactive session, auto anonymous sign-in, email/password link/sign-in (`AuthAccountSheet`) |
| `settings` | `AppSettingsController` | Theme, EN/AR locale, display currency (`both/USD/SYP`), daily rate (`±500`), connectivity status, remote profile sync |
| `navigation` | `GoRouter` (`StatefulNavigationShell`) | Adaptive Desktop Glass Sidebar / Mobile Floating Glass Bottom Bar + Global Topbar (`AppShellView`) |
| `transactions` | Shared Clean Core | Pure domain entities, `TransactionRepository`, `ComputeMonthlySummaryUseCase`, `FilterTransactionsUseCase`, `ValidateTransactionUseCase`, CRUD/Conversion UseCases, `DataConnectTransactionDataSource`, `InMemoryTransactionDataSource` |
| `overview` | `OverviewController` | 6-month reactive stream, month navigation, 4 KPI cards, Cash Wallets, `fl_chart` Daily/6-Month Cash Flow, Category Donut + drill-down, USD Conversions panel |
| `add_edit_transaction` | `TransactionFormController` | Create & Edit forms, live equivalent preview, conditional immediate USD→SYP conversion (`25/50/100%`), Recent Entries card |
| `transaction_history` | `TransactionsController` | 250ms GetX `debounce` search, multi-category/currency/date/USD-range filters, presets, sort, Filtered Summary strip, Overview drill-down |
| `conversions` | `ConversionController` | Convert USD Income → SYP bottom sheet, quick `%`, live SYP preview, add/delete recorded conversions |
