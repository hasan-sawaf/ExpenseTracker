# UI Design System — iOS Liquid Glass

This specification mirrors the original web frontend (`frontend/css/styles.css`, `index.html`, `charts.js`, `ui.js`).

---

## 1. Visual Language & Tokens (`lib/core/theme/glass_tokens.dart`)

- **Ambient Background (`AmbientBackground`)**: 4 soft radial pastel blobs over `#EEF3F9` (Light) or `#080D1A` (Dark).
- **Glass Cards (`GlassCard`)**: Translucent linear gradient + `BackdropFilter(sigma: 20)` + `1px` luminous border + soft drop shadow.
- **Corner Radii**:
  - Cards: `20px` | Modals/Sheets: `24px` | Inner cards: `16px` | Inputs: `12px` | Pills/Buttons/Toggles: `999px`.
- **Semantic Palette**:
  - Primary: `#2563EB` (light) / `#60A5FA` (dark)
  - Income: `#059669` (light) / `#34D399` (dark)
  - Expense: `#E11D48` (light) / `#FB7185` (dark)
  - Danger: `#DC2626` (light) / `#F87171` (dark)
  - Success: `#16A34A` (light) / `#4ADE80` (dark)

## 2. Category Styles (`lib/core/theme/category_styles.dart`)

| Type | Category | Color | Lucide Icon |
| :--- | :--- | :--- | :--- |
| Expense | `food` | `#F59E0B` | `LucideIcons.utensils` |
| Expense | `transport` | `#3B82F6` | `LucideIcons.car` |
| Expense | `utilities` | `#6366F1` | `LucideIcons.zap` |
| Expense | `entertainment` | `#C026D3` | `LucideIcons.tv` |
| Expense | `shopping` | `#EC4899` | `LucideIcons.shoppingBag` |
| Expense | `health` | `#14B8A6` | `LucideIcons.heart` |
| Expense | `education` | `#8B5CF6` | `LucideIcons.graduationCap` |
| Income | `salary` | `#10B981` | `LucideIcons.briefcase` |
| Income | `freelance` | `#06B6D4` | `LucideIcons.laptop` |
| Income | `business` | `#0EA5E9` | `LucideIcons.building2` |
| Income | `gift` | `#F43F5E` | `LucideIcons.gift` |
| Income | `investment` | `#22C55E` | `LucideIcons.trendingUp` |
| Shared | `other` | `#64748B` | `LucideIcons.ellipsis` |

## 3. Localization, RTL & Numbers

- **Bilingual**: English (`en`, LTR) and Arabic (`ar`, RTL) with Levantine Arabic month names (`كانون الثاني`, `شباط`, `آذار`, etc.).
- **Numeric Isolation**: Wrap currency amounts, signs, and rates in `LtrNumberText` (`Directionality.ltr` + `FontFeature.tabularFigures()`).
- **Display Currency Switcher**: `USD + SYP` (both), `USD ($)`, or `SYP (ل.س)` updates KPIs, charts, tooltips, filtered strip, and list items.

## 4. Screen Blueprint Checklist

### Adaptive Navigation Shell (`AppShellView`)
- Desktop (`> 960px`): `258px` glass sidebar + global topbar
- Mobile (`<= 960px`): Compact brand bar + global topbar + floating glass bottom tab bar (`borderRadius: 22`, hides when keyboard opens)
- Global Topbar: `1 $ = [−] 15,000 [+] SYP` rate stepper, Display Currency selector, animated Sun/Moon theme switch, animated EN/ع language switch

### Screen 1: Overview & Charts (`OverviewPage`)
- Header with count badge, Quick-Add pills (`+ Expense`, `+ Income`), Month Navigator (`<`, Month picker, Year input, `>`, `This Month`)
- 4 KPI Cards: Total Income, Total Spent, Net Balance (with spent-% progress bar turning red `> 100%`), Cash Wallets (`USD Cash` & `SYP Cash`)
- Cash Flow Chart (`fl_chart`): Segmented switch between **Daily** (smooth dual-area gradient + dashed Net line) and **6-Month Trend** (grouped rounded bars + solid Net line)
- Category Flow Card (`fl_chart`): Segmented switch (**Expenses** / **Income**), `70%` cutout Donut with centered total + clickable Breakdown rows that **drill down** to Transactions filtered by that category & month
- USD Income Conversions Panel: Cards with progress bar, converted/remaining summary, rate chips, and `Convert $ → SYP` button

### Screen 2: Add Entry (`AddEntryPage`)
- Create Transaction Form: Expense/Income toggle, Title, Amount + USD/SYP toggle, Day's Rate + live equivalent preview, conditional Immediate USD→SYP Conversion box (`25% / 50% / 100%`), Category picker with icons, Date picker + `Today`/`Yesterday` pills, auto-growing Notes (`<= 500`), Submit (retains selected type & currency after save)
- Recent Entries Card: Top 5 recent transactions + `View all` shortcut

### Screen 3: Transactions History (`TransactionsPage`)
- Count badge + Type pills (`All`, `Expenses`, `Income`)
- Debounced search bar (`250ms`) + collapsible `Filters` button with active count badge
- Collapsible Filters Panel: Date presets (`All Time`, `Today`, `This Week`, `This Month`), Reset button, Multi-select Category picker, Currency, Sort (`Newest`, `Oldest`, `Highest $`, `Lowest $`), From/To Dates, Min/Max `$`
- Filtered Summary Strip (Income, Spent, Net)
- Transaction Cards: `4px` start-edge income/expense stripe, category chip, date + rate chip, embedded USD conversion chips with inline delete, dual amounts, and `Convert` / `Edit` / `Delete` actions

### Modals / Sheets
- **Edit Transaction Sheet**: Full form reusing `TransactionFormCubit.loadForEdit(tx)`
- **Convert USD Income Sheet**: Available balance banner, `25% / 50% / All Remaining` pills, USD amount, rate, live SYP preview, date, note, submit, and live-updating Recorded Conversions history with delete buttons
