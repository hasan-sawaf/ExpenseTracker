# Money Tracker (ExpenseTracker)

A dual-currency (**USD ⇄ SYP**) personal finance Flutter application with daily exchange-rate snapshots, partial USD-to-SYP cash conversions, physical cash wallets, interactive `fl_chart` visualizations, bilingual English/Arabic (RTL) support, and an iOS Liquid Glass aesthetic.

Built with **Clean Architecture + MVVM**, **GetX** (state management, reactive streams & DI), **GoRouter** (shell navigation), and **Firebase Auth + Firebase Data Connect (PostgreSQL + GraphQL SDK)**.

## Quick Start

```powershell
# 1. Start local Firebase Emulators (Auth + Data Connect PostgreSQL)
npx -y firebase-tools@latest emulators:start --only auth,dataconnect

# 2. Run on Android / iOS against the local emulator
flutter run --dart-define=USE_FIREBASE_EMULATOR=true

# Or run against deployed Firebase Data Connect (after `deploy --only dataconnect`)
flutter run
```

## Documentation
- [AI Agent Instructions (`AGENTS.md`)](AGENTS.md)
- [Architecture Blueprint (`docs/ARCHITECTURE.md`)](docs/ARCHITECTURE.md)
- [Domain Logic & Formulas (`docs/DOMAIN_LOGIC.md`)](docs/DOMAIN_LOGIC.md)
- [Liquid Glass UI Design System (`docs/UI_DESIGN_SYSTEM.md`)](docs/UI_DESIGN_SYSTEM.md)
- [Firebase Data Connect Setup (`docs/FIREBASE_SETUP.md`)](docs/FIREBASE_SETUP.md)
