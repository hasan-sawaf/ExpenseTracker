# UI Design System — Mobile-First iOS Liquid Glass

---

## 1. Visual Language & Tokens (`lib/core/theme/glass_tokens.dart`)

- **Ambient Background (`AmbientBackground`)**: 4 soft radial pastel blobs over `#EEF3F9` (Light) or `#080D1A` (Dark), cached in a `RepaintBoundary`.
- **Glass Cards (`GlassCard`)**: Translucent linear gradient + `1px` luminous border + soft drop shadow. `enableBlur` defaults to `false` on scrolling list cards for locked 60/120 FPS on mid-range Android GPUs and is enabled selectively (`blurSigma: 10–14`) on fixed floating chrome (bottom nav bar & modal sheets).
- **Corner Radii**:
  - Cards: `20–24px` | Modals/Sheets: `24px` | Inner cards: `16px` | Inputs: `14px` | Pills/Toggles: `999px`.
- **Semantic Palette**:
  - Primary: `#2563EB` (light) / `#60A5FA` (dark)
  - Income: `#059669` (light) / `#34D399` (dark)
  - Expense: `#E11D48` (light) / `#FB7185` (dark)
  - Danger: `#DC2626` (light) / `#F87171` (dark)
  - Success: `#16A34A` (light) / `#4ADE80` (dark)
  - **Hint Text**: `#94A3B8` (light) / `#64748B` (dark) — soft muted gray, never solid black.

## 2. Animated Input Fields (`lib/core/widgets/glass_text_field.dart`)

- Smooth `200ms` focus border (`1px` subtle → `1.7px` primary/danger), subtle focus fill lift, and soft outer focus glow (`alpha: 0.14`).
- Animated label & prefix icon color transition on focus.
- Animated password visibility toggle (`eye` / `eyeOff`) and animated clear (`x`) button.
- Smooth `AnimatedSize` + `AnimatedOpacity` inline error display.

## 3. Category Styles (`lib/core/theme/category_styles.dart`)

13 categories (`food`, `transport`, `utilities`, `entertainment`, `shopping`, `health`, `education`, `salary`, `freelance`, `business`, `gift`, `investment`, `other`) rendered as 1-tap visual chips in forms and colored `CategoryIconBadge` avatars across history and charts.

## 4. Screen Blueprint

### Onboarding (`OnboardingPage`)
- 3 slides with matching Liquid Glass artwork (`assets/onboarding/slide_1..3.png`), top `English`/`العربية` switcher, `Skip`, animated pill dots, and `54px` `Next`/`Get Started` button.

### Authentication (`LoginPage`, `RegisterPage`, `ForgotPasswordPage`)
- Shared `AuthScaffold` with brand icon halo, top theme & language pills, frosted form card, animated `GlassTextField`s, and clean localized error banners (`AuthErrorMapper`).

### Adaptive Shell (`AppShellView`)
- **Single-row 60px Header**: Start = brand badge + warm greeting/page title; End = tappable Rate Chip (`1$ = 15,000`, opens `ExchangeRateSheet`) + User Initials Avatar Pill with live status dot (opens `AccountPreferencesSheet`).
- **Mobile Bottom Bar**: Refined frosted floating glass pill (`Overview`, `Add`, `History`), hides when keyboard opens.
- **Desktop (`> 960px`)**: `260px` glass sidebar with user profile card footer.

### Screen 1: Overview (`OverviewPage`)
- Centered `< Month Year >` switcher (tapping opens Month/Year grid sheet; `This Month` pill appears when off current month).
- **Unified Hero Balance Card**: Net Balance + entries badge + Income/Spent split sub-tiles + Spent-% progress bar.
- **Quick-Action Row**: Two `48px` buttons (`+ Expense` | `+ Income`).
- **2-Column Cash Wallets Strip**: `USD Cash` | `SYP Cash`.
- **Charts & Conversions**: `CashFlowChartCard`, `CategoryFlowCard` (drill-down chevron), and `UsdConversionsPanel`.

### Screen 2: Add Entry (`AddEntryPage`)
- Expense/Income pill, **Hero Amount Card** (`34px` tabular input with gray `0.00` hint, inline `USD|SYP` pill, tappable equivalent/rate chip with expandable rate input), **1-tap visual category grid**, `GlassTextField` Title & Notes, `Today`/`Yesterday`/`Pick Date` pills, smoothly animated USD Income conversion switch, `54px` CTA, and tappable Recent Entries.

### Screen 3: Transactions (`TransactionsPage`)
- `GlassTextField` search + `Filters` chip (opens `TransactionFiltersSheet` with active count badge), Type pills, 3-column summary card, **date-grouped rows** (`Today`, `Yesterday`, formatted date), and **tap-to-open `TransactionDetailSheet`** with Edit, Convert, Delete, and conversion history.
