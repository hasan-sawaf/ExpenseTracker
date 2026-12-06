# Firebase Setup, Secrets (`.env` / Secure Storage) & Data Connect Guide

---

## 1. Environment Variables & Encrypted Storage

### `.env` (Non-committed Config & API Keys)
All Firebase API keys, App IDs, Sender IDs, storage buckets, and Data Connect / emulator settings are stored in **`.env`** (gitignored) and accessed via [`EnvConfig`](../lib/core/config/env_config.dart) (`flutter_dotenv`).

- Template: [`.env.example`](../.env.example) (tracked in Git)
- Local file: `.env` (gitignored — copy `.env.example` to `.env` on a fresh clone)
- [`lib/firebase_options.dart`](../lib/firebase_options.dart) reads all keys dynamically from `EnvConfig` so zero keys are hardcoded in source control.
- Platform native config files (`android/app/google-services.json`, `ios/Runner/GoogleService-Info.plist`) are also gitignored.

### Encrypted Runtime Secrets (`flutter_secure_storage`)
Sensitive runtime tokens and credentials (such as Firebase Auth ID tokens, UID/email session metadata, and any future private API secrets) are stored in hardware-backed encrypted storage via [`SecureStorageService`](../lib/core/security/secure_storage_service.dart):
- **Android**: Android KeyStore (`RSA/ECB/OAEPWithSHA-256AndMGF1Padding` + `AES/GCM/NoPadding`)
- **iOS**: Keychain (`KeychainAccessibility.first_unlock_this_device`)
- Registered permanently via GetX DI in [`lib/core/di/app_bindings.dart`](../lib/core/di/app_bindings.dart) and synced automatically on Firebase Auth sign-in, token refresh, and sign-out.

---

## 2. Firebase Data Connect (PostgreSQL + GraphQL) Architecture

```text
dataconnect/
├── dataconnect.yaml           # Service & Cloud SQL config
├── seed_data.gql              # Local emulator demo seed mutation
├── schema/
│   └── schema.gql             # User, Transaction, IncomeConversion tables + enums + indexes
└── connector/
    ├── connector.yaml         # dartSdk generator -> lib/dataconnect_generated
    ├── queries.gql            # Auth-scoped queries + @refresh real-time directives
    └── mutations.gql          # Auth-scoped mutations + @transaction/@check guards
```

---

## 3. Running Locally & Deploying to Production

### Local Development (Free Emulator — No Blaze Plan Required)
```powershell
cd D:\Projects\Learning\ExpenseTracker
npx -y firebase-tools@latest emulators:start --only auth,dataconnect
```
Then run Flutter in a second terminal (or set `USE_FIREBASE_EMULATOR=true` in `.env`):
```powershell
flutter run --dart-define=USE_FIREBASE_EMULATOR=true
```

### Regenerating the Dart SDK After Editing `.gql` Files
```powershell
npx -y firebase-tools@latest dataconnect:sdk:generate
```

### Deploying to Cloud SQL (Production)
1. Enable **Firebase Authentication** (Anonymous + Email/Password providers) in the Firebase Console.
2. Ensure the project is on the **Blaze** plan (required by Cloud SQL for Data Connect).
3. Deploy Data Connect from your normal PowerShell:
```powershell
cd D:\Projects\Learning\ExpenseTracker
npx -y firebase-tools@latest dataconnect:sql:diff
npx -y firebase-tools@latest deploy --only dataconnect
```
