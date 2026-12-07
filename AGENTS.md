# AGENTS.md — AI Agent Guide for Money Tracker (ExpenseTracker)

Read this file first before modifying code in this repository. It defines the architecture boundaries, authentication & per-user authorization guarantees, business logic invariants, and UI/UX standards.

---

## 1. Project Overview

**Money Tracker (`expense_tracker`)** is a dual-currency (**USD ⇄ SYP**) personal finance Flutter app featuring:
- **3-Screen Illustrated Onboarding** with bilingual (`EN` / `العربية`) switching on first launch
- **Full Account Authentication & Persistent Sessions** (Email/Password registration, login, password reset, persistent login across app restarts until explicit Sign Out, and strict per-user data isolation)
- Daily fluctuating `USD → SYP` exchange rates (`1$ = 15,000 SYP` default, `±500` stepper)
- Partial/full **USD Income → SYP Cash Conversions** at actual exchange-office rates
- Real **Physical Cash Wallets** (`USD Cash` vs `SYP Cash`) alongside accounting **Net Balance**
- Bilingual **English (LTR)** and **Arabic (RTL)** support with Levantine Arabic month names
- **Mobile-first iOS Liquid Glass** light & dark visual design system (`fl_chart` + `lucide_icons_flutter`)
- **Cloud Firestore (`users/{uid}/transactions/{txId}`) + Firebase Auth** backend (configured via `.env` and `.firebaserc`) with offline encrypted Hive storage and hardened `firestore.rules` (plus per-user persistent local fallback on desktop/unconfigured platforms)

### Documentation Index
- [`docs/ARCHITECTURE.md`](docs/ARCHITECTURE.md) — Clean Architecture + MVVM + GetX + GoRouter contracts & auth guards
- [`docs/DOMAIN_LOGIC.md`](docs/DOMAIN_LOGIC.md) — Dual-currency formulas, Cash Wallet math, and filter/summary rules
- [`docs/UI_DESIGN_SYSTEM.md`](docs/UI_DESIGN_SYSTEM.md) — Liquid Glass tokens, `GlassTextField`, Light/Dark palettes, and redesigned screen specs
- [`docs/FIREBASE_SETUP.md`](docs/FIREBASE_SETUP.md) — Cloud backend setup, `.env`, `flutter_secure_storage`, and `firestore.rules` deployment

---

## 2. Non-Negotiable Architecture Rules (Clean Architecture + MVVM + GetX + GoRouter)

1. **Strict Dependency Rule**:
   - `presentation/` → depends on `domain/` and `GetX` controllers (never directly on Firestore snapshots or `data/` models).
   - `data/` → implements `domain/` repository interfaces via `FirestoreTransactionDataSource` (cloud) and `LocalUserTransactionDataSource` (per-user persistent local fallback).
   - `domain/` → **pure Dart** (`entities/`, `repositories/`, `usecases/`). Never import Firebase packages or Flutter widgets in `features/transactions/domain/`.
2. **MVVM + GetX Mapping**:
   - **Model**: Pure domain entities (`AppUser`, `TransactionEntity`, `ConversionEntity`, `MonthlySummaryEntity`) + UseCases.
   - **ViewModel**: `GetxController` using `Rx` observables, `debounce` / `ever` workers, and reactive streams.
   - **View**: Declarative Flutter widgets reacting via `Obx(...)`. Never place business math or database calls inside views.
3. **Dependency Injection (`GetX`)**:
   - All services, data sources, repositories, use cases, controllers, and `GoRouter` are registered in `lib/core/di/app_bindings.dart` via `Get.put(...)` and resolved with `Get.find<T>()`.
4. **Navigation & Auth Guards (`GoRouter`)**:
   - Centralized in `lib/core/router/app_router.dart` with `refreshListenable: authController.routerRefreshNotifier`.
   - Routes: `/onboarding`, `/login`, `/register`, `/forgot-password`, and `StatefulShellRoute.indexedStack` (`/overview`, `/add`, `/transactions`).
   - Always use `GoRouter` (`context.go(...)` / `context.push(...)`) — never `Get.to(...)`.
5. **Per-User Data Isolation**:
   - Every transaction read/write is scoped strictly to `users/{uid}/transactions/{txId}` (cloud) or `${prefLocalTransactionsPrefix}$uid` (local).
   - `OverviewController` and `TransactionsController` immediately cancel streams and clear all in-memory state when `authController.user` becomes `null`.

---

## 3. Core Domain Invariants (Never Violate)

1. **Dual-Currency Snapshot on Write**: Always compute `amountUSD` and `amountSYP` through `CurrencyCalculator.calculate(...)` on create and update.
2. **Conversion Eligibility**: Conversions apply **only** to `type == TransactionType.income && currency == CurrencyCode.usd`.
3. **Conversion Balance Cap**: $\sum \text{conversions.usdAmount} \le \text{income.amount} + 0.001$ (enforced in `ValidateTransactionUseCase` and atomically inside `FirestoreTransactionDataSource.runTransaction`).
4. **Accounting Net Balance ≠ Physical Cash Wallets**:
   - `walletUSD = usdIncomeTotal - convertedUSD - usdExpensesTotal`
   - `walletSYP = sypIncomeTotal + convertedSYP - sypExpensesTotal`
5. **UTC Consistency**: Store and aggregate transaction dates in UTC (`DateTime.toUtc()`).

---

## 4. UI, UX & Brand Copy Rules

- **Zero Backend Branding in UI**: **NEVER** display the word `"Firebase"` (or raw SDK error strings, project IDs, or UIDs) anywhere in user-facing UI, toasts, labels, or ARB translations. Route all auth errors through `AuthErrorMapper`.
- **Animated Text Inputs (`GlassTextField`)**: Use `GlassTextField` (`lib/core/widgets/glass_text_field.dart`) across forms. Hint text must ALWAYS be soft muted gray (`tokens.hintColor`: `#94A3B8` light / `#64748B` dark) — never solid black.
- **Liquid Glass & GPU Performance**: Use `context.glass` (`GlassThemeTokens`), `GlassCard` (`enableBlur: false` default on scrolling cards; `enableBlur: true` only on fixed floating bottom nav and modal bottom sheets), and `AmbientBackground` (`RepaintBoundary`-cached).
- **Flutter 3.50+ Imports**: Import `package:material_ui/material_ui.dart` and `package:cupertino_ui/cupertino_ui.dart` (register `material_ui`'s `GlobalMaterialLocalizations.delegate` + `cupertino_ui`'s `GlobalCupertinoLocalizations.delegate` in `lib/app.dart`).
- **RTL & Numeric Isolation**: Always wrap signed amounts, percentages, and rates in `LtrNumberText`.
- **Localization**: Add user-facing strings to both `lib/core/l10n/app_en.arb` and `lib/core/l10n/app_ar.arb`, then run `flutter gen-l10n`.

---

## 5. Secrets, `.env`, Secure Storage & Rules

- **Environment Secrets (`.env` / `.env.example`)**:
  - All API keys and cloud project IDs live in `.env` (gitignored) and are loaded via `EnvConfig` (`lib/core/config/env_config.dart`).
  - `lib/firebase_options.dart` reads dynamically from `EnvConfig` — never hardcode secrets in Dart files.
  - Never commit `.env`, `android/app/google-services.json`, or `ios/Runner/GoogleService-Info.plist`.
- **Encrypted Secure Storage (`SecureStorageService`)**:
  - Use `Get.find<SecureStorageService>()` (`flutter_secure_storage`) for sensitive auth tokens and session credentials — never `SharedPreferences`.
- **Firestore Security Rules (`firestore.rules`)**:
  - Enforces non-anonymous authentication, strict owner-only access (`request.auth.uid == userId`), strict field allowlists, immutable `createdAt`, and USD-income-only conversions.

---

## 6. Verification Checklist

```powershell
flutter gen-l10n
flutter analyze
flutter test
```
