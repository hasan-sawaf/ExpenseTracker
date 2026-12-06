# Architecture Guide — Clean Architecture + MVVM (GetX + GoRouter)

## Layer Responsibilities

```text
Presentation (MVVM: Views + GetX Controllers + GoRouter Auth-Guarded Shell)
        │
        ▼
Domain (Pure Dart: Entities, Repository Interfaces, UseCases)
        ▲
        │ (implements)
Data (Cloud Firestore, Firebase Auth, SecureStorageService, SharedPreferences)
```

### 1. Core (`lib/core/`)
- `constants/app_constants.dart` — Exchange rate defaults (`15000`), steppers (`±500`), debounce (`250ms`), breakpoints (`640 / 960 / 1120`), storage keys.
- `di/app_bindings.dart` — GetX dependency injection (`Get.put` / `Get.find`) for services, data sources, repositories, use cases, controllers, and `GoRouter`.
- `router/app_router.dart` — `GoRouter` guarded by `AuthController.routerRefreshNotifier` (`/onboarding`, `/login`, `/register`, `/forgot-password`, and `StatefulShellRoute.indexedStack` for `/overview`, `/add`, `/transactions`).
- `security/secure_storage_service.dart` — Hardware-backed encrypted storage (`flutter_secure_storage`) for auth session tokens and sensitive runtime values.
- `config/env_config.dart` — Loads environment variables from `.env` via `flutter_dotenv`.
- `error/` — `AppException` (Data layer) and `Failure` (Domain/Presentation).
- `l10n/` — ARB bilingual files (`app_en.arb`, `app_ar.arb`) + generated `AppLocalizations` (zero backend brand leaks).
- `theme/` — `AppTheme` (Light/Dark + muted gray hint styles), `GlassThemeTokens`, `CategoryStyles` (13 categories).
- `utils/` — `CurrencyCalculator` and `AppFormatters` (USD, SYP, compact chart axes, Levantine Arabic months).
- `widgets/` — Liquid Glass design system (`AmbientBackground`, `GlassCard`, `GlassTextField`, `GlassSegmentedControl`, `GlassPillButton`, `LtrNumberText`, `showAppToast`).

### 2. Features (`lib/features/`)

| Feature | ViewModel (GetX) | Key Responsibilities |
| :--- | :--- | :--- |
| `onboarding` | `AuthController` (`hasSeenOnboarding`) | 3-screen illustrated Liquid Glass onboarding (`assets/onboarding/slide_1..3.png`) with EN/AR toggle & Skip |
| `auth` | `AuthController` | Email/Password Login, Register, Forgot Password, persistent sessions across restarts, `AuthErrorMapper` (clean localized errors), `AccountPreferencesSheet` |
| `settings` | `AppSettingsController` | Theme, EN/AR locale, display currency (`both/USD/SYP`), daily rate (`±500` via `ExchangeRateSheet`), connectivity status, per-user profile sync |
| `navigation` | `GoRouter` (`StatefulNavigationShell`) | Single uncluttered 60px top header (Greeting + Rate Chip + Avatar Pill), Desktop Glass Sidebar, and Mobile Floating Glass Bottom Bar (`AppShellView`) |
| `transactions` | Shared Clean Core | Pure domain entities, `TransactionRepository`, `ComputeMonthlySummaryUseCase`, `FilterTransactionsUseCase`, `ValidateTransactionUseCase`, CRUD/Conversion UseCases, `FirestoreTransactionDataSource` (`users/{uid}/transactions/{txId}`), `LocalUserTransactionDataSource` |
| `overview` | `OverviewController` | Per-user 6-month reactive stream, centered Month Picker sheet, Unified Hero Balance Card, Quick-Add row, 2-Column Cash Wallets strip, `fl_chart` Daily/6-Month Cash Flow, Category Donut + drill-down, USD Conversions panel |
| `add_edit_transaction` | `TransactionFormController` | Hero Amount Card with inline USD/SYP & expandable rate editor, 1-tap visual category grid, `GlassTextField` inputs, Today/Yesterday/Date pills, animated immediate USD→SYP conversion box, Recent Entries |
| `transaction_history` | `TransactionsController` | 250ms debounced `GlassTextField` search, `TransactionFiltersSheet`, 3-column summary card, date-grouped rows (`Today` / `Yesterday` / Date), tap-to-open `TransactionDetailSheet` |
| `conversions` | `ConversionController` | Convert USD Income → SYP bottom sheet (`GlassTextField`), quick `%`, live SYP preview, atomic add/delete recorded conversions |
