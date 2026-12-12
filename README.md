# TripFinance — Tour Expense Tracker

<p align="center">
  <strong>Offline-first Flutter Android application for tracking official tour advances, daily expenses, conveyance, refunds, and receipt images — with accounts-ready day-wise PDF &amp; CSV statements.</strong>
</p>

<p align="center">
  <img alt="Flutter" src="https://img.shields.io/badge/Flutter-3.51-02569B?logo=flutter&logoColor=white" />
  <img alt="Dart" src="https://img.shields.io/badge/Dart-3.12-0175C2?logo=dart&logoColor=white" />
  <img alt="Platform" src="https://img.shields.io/badge/Platform-Android-3DDC84?logo=android&logoColor=white" />
  <img alt="Offline First" src="https://img.shields.io/badge/Storage-100%25%20Offline%20JSON%20%2B%20ZIP-1B9F7A" />
</p>

---

## Overview

**TripFinance (Tour Expense Tracker)** is built for field engineers, consultants, and travelling employees who need a fast, zero-cloud, zero-subscription way to record company advances and daily trip expenses on the go, and export clean settlement statements for accounts.

### Highlights
- **100% Offline & Private:** Atomic JSON persistence (`data.json` + `.bak`) and local receipt image storage — no account, no cloud, no subscription.
- **Exact Integer-Paise Accounting:** All calculations run in integer **paise** (`1 INR = 100 paise`) inside [`lib/core/ledger.dart`](app/lib/core/ledger.dart) with zero floating-point drift.
- **Glassmorphism UI (Light & Dark Modes):** Frosted glass cards, tabular numerals (`tnum`) on all monetary figures, and instant switching between **Light**, **Dark**, and **System** themes.
- **Flexible Tour Dates:** Create tours with optional initial company advances and extend end dates anytime with one-tap `+1 day`, `+3 days`, and `+7 days` controls.
- **Accounts-Ready Exports:** Generate **Simple Day-Wise Summary PDFs**, **Detailed Accounting Statements** (with opening/closing balances, category/refund/advance tables, declaration, signatures, and receipt appendix), and **CSV** exports.

---

## Core Financial Rules

| Metric | Formula & Behavior |
| :--- | :--- |
| **Given Amount** | Sum of company advance entries for the selected tour (including pre-tour advances). |
| **Gross Expenses** | Sum of all recorded expenses. |
| **Recorded Refunds** | Sum of refunds linked to expenses in the tour. |
| **Spent Amount** | `Gross Expenses - Recorded Refunds`. |
| **Remaining Amount** | `Given Amount - Spent Amount` (negative balances are preserved with an explicit minus sign, e.g., `-₹300.00`). |
| **Overspending** | Highlights `Remaining Amount` in crimson (`Extra spent: ₹...`) and marks `"Excess expenses to claim from company"`. |
| **Scope Separation** | Dashboard KPIs (`Given`, `Remaining`, `Spent`) always reflect the full selected tour and never shift when filtering in **Expenses**. |

---

## Key Modules

1. **Onboarding ([`onboarding_screen.dart`](app/lib/ui/screens/onboarding_screen.dart)):** 3-step setup with value overview, employee/company profile, and appearance selector.
2. **Dashboard ([`dashboard_screen.dart`](app/lib/ui/screens/dashboard_screen.dart)):** Active tour hero card (`Advance used %`, tour switcher), 3 KPI cards, quick actions (`Add expense`, `Add advance`, `Generate PDF`), settlement banner, and 8-tile per-day **Quick Add** grid.
3. **Quick Add & Manual Expense Forms ([`quick_add_sheet.dart`](app/lib/ui/widgets/quick_add_sheet.dart), [`expense_form_screen.dart`](app/lib/ui/screens/expense_form_screen.dart)):**
   - 12 categories (`Breakfast`, `Lunch`, `Dinner`, `Tea & Snacks`, `Water`, `Drinks`, `Local Conveyance`, `Bus / Train / Flight`, `Hotel / Stay`, `Parking / Toll`, `Fuel`, `Other`).
   - Category-aware preset rupee chips, `"Last ₹..."` shortcut, custom calculator keypad, photo attachment, and one-tap handoff to the full form.
4. **Expenses ([`expenses_screen.dart`](app/lib/ui/screens/expenses_screen.dart)):** Search by category, description, merchant, route, or bill number; filter by date or category; `"Repeat yesterday"` batch copy helper.
5. **Tours & Advances ([`tours_screen.dart`](app/lib/ui/screens/tours_screen.dart), [`tour_form_screen.dart`](app/lib/ui/screens/tour_form_screen.dart)):** Isolated per-tour ledgers, quick date extension (`+1 day`, `+3 days`, `+7 days`), top-up advances, and complete/reopen lifecycle.
6. **Reports & PDF/CSV Engine ([`reports_screen.dart`](app/lib/ui/screens/reports_screen.dart), [`report_service.dart`](app/lib/services/report_service.dart)):**
   - **Simple Day-Wise Summary (default):** Full calendar date headers, category titles, item counts, amounts, and per-day totals.
   - **Detailed Accounting Statement:** Day-wise opening/closing ledger, itemized bill refs, category/advance/refund tables, declaration, 3-column signature block, and optional receipt appendix.
7. **Settings & Portable Backup ([`settings_screen.dart`](app/lib/ui/screens/settings_screen.dart), [`backup_screen.dart`](app/lib/ui/screens/backup_screen.dart)):** Employee profile & company details, default payment method, quick-add shortcut customization, theme/motion/haptics toggles, and portable `.zip` backup/restore with manifest & SHA-256 verification.

---

## Project Structure

```text
TripFinance/
├── app/
│   ├── lib/
│   │   ├── core/           # Integer-paise ledger, date helpers, money formatting
│   │   ├── services/       # Storage, PDF/CSV report engine, receipt & ZIP backup services
│   │   ├── theme/          # Light & Dark glassmorphism tokens and Material theme
│   │   └── ui/             # Screens (Dashboard, Expenses, Reports, Tours, Settings) & widgets
│   ├── test/               # Unit, widget, and PDF generation tests
│   ├── assets/             # Bundled Inter & InterDisplay fonts + app branding
│   └── android/            # Android Gradle & manifest configuration
├── artifacts/              # Sample generated PDFs & emulator verification screenshots
└── README.md
```

---

## Getting Started

### Prerequisites
- Flutter SDK (`3.51+` / Dart `3.12+`)
- Android SDK & an Android device or emulator

### Run Tests & Analysis

```powershell
cd app
flutter analyze --no-fatal-infos
flutter test
```

### Build & Run on Android

```powershell
cd app
flutter build apk --debug
flutter run
```

To build a release APK:

```powershell
cd app
flutter build apk --release
```

---

## Verification

- **`flutter analyze --no-fatal-infos`:** 0 issues found.
- **`flutter test`:** 31/31 tests passing (`ledger_test.dart`, `money_test.dart`, `pdf_test.dart`, `widget_test.dart`).
- **Live Emulator Audit (`emulator-5554`):** Verified onboarding, employee profile editing, quick-add & snackbar contrast, new tour creation with `+3 days` extension, expense filtering, reports, and settings switches.
