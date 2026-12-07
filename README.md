<div align="center">

<img src="assets/icons/app_icon.png" alt="ExpenseTracker Logo" width="110" />

# ExpenseTracker

**Offline-first dual-currency (USD ⇄ SYP) personal finance app with native iOS 26 / iOS 27+ Liquid Glass UI**

[![Flutter](https://img.shields.io/badge/Flutter-3.x-02569B?style=for-the-badge&logo=flutter&logoColor=white)](https://flutter.dev)
[![Dart](https://img.shields.io/badge/Dart-3.14+-0175C2?style=for-the-badge&logo=dart&logoColor=white)](https://dart.dev)
[![iOS Liquid Glass](https://img.shields.io/badge/iOS_26%2F27+-Liquid_Glass-111827?style=for-the-badge&logo=apple&logoColor=white)](https://developer.apple.com)
[![Android](https://img.shields.io/badge/Android-Supported-3DDC84?style=for-the-badge&logo=android&logoColor=white)](https://developer.android.com)
[![Firebase](https://img.shields.io/badge/Firebase-Auth_%26_Firestore-FFCA28?style=for-the-badge&logo=firebase&logoColor=black)](https://firebase.google.com)
[![Hive CE](https://img.shields.io/badge/Hive_CE-AES--256_Offline-EF4444?style=for-the-badge&logo=databricks&logoColor=white)](https://pub.dev/packages/hive_ce)
[![GetX](https://img.shields.io/badge/GetX-State_%26_DI-8B5CF6?style=for-the-badge)](https://pub.dev/packages/get)
[![GoRouter](https://img.shields.io/badge/GoRouter-Shell_Nav-F97316?style=for-the-badge)](https://pub.dev/packages/go_router)
[![License: MIT](https://img.shields.io/badge/License-MIT-22C55E?style=for-the-badge)](LICENSE)

<p>
  <a href="#-key-features">Features</a> •
  <a href="#-tech-stack">Tech Stack</a> •
  <a href="#-architecture">Architecture</a> •
  <a href="#-getting-started">Getting Started</a> •
  <a href="#-documentation">Docs</a> •
  <a href="TERMS_OF_SERVICE.md">Terms</a> •
  <a href="LICENSE">License</a>
</p>

</div>

---

## ✨ Key Features

| Feature | Description |
|---|---|
| 💵 **Dual-Currency Wallets (`USD` & `SYP`)** | Track physical USD and SYP cash balances side by side alongside a unified Net Balance with instant **USD \| SYP** live-rate switching. |
| 🔄 **Dedicated USD → SYP Exchange Tab** | Record partial or full cash conversions at actual exchange-office rates, block over-exchanging 100%-converted USD income, and manage conversion history cleanly. |
| 🫧 **Native iOS 26 / iOS 27+ Liquid Glass UI** | Authentic UIKit Liquid Glass bottom navigation bar (`CNTabBar` with outline → `.fill` SF Symbols), optical-glass segmented sliders (`USD \| SYP`, `Daily \| 6-Month`, `Expenses \| Income`, `Expense \| Income`, `All \| Available \| Completed`, `Light \| Dark`, `English \| العربية`), and `.prominentGlass` / `.glass` buttons (`CNButton`). |
| 📱 **Cross-Platform Liquid Glass Fallback** | Seamless custom Flutter Liquid Glass UI on Android, legacy iOS (`< 26`), Desktop, and Web with zero regressions. |
| 🔐 **Offline-First & Multi-Account Isolated** | Per-account AES-256 encrypted local storage (`hive_ce` + Keystore/Keychain keys), automatic FIFO cloud sync queue, live Today's Rate sync, and zero-leak account teardown on Sign Out. |
| 🌍 **Bilingual English (LTR) & Arabic (RTL)** | Full localization with Levantine Arabic month names, live Light / Dark mode synchronization, shimmer skeleton loading, and interactive Bezier cash-flow & category breakdown charts. |

---

## 🛠️ Tech Stack

| Layer | Technologies |
|---|---|
| **Framework & Language** | Flutter 3.x, Dart `^3.14.0`, `material_ui`, `cupertino_ui` |
| **Native iOS Liquid Glass** | `cupertino_native`, `device_info_plus`, Swift `UITabBar` SF Symbol swizzle |
| **Architecture & State** | Clean Architecture + MVVM, `get` (GetX reactive controllers & DI), `go_router` |
| **Cloud Backend & Auth** | `firebase_auth` (Email/Password + `google_sign_in`), `cloud_firestore`, hardened owner-only `firestore.rules` |
| **Offline Persistence & Security** | `hive_ce`, `hive_ce_flutter`, `flutter_secure_storage`, `connectivity_plus`, `flutter_dotenv` |
| **Charts, Icons & Typography** | `fl_chart`, CustomPaint Bezier chart, `lucide_icons_flutter`, `google_fonts` (Plus Jakarta Sans & Cairo), `intl` |
| **Testing & Quality** | `flutter_test`, `mocktail`, `flutter_lints` (29 automated unit & widget tests, 0 analyzer warnings) |

---

## 🏗️ Architecture

```text
lib/
├── app.dart                         # MaterialApp.router + live CupertinoTheme brightness sync
├── main.dart                        # Startup init (PlatformLiquidGlass, EnvConfig, Hive, Cloud)
├── core/
│   ├── config/                      # EnvConfig (.env loader — zero hardcoded keys)
│   ├── constants/                   # AppAssets (precached illustrations & icons), AppConstants
│   ├── l10n/                        # English & Arabic ARB localizations (100% metadata coverage)
│   ├── platform/                    # PlatformLiquidGlass (iOS 26/27+ version gate & clearances)
│   ├── router/                      # GoRouter routes & auth/onboarding guards
│   ├── security/                    # Hardware-backed SecureStorageService
│   ├── session/                     # AccountSessionCoordinator (zero-leak account switching)
│   ├── storage/                     # Per-account AES-256 encrypted AccountHiveStorage
│   ├── sync/                        # Coalesced FIFO OfflineSyncEngine & ConnectivityMonitor
│   ├── theme/                       # GlassThemeTokens, AppTheme, CategoryStyles
│   └── widgets/                     # AppAdaptiveBottomNavBar, AppGlassButton, GlassSegmentedControl, GlassShimmer
└── features/
    ├── add_edit_transaction/        # Add Entry page & Edit Transaction modal sheet
    ├── auth/                        # Login, Register, Forgot Password, Google Sign-In
    ├── conversions/                 # Dedicated Exchange tab & USD → SYP conversion sheet
    ├── navigation/                  # Responsive AppShellView (native iOS bar / Android bar / desktop sidebar)
    ├── onboarding/                  # Illustrated bilingual 3-step onboarding
    ├── overview/                    # Net Balance hero card, quick actions, Cash Flow & Breakdown charts
    ├── profile/                     # Account card, exchange rate shortcut, theme/language, Sign Out
    ├── settings/                    # Cloud-synced Today's Rate & user preferences
    ├── transaction_history/         # Search, filter sheet & senior-friendly transaction detail sheet
    └── transactions/                # Domain entities, use cases & offline-first repository
```

---

## 🚀 Getting Started

### Prerequisites
- **Flutter SDK** (Dart `^3.14.0`)
- **Xcode 26+** on macOS (for authentic native iOS 26 / iOS 27+ Liquid Glass UI)
- **Android Studio / JDK 17+** (for Android builds)

### 1. Clone & Install Dependencies
```bash
git clone https://github.com/hasan-sawaf/ExpenseTracker.git
cd ExpenseTracker
flutter pub get
```

### 2. Configure Local Secrets *(Never Committed)*
All API keys, OAuth client IDs, and Firebase config files are gitignored. Copy the tracked templates and fill in your own project values:

| Template | Local File *(Gitignored)* | Purpose |
|---|---|---|
| [.env.example](.env.example) | `.env` | Firebase API keys, App IDs, Sender ID, Storage Bucket, OAuth Client IDs |
| [.firebaserc.example](.firebaserc.example) | `.firebaserc` | Default Firebase project ID for CLI rules deployment |
| [ios/Flutter/Secrets.xcconfig.example](ios/Flutter/Secrets.xcconfig.example) | `ios/Flutter/Secrets.xcconfig` | iOS Google Sign-In `GOOGLE_IOS_CLIENT_ID` & `GOOGLE_REVERSED_CLIENT_ID` |
| Firebase Console | `android/app/google-services.json` | Native Android Firebase configuration |
| Firebase Console | `ios/Runner/GoogleService-Info.plist` | Native iOS Firebase configuration |

### 3. Run & Verify
```bash
# Static analysis
flutter analyze

# Automated unit & widget tests
flutter test

# Launch on iOS / Android / Desktop
flutter run

# Optional: preview locally with isolated offline storage (no cloud config needed)
flutter run --dart-define=USE_LOCAL_MEMORY=true
```

---

## 📚 Documentation

- [Architecture Blueprint](docs/ARCHITECTURE.md)
- [Domain Logic & Dual-Currency Formulas](docs/DOMAIN_LOGIC.md)
- [Liquid Glass UI Design System](docs/UI_DESIGN_SYSTEM.md)
- [Cloud Backend & Security Rules Setup](docs/FIREBASE_SETUP.md)

---

## 📄 Legal & License

- **License**: Distributed under the [MIT License](LICENSE). See [`LICENSE`](LICENSE) for full details.
- **Terms of Service**: Review the [Terms of Service](TERMS_OF_SERVICE.md) before using or distributing this application.
