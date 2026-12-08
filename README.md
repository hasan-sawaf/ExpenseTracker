<div align="center">

<img src="assets/icons/app_icon.png" alt="Money Tracker Logo" width="110" />

# Money Tracker (`ExpenseTracker`)

**Offline-first dual-currency (USD ⇄ SYP) personal finance app with native iOS 26 / iOS 27+ Liquid Glass UI**

[![Flutter](https://img.shields.io/badge/Flutter-3.x-02569B?style=for-the-badge&logo=flutter&logoColor=white)](https://flutter.dev)
[![Dart](https://img.shields.io/badge/Dart-3.14+-0175C2?style=for-the-badge&logo=dart&logoColor=white)](https://dart.dev)
[![iOS Liquid Glass](https://img.shields.io/badge/iOS_26%2F27+-Liquid_Glass-111827?style=for-the-badge&logo=apple&logoColor=white)](https://developer.apple.com)
[![Android](https://img.shields.io/badge/Android-Material_Glass-3DDC84?style=for-the-badge&logo=android&logoColor=white)](https://developer.android.com)
[![Cloud Backend](https://img.shields.io/badge/Auth_%26_Firestore-Owner_Isolated-FFCA28?style=for-the-badge&logo=firebase&logoColor=black)](https://firebase.google.com)
[![Hive CE](https://img.shields.io/badge/Hive_CE-AES--256_Offline-EF4444?style=for-the-badge&logo=databricks&logoColor=white)](https://pub.dev/packages/hive_ce)
[![GetX](https://img.shields.io/badge/GetX-State_%26_DI-8B5CF6?style=for-the-badge)](https://pub.dev/packages/get)
[![GoRouter](https://img.shields.io/badge/GoRouter-Shell_Guards-F97316?style=for-the-badge)](https://pub.dev/packages/go_router)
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

| Category | Capabilities |
|---|---|
| 💵 **Dual-Currency Wallets (`USD ⇄ SYP`)** | Track physical **USD Cash** and **SYP Cash** wallets alongside a unified Net Balance (`Month`, `Year`, and `All-Time` scopes) with live-rate currency switching. |
| 🛡️ **Non-Negative Balance Guard** | Domain-enforced invariant preventing expenses without available income, capping combined USD + SYP spending at the active rate, and blocking income edits/deletions that would create a negative balance. |
| 📈 **Old / New SYP & Live Rate Sync** | Toggle instantaneously between **Old SYP (`15,000`)** and **New SYP (`150`)** across the whole app (`1 New SYP = 100 Old SYP`), adjust via responsive `±500` / `±5` steppers, or pull live Market & Central Bank buy/mid/sell quotes via the **Today's Rate** sheet and global header **Refresh** action. |
| 🔄 **Dedicated USD → SYP Exchange Tab** | Record partial or full cash conversions at actual exchange-office rates, enforce remaining USD income caps atomically, and filter conversion history cleanly. |
| 🫧 **Native iOS 26 / iOS 27+ Liquid Glass** | Strict platform UI isolation (`ui/ios` vs `ui/android`): Swift `UIButton.Configuration.prominentGlass()` / `.glass()`, 120 FPS `UIGlassEffect` segmented sliders, `UITabBar` outline-to-`.fill` SF Symbol swizzle, and pixel-exact `UIWindow` backdrop snapshots during modal sheets & sequential Auth transitions. |
| 🤖 **Isolated Android Material Glass** | Dedicated Material 3 floating frosted glass UI on Android, Desktop, and Web with zero platform UI leakage or flicker during navigation. |
| 🔒 **Auth Exclusivity & Permanent Delete** | Strict **Google ⇄ Email/Password** provider isolation backed by SHA-256 `auth_directory/{emailHash}` rules, Profile sign-in provider indicator, and permanent **Delete Account** (`DELETE` confirmation + re-auth) that wipes cloud/local encrypted data and locks the deleted account from future sign-in. |
| 🔐 **Offline-First AES-256 Isolation** | Per-account AES-256 encrypted Hive CE boxes (`tx_`, `outbox_`, `prefs_`) with Keychain/Keystore keys, coalesced FIFO offline cloud sync, and zero-leak account teardown on Sign Out. |
| 🌍 **Bilingual RTL/LTR & Dynamic BiDi** | Full English (`LTR`) and Arabic (`RTL`, Levantine months), bundled `PlusJakartaSans` & `Cairo` weights (`400`–`800`) loaded across Flutter & UIKit CoreText, and UAX #9 first-strong BiDi detection inside text inputs for seamless Arabic, English, and mixed-language typing. |

---

## 🛠️ Tech Stack

| Layer | Technologies |
|---|---|
| **Framework & Language** | Flutter 3.x, Dart `^3.14.0`, `material_ui`, `cupertino_ui` |
| **Native iOS Layer** | Swift (`ios/Runner/AppDelegate.swift`), `UIGlassEffect`, `UIButton.Configuration`, `UITabBar` swizzle, CoreText (`CTFontManager`), `cupertino_native`, `device_info_plus` |
| **Architecture & State** | Clean Architecture + MVVM, `get` (GetX reactive controllers & DI), `go_router` |
| **Cloud Backend & Auth** | `firebase_auth` (Email/Password + `google_sign_in`), `cloud_firestore`, hardened owner-only `firestore.rules` |
| **Offline Persistence & Crypto** | `hive_ce`, `hive_ce_flutter`, `flutter_secure_storage`, `crypto`, `connectivity_plus`, `flutter_dotenv` |
| **Charts, Icons & Typography** | `fl_chart`, CustomPaint Bezier chart, `lucide_icons_flutter`, bundled `PlusJakartaSans` & `Cairo` fonts (`assets/fonts/`), `intl` |
| **Testing & Quality** | `flutter_test`, `mocktail`, `flutter_lints` (`64` passing unit & widget tests, `0` analyzer issues) |

---

## 🏗️ Architecture

```text
assets/
├── fonts/                           # Bundled Cairo & PlusJakartaSans weights (w400–w800)
├── icons/                           # App launcher icons
└── illustrations/                   # Onboarding, Auth & Empty State artwork

lib/
├── app.dart                         # MaterialApp.router + live Light/Dark & CupertinoTheme sync
├── main.dart                        # Startup bootstrap (PlatformLiquidGlass, EnvConfig, Hive, Cloud)
├── core/
│   ├── config/                      # EnvConfig (.env loader — zero hardcoded secrets)
│   ├── constants/                   # AppAssets, AppConstants
│   ├── di/                          # Centralized GetX dependency container
│   ├── error/                       # Typed Domain/Validation/Auth exceptions & failures
│   ├── l10n/                        # English & Arabic ARB translations & generated delegates
│   ├── platform/                    # iOS 26/27+ gating, UIWindow backdrop freeze & isolated ui/ios vs ui/android
│   ├── router/                      # GoRouter routes, auth/onboarding guards & transition orchestration
│   ├── security/                    # Hardware-backed SecureStorageService & SHA-256 auth_hash
│   ├── session/                     # AccountSessionCoordinator (isolated switch & full account wipe)
│   ├── storage/                     # Per-account AES-256 encrypted AccountHiveStorage
│   ├── sync/                        # Coalesced FIFO OfflineSyncEngine & ConnectivityMonitor
│   ├── theme/                       # GlassThemeTokens, AppTheme (bundled fonts & fallback), CategoryStyles
│   ├── utils/                       # BidiTextHelper (UAX #9), CurrencyCalculator, formatters
│   └── widgets/                     # GlassTextField, AppGlassButton, AppAdaptiveBottomNavBar, GlassConfirmDialog
└── features/
    ├── add_edit_transaction/        # Add Entry & Edit Transaction sheet with live balance cap banner
    ├── auth/                        # Login, Register, Forgot Password, Google Sign-In & provider enforcement
    ├── conversions/                 # Dedicated Exchange tab & USD → SYP conversion sheet
    ├── navigation/                  # AppShellView, global Refresh & Today's Rate header pills
    ├── onboarding/                  # Illustrated bilingual 3-step onboarding
    ├── overview/                    # Net Balance hero card, physical cash wallets, Cash Flow & Breakdown charts
    ├── profile/                     # Account card with provider badge, preferences, Sign Out & Delete Account
    ├── settings/                    # Today's Exchange Rate sheet (Old/New SYP, Manual/Live API)
    ├── transaction_history/         # Search, filter sheet & detail sheet with balance-safe delete guard
    └── transactions/                # Pure Dart domain entities, use cases & offline-first repository

test/
├── core/                            # Sync engine, Hive encryption, BiDi/fonts & iOS/Android UI isolation tests
└── features/                        # Multi-account isolation, auth lockout & domain balance invariant tests
```

---

## 🚀 Getting Started

### Prerequisites
- **Flutter SDK** (Dart `^3.14.0`)
- **Xcode 26+** on macOS (for native iOS 26 / iOS 27+ Liquid Glass UIKit controls)
- **Android Studio / JDK 17+** (for Android builds)
- **Node.js / Firebase CLI** *(optional, for deploying `firestore.rules`)*

### 1. Clone & Install Dependencies
```bash
git clone https://github.com/hasan-sawaf/ExpenseTracker.git
cd ExpenseTracker
flutter pub get
flutter gen-l10n
```

### 2. Configure Local Secrets *(Never Committed)*
All API keys, OAuth client IDs, and platform config files are gitignored. Copy the tracked templates and insert your own project values:

| Template | Local File *(Gitignored)* | Purpose |
|---|---|---|
| [.env.example](.env.example) | `.env` | Firebase API keys, App IDs, Sender ID, Storage Bucket, OAuth Client IDs |
| [.firebaserc.example](.firebaserc.example) | `.firebaserc` | Default Firebase project ID for CLI rules deployment |
| [ios/Flutter/Secrets.xcconfig.example](ios/Flutter/Secrets.xcconfig.example) | `ios/Flutter/Secrets.xcconfig` | iOS Google Sign-In `GOOGLE_IOS_CLIENT_ID` & `GOOGLE_REVERSED_CLIENT_ID` |
| Firebase Console | `android/app/google-services.json` | Native Android Firebase configuration |
| Firebase Console | `ios/Runner/GoogleService-Info.plist` | Native iOS Firebase configuration |

*(Optional)* Deploy security rules (including `auth_directory/{emailHash}` provider lock & permanent delete protection):
```bash
npx -y firebase-tools@latest deploy --only firestore:rules
```

### 3. Run & Verify
```bash
# Generate localizations & run static analysis
flutter gen-l10n
flutter analyze

# Run automated unit & widget test suites (64 tests)
flutter test

# Launch on iOS / Android / Desktop
flutter run

# Optional: preview locally without cloud config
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
