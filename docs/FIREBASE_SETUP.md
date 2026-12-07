# Cloud Backend Setup, Secrets (`.env` / Secure Storage) & Firestore Rules

---

## 1. Environment Variables & Encrypted Storage

### `.env` (Non-committed Config & API Keys)
All cloud API keys, App IDs, Sender IDs, storage buckets, and emulator settings live in **`.env`** (gitignored) and are accessed via [`EnvConfig`](../lib/core/config/env_config.dart) (`flutter_dotenv`).

- Template: [`.env.example`](../.env.example) (tracked in Git)
- Local file: `.env` (gitignored — copy `.env.example` to `.env` on a fresh clone)
- [`lib/firebase_options.dart`](../lib/firebase_options.dart) reads all keys dynamically from `EnvConfig` so zero keys are hardcoded in source control.
- Platform native config files (`android/app/google-services.json`, `ios/Runner/GoogleService-Info.plist`) are also gitignored.

### Encrypted Runtime Secrets (`flutter_secure_storage`)
Sensitive runtime tokens and credentials (auth ID tokens, session UID/email metadata) are stored in hardware-backed encrypted storage via [`SecureStorageService`](../lib/core/security/secure_storage_service.dart):
- **Android**: Android KeyStore (`RSA/ECB/OAEPWithSHA-256AndMGF1Padding` + `AES/GCM/NoPadding`)
- **iOS**: Keychain (`KeychainAccessibility.first_unlock_this_device`)
- Cleared automatically on Sign Out.

---

## 2. Cloud Authentication & Firestore Data Model

- **Project**: Configure your Firebase project ID in `.firebaserc` (copy `.firebaserc.example` → `.firebaserc`) and `.env` (copy `.env.example` → `.env`). For iOS Google Sign-In, copy `ios/Flutter/Secrets.xcconfig.example` → `ios/Flutter/Secrets.xcconfig`.
- **Authentication**: Email/Password sign-in (`FirebaseAuth`). Sessions persist securely across app restarts until the user explicitly signs out. Anonymous sign-in is disabled and blocked by `firestore.rules`.
- **Cloud Firestore** (Free Spark plan compatible, offline disk persistence enabled):
  - `users/{userId}` — Private user profile & preferences (`displayName`, `email`, `defaultDailyRate`, `displayCurrency`, `createdAt`, `updatedAt`).
  - `users/{userId}/transactions/{txId}` — Private per-user dual-currency transactions and embedded `conversions` array.
- **Hardened Security Rules**: [`firestore.rules`](../firestore.rules) enforces non-anonymous authentication, owner-only reads/writes (`request.auth.uid == userId`), strict field allowlists, immutable `createdAt`, and USD-income-only conversions.

---

## 3. One-Time Console Setup & Rules Deployment

1. **Enable Email/Password Authentication** in the Firebase Console for your project:
   - Open **Authentication → Sign-in method → Email/Password → Enable → Save**.
2. **Deploy `firestore.rules`** from your normal PowerShell:
   ```powershell
   cd D:\Projects\Learning\ExpenseTracker
   npx -y firebase-tools@latest deploy --only firestore:rules
   ```
3. **Run on Android / iOS**:
   ```powershell
   flutter run --release
   ```

> Note: On desktop platforms without cloud config (or with `--dart-define=USE_LOCAL_MEMORY=true`), the app automatically uses per-user isolated local storage (`LocalUserTransactionDataSource`) so registration, login, persistent sessions, and multi-user testing work offline too.
