# AGENTS.md — AI Agent Guide for Money Tracker (ExpenseTracker)

Read this file first before modifying code in this repository. It defines the architecture boundaries, business logic invariants, UI standards, and Firebase Data Connect workflow.

---

## 1. Project Overview

**Money Tracker (`expense_tracker`)** is a dual-currency (**USD ⇄ SYP**) personal finance Flutter app featuring:
- Daily fluctuating `USD → SYP` exchange rates (`1$ = 15,000 SYP` default, `±500` stepper)
- Partial/full **USD Income → SYP Cash Conversions** at actual exchange-office rates
- Real **Physical Cash Wallets** (`USD Cash` vs `SYP Cash`) alongside accounting **Net Balance**
- Bilingual **English (LTR)** and **Arabic (RTL)** support with Levantine Arabic month names
- **iOS Liquid Glass** light & dark visual design system (`fl_chart` + `lucide_icons_flutter`)
- **Firebase Auth + Firebase Data Connect (PostgreSQL + GraphQL SDK)** backend on project `your-firebase-project-id`

### Documentation Index
- [`docs/ARCHITECTURE.md`](docs/ARCHITECTURE.md) — Clean Architecture + MVVM + GetX + GoRouter contracts
- [`docs/DOMAIN_LOGIC.md`](docs/DOMAIN_LOGIC.md) — Dual-currency formulas, Cash Wallet math, and filter/summary rules
- [`docs/UI_DESIGN_SYSTEM.md`](docs/UI_DESIGN_SYSTEM.md) — Liquid Glass tokens, Light/Dark palettes, charts, and screen specs
- [`docs/FIREBASE_SETUP.md`](docs/FIREBASE_SETUP.md) — Connected Firebase project, Data Connect schema, emulator & deploy guide

---

## 2. Non-Negotiable Architecture Rules (Clean Architecture + MVVM + GetX + GoRouter)

1. **Strict Dependency Rule**:
   - `presentation/` → depends on `domain/` and `GetX` controllers (never directly on `firebase_data_connect` generated DTOs or `data/` models).
   - `data/` → implements `domain/` repository interfaces via `DataConnectTransactionDataSource` (PostgreSQL/GraphQL) and `LocalSettingsDataSource`.
   - `domain/` → **pure Dart** (`entities/`, `repositories/`, `usecases/`). Never import Firebase packages or Flutter widgets in `features/transactions/domain/`.
2. **MVVM + GetX Mapping**:
   - **Model**: Pure domain entities + UseCases (`ComputeMonthlySummaryUseCase`, `FilterTransactionsUseCase`, `ValidateTransactionUseCase`, CRUD/Conversion UseCases).
   - **ViewModel**: `GetxController` using `Rx` observables, `debounce` / `ever` workers, and stream subscriptions.
   - **View**: Declarative Flutter widgets reacting via `Obx(...)`. Never place business math or database calls inside views.
3. **Dependency Injection (`GetX`)**:
   - All services, data sources, repositories, use cases, and controllers are registered in `lib/core/di/app_bindings.dart` via `Get.put(...)` and resolved with `Get.find<T>()`.
4. **Navigation (`GoRouter`)**:
   - All routes are centralized in `lib/core/router/app_router.dart` using `StatefulShellRoute.indexedStack` (`/overview`, `/add`, `/transactions`). Always use `GoRouter` (`context.go(...)`) for route navigation—never `Get.to(...)`.

---

## 3. Core Domain Invariants (Never Violate)

1. **Dual-Currency Snapshot on Write**: Always compute `amountUSD` and `amountSYP` through `CurrencyCalculator.calculate(...)` on create and update.
2. **Conversion Eligibility**: Conversions apply **only** to `type == TransactionType.income && currency == CurrencyCode.usd`.
3. **Conversion Balance Cap**: $\sum \text{conversions.usdAmount} \le \text{income.amount} + 0.001$ (enforced in `ValidateTransactionUseCase` + server-side `@transaction`/`@check` in `mutations.gql`).
4. **Accounting Net Balance ≠ Physical Cash Wallets**:
   - `walletUSD = usdIncomeTotal - convertedUSD - usdExpensesTotal`
   - `walletSYP = sypIncomeTotal + convertedSYP - sypExpensesTotal`
5. **UTC Consistency**: Store and aggregate transaction dates in UTC (`DateTime.toUtc()`).

---

## 4. UI & Localization Standards

- **Liquid Glass**: Use `context.glass` (`GlassThemeTokens`), `GlassCard`, `GlassSegmentedControl`, `GlassPillButton`, and `AmbientBackground`.
- **Flutter 3.50+ Material Import**: Import `package:material_ui/material_ui.dart` instead of deprecated `package:flutter/material.dart`.
- **Icons**: Use `lucide_icons_flutter` (`LucideIcons.*`) matching `CategoryStyles`.
- **RTL & Numeric Isolation**: Always wrap signed amounts, percentages, and rates in `LtrNumberText`.
- **Localization**: Add user-facing strings to both `lib/core/l10n/app_en.arb` and `lib/core/l10n/app_ar.arb`, then run `flutter gen-l10n`.

---

## 5. Secrets, `.env`, Secure Storage & Firebase Data Connect

- **Environment Secrets (`.env` / `.env.example`)**:
  - All API keys, Firebase project IDs, App IDs, and emulator ports live in `.env` (gitignored) and are loaded via `EnvConfig` (`lib/core/config/env_config.dart`).
  - `lib/firebase_options.dart` reads dynamically from `EnvConfig`—**never hardcode API keys or secrets in Dart files**.
  - Never commit `.env`, `android/app/google-services.json`, or `ios/Runner/GoogleService-Info.plist`.
- **Encrypted Secure Storage (`SecureStorageService`)**:
  - Use `Get.find<SecureStorageService>()` (`lib/core/security/secure_storage_service.dart`, backed by `flutter_secure_storage`) for sensitive runtime tokens, auth session tokens, or private keys—never `SharedPreferences`.
- **Firebase Data Connect**:
  - Schema & Operations: `dataconnect/schema/schema.gql`, `dataconnect/connector/queries.gql`, `dataconnect/connector/mutations.gql`.
  - After editing `.gql` files, regenerate the Dart SDK:
    ```powershell
    npx -y firebase-tools@latest dataconnect:sdk:generate
    ```
  - Local emulator development:
    ```powershell
    npx -y firebase-tools@latest emulators:start --only auth,dataconnect
    flutter run --dart-define=USE_FIREBASE_EMULATOR=true
    ```

---

## 6. Verification Checklist

```powershell
flutter gen-l10n
flutter analyze
flutter test
```
