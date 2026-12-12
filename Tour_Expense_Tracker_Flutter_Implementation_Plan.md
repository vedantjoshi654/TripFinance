# Tour Expense Tracker — Flutter Implementation Plan

**Document version:** 1.0  
**Planning date:** 03 December 2026  
**Target platform:** Android (portrait first, tablet/foldable aware)  
**Application name:** Tour Expense Tracker  
**Working directory:** `D:\TripFinance`  
**Status:** Planning baseline. No application code, APK, screenshots, or sample PDFs have been produced yet.

> **Reference-image limitation:** the brief refers to `14915.jpg`, but that file is not present in `D:\TripFinance` or in the searched user folders. This plan uses the colour tokens, typography guidance, spacing, radii, and component descriptions supplied in the brief. A side-by-side visual pass against the real screenshot remains blocked until the file is added.

---

## Table of contents

1. [Executive summary](#1-executive-summary)
2. [Product definition and success criteria](#2-product-definition-and-success-criteria)
3. [Scope and recommended additions](#3-scope-and-recommended-additions)
4. [Kotlin/Compose-to-Flutter mapping](#4-kotlincompose-to-flutter-mapping)
5. [Environment audit and toolchain](#5-environment-audit-and-toolchain)
6. [Design system](#6-design-system)
7. [Information architecture and screens](#7-information-architecture-and-screens)
8. [Financial rules and calculation layer](#8-financial-rules-and-calculation-layer)
9. [Data architecture and schema](#9-data-architecture-and-schema)
10. [Application architecture](#10-application-architecture)
11. [PDF report specification](#11-pdf-report-specification)
12. [Validation, errors, and empty states](#12-validation-errors-and-empty-states)
13. [Test and QA plan](#13-test-and-qa-plan)
14. [Implementation phases](#14-implementation-phases)
15. [Deliverables](#15-deliverables)
16. [Build, install, and release runbook](#16-build-install-and-release-runbook)
17. [Risks, assumptions, and open questions](#17-risks-assumptions-and-open-questions)
18. [Appendices](#18-appendices)

---

## 1. Executive summary

Tour Expense Tracker is an offline-first Android application for one employee to record company-sponsored travel expenses across multiple independent tours. It answers five questions at a glance:

1. How much money did the company provide?
2. How much has the employee spent?
3. How much of the advance remains?
4. Is the employee over or under the advance?
5. What should be returned to the company or claimed from it?

The application is being built in **Flutter**, per the latest instruction, not Kotlin/Compose. The Flutter equivalents are documented in section 4. The architecture deliberately keeps the financial model independent of Flutter widgets, so the same ledger feeds the dashboard, expense history, daily totals, category summaries, and PDF.

### 1.1 Deliverable scope

- One on-device employee profile and company details.
- Unlimited independent tours, with active/completed lifecycle and safe reopen.
- Multiple company advances per tour, including advances received before travel.
- Fast per-day Quick Add for meals, tea/snacks, water, drinks, local travel, train/flight, hotel, parking/toll, fuel, and other.
- A complete manual expense form with conveyance details and durable receipt images.
- Linked refunds that reduce spending but never increase company advances.
- Exactly three full-tour KPI cards on the dashboard: **Given Amount**, **Remaining Amount**, **Spent Amount**, in that order.
- Filtered expense history whose totals never silently redefine the dashboard KPIs.
- Professional, day-wise, A4 portrait PDF statements with:
  - single-day, date-range, and complete-tour scopes;
  - full-tour settlement and correctly calculated period opening/closing balances;
  - repeatable table headers, page numbers, rupee glyphs, signature blocks, and an optional receipt appendix;
  - preview, SAF save, and Android share-sheet actions.
- Local backup/restore including receipts, with validation and confirmation.
- Unit, database, widget, golden, and integration tests, including the exact ₹5,000/₹6,400/₹100 fixture in the brief.

### 1.2 The most important design decision

There is **one calculation layer**: `LedgerEngine`. It takes advances, expenses, and refunds and returns a `TourLedger` containing:

- Given, gross expenses, refunds, spent, and remaining amounts.
- Per-day opening/closing balances.
- Category summaries.
- Chronological report rows.

No screen and no PDF builder may independently re-implement a financial formula. Filtered lists may calculate a filtered subtotal, but that subtotal must be labelled as filtered and must never overwrite the tour-level ledger.

### 1.3 Recommended additions beyond the original brief

The brief is strong on accounting correctness. The recommendations below improve day-to-day speed, safety, and report quality. Section 3 gives full detail and priority.

| ID | Addition | Why it matters | Target |
|---|---|---|---|
| A1 | Expanded Quick Add grid for breakfast, lunch, dinner, tea/snacks, water, drinks, local travel, train/flight, hotel, parking/toll, fuel, and other | Matches how tour spending actually happens; less typing after a purchase | v1.0 |
| A2 | Quick amount pad with presets, last-used amount, and a **Full details** escape hatch | Record a ₹20 water bottle in two taps while preserving a manual path | v1.0 |
| A3 | "Repeat yesterday" / "Duplicate" that always creates a new record after confirmation | Recurring daily water/breakfast without silent duplicates | v1.0 |
| A4 | Per-day day strip, daily opening/closing summary, zero-spend day handling | Answers "what did I spend each day" without running a PDF | v1.0 |
| A5 | Optional daily budget/cap, visibly separate from the company advance | Planning aid; must never alter accounting formulas | v1.1 |
| A6 | Conveyance mile/kilometre calculator with optional rate | Better conveyance statements for self-drive/reimbursement | v1.1 |
| A7 | Report history and persisted report numbers | Re-download/share an earlier statement; avoid ambiguous numbering | v1.0 |
| A8 | Receipt appendix and receipt coverage indicator | Makes missing receipts honest and visible before submission | v1.0 |
| A9 | Backup-before-destructive-action, typed confirmation for tour deletion | Financial records are hard to reconstruct | v1.0 |
| A10 | Optional biometric app lock and encrypted backup | Employee and company data are sensitive | v1.2 |
| A11 | Offline OCR of receipts | Could prefill merchant/amount, but adds size/privacy complexity | v2 |
| A12 | Custom categories | Useful over time, but risks inconsistent category reports | v2 |

### 1.4 Current environment status

| Item | Status |
|---|---|
| Flutter SDK / Dart | **Not installed / not on PATH** |
| Java | JDK 21 present at `C:\Users\Admin\.jdks\jbr-21.0.8` |
| Android SDK | Present at `%LOCALAPPDATA%\Android\Sdk`; `adb` 37.0.3 present; emulator binary present |
| Android API 36 platform | **Missing** (installed platforms are `android-32` and `android-37.0`) |
| Build-tools 36.0.0 | Present |
| NDK 28.2.13676358 | **Missing** |
| `cmdline-tools` | **Missing** |
| Emulator system image | Not confirmed; likely needs installation |
| Reference `14915.jpg` | **Missing** |
| Any source code or APK | **None** |

Therefore, **no build or device test has been performed yet**. This document is an implementation plan, not a claim of a finished app.

### 1.5 Effort estimate

For one senior Flutter developer, with design and QA support available:

| Phase | Estimate |
|---|---:|
| Environment setup and project bootstrap | 0.5–1 day |
| Design system, shell, navigation | 2–3 days |
| Database, domain models, ledger engine, tests | 3–4 days |
| Profile, tours, advances | 2–3 days |
| Expense entry, Quick Add, history, receipts | 4–5 days |
| Dashboard and responsiveness | 2 days |
| PDF model, rendering, preview/save/share, QA | 5–6 days |
| Backup/restore, settings, privacy controls | 2–3 days |
| Full regression, accessibility, screenshots, APK | 4–5 days |
| **Total** | **25–32 developer-days** |

This is a realistic range for a polished v1.0, not a one-day prototype. PDF pagination, receipt handling, and large-text responsive layout are the highest-risk items.

---

## 2. Product definition and success criteria

### 2.1 Primary user and context

One employee, travelling for company work in India, records expenses as they occur. The employee is not an accountant, is often standing at a counter or in a cab, and may have poor or no connectivity. The app must be fast enough to use immediately after paying, while still producing an accounts-ready statement later.

### 2.2 Jobs to be done

1. Set up my company/employee details once.
2. Create a tour with dates, destination, purpose, and an initial advance.
3. Record a ₹20 water bottle in a few seconds, or record a detailed hotel bill with a receipt.
4. See whether the ₹5,000 advance is still healthy or overspent.
5. Correct a mistake or record a refund without breaking the totals.
6. Generate a professional day-wise statement for one day, several days, or the whole tour.
7. Save/share the PDF and keep a copy in the app.
8. Back up and restore everything, including receipts, without a cloud account.

### 2.3 Success criteria

- The three dashboard KPIs are always the full-tour figures for the selected tour.
- The exact acceptance fixture reconciles to the paisa.
- A tour's records never leak into another tour.
- A completed tour can be reopened without losing totals.
- Every displayed control has a real action; no decorative buttons.
- A report generated from a given snapshot has totals identical to the in-app ledger for the same scope.
- The app works entirely offline after installation.
- A fresh install is empty and useful, not pre-populated with fake data.
- The UI is consistent with the supplied blue/white visual language and remains usable at 320 dp width and 2.0× text scaling.

### 2.4 Explicit non-goals for v1.0

- Multi-employee/team accounts.
- Cloud sync, web access, or server-side approval.
- Company policy enforcement or per-diem rules.
- Claim approval, payment status, or reimbursement tracking. Reports explicitly state that the calculated balance is not an approval.
- Multi-currency.
- Automatic bank/UPI import.
- OCR or AI expense extraction.
- Financial advice or tax calculations.
- Editing of completed tours without reopening them.
- Shipping a demo tour with real-looking data.

### 2.5 Product principles

1. **Correct first:** integer paise, one ledger engine, transactional writes.
2. **Fast entry:** Quick Add for the common 80%, full form for the rest.
3. **Honest reporting:** missing receipts and calculated amounts are labelled, never fabricated.
4. **Reversible where safe:** confirmations for destructive actions, backup before dangerous ones.
5. **Offline by default:** no account, no network dependency, no telemetry.
6. **Accessible:** large text, TalkBack labels, 48 dp targets, no colour-only meaning.
7. **One source of truth:** every screen observes the same reactive ledger.

---

## 3. Scope and recommended additions

### 3.1 Category model

The brief's default categories are kept. Three categories are added because the user explicitly asked for water, drinks, and broader per-day travel tracking. Quick Add labels may be more granular than report categories, but a report category is never invented.

| Code | Display name | Icon direction | Conveyance fields? | Quick Add tile? |
|---|---|---|---|---|
| `breakfast` | Breakfast | free breakfast / bakery | No | Yes |
| `lunch` | Lunch | lunch dining | No | Yes |
| `dinner` | Dinner | dinner dining | No | Yes |
| `tea_snacks` | Tea & Snacks | local cafe / cookie | No | Yes, labelled "Tea / Snacks" |
| `water` | Water | water drop | No | Yes |
| `drinks` | Drinks & Beverages | local drink | No | Yes |
| `local_conveyance` | Local Conveyance | local taxi / auto | Yes | Yes |
| `bus_train_flight` | Bus / Train / Flight | train / flight | Yes | Yes |
| `hotel` | Hotel / Accommodation | hotel | No | Yes |
| `parking_toll` | Parking / Toll | local parking / toll | Yes, optional route | Yes |
| `fuel` | Fuel | local gas station | Yes | Yes |
| `other` | Other | receipt long | No | Yes |

Notes:

- A **Tea/Coffee** quick tile and a **Snacks** quick tile may both map to `tea_snacks`; the report still has one "Tea & Snacks" category. This preserves the brief's category list while making Quick Add natural.
- `fuel` is a new category because road travel is common and lumping fuel into "Other" weakens the conveyance statement.
- Categories are a fixed enum in v1. Custom categories are deliberately deferred: they would require migration, validation, icon selection, and a stable report ordering. "Other" covers the need until v2.
- Category order is fixed for summaries so reports are deterministic. Expenses are sorted by date/time, not category.

### 3.2 Expanded Quick Add

#### 3.2.1 Entry points

- Dashboard → prominent **Quick Add** grid.
- Dashboard → **Add Expense** opens the same amount-first sheet with a "Full details" action, plus a separate **Manual Add** link.
- Expenses screen → floating **Add expense** opens the Quick Add sheet first; a persistent "Enter full details" link opens the manual form.
- Expense detail → **Duplicate** opens a prefilled Quick Add or full form with a new ID and today's date (confirmation required).

#### 3.2.2 Sheet anatomy

```
┌────────────────────────────────────────────┐
│ Add expense                         Close  │
│ Pune · 03 Dec 2026      Today ₹1,240.00    │
│                                            │
│ [Breakfast] [Lunch] [Dinner] [Tea/Snacks]  │
│ [Water]     [Drinks] [Local travel] [Train]│
│ [Hotel]     [Parking][Fuel]      [Other]   │
│                                            │
│ Selected: Water                            │
│ Amount  ₹ [ 20 ]    [10] [20] [30] [50]    │
│                      [100] [200] [500]     │
│ Note (optional) ________________________   │
│ [ Attach receipt later ]                   │
│ [        Save ₹20.00        ]              │
│ [ Enter full details ]                     │
└────────────────────────────────────────────┘
```

#### 3.2.3 Behaviour

1. Default date is **today** for an active tour. If today is before the tour start, prefill the tour start date; if today is after the tour end, prefill the tour end date. The user can still choose any date within the tour range.
2. Default amount is empty. Preset chips insert a value but can be overwritten.
3. "Last used" amount for the same category in the same tour appears as a hint, not a silent default. The user must confirm the amount.
4. The numeric keyboard accepts only digits and one decimal separator, up to two decimal places. Storage remains paise.
5. Save is disabled while a request is in flight. The record ID is generated **once when the sheet/controller is created**, not per tap. Repeated taps therefore upsert/ignore the same row rather than creating duplicates.
6. The button says "Saving…" while the DB transaction runs. "Saved" is shown only after commit.
7. Success snackbar: `Water ₹20.00 added` with **Receipt** and **Undo** actions.
   - Undo deletes the just-created record transactionally, only if it still has no refunds.
   - Receipt opens the expense detail immediately so a photo can be attached.
8. On failure, the sheet stays open, values are preserved, and the error is actionable (`Could not save. Storage may be full.`).
9. Haptic feedback occurs only after a successful commit, and only if haptics are enabled.
10. Quick Add never records a refund. Refunds are added from an existing expense.
11. Quick Add does not require a receipt. The expense detail and report clearly show "No receipt attached".
12. "Attach receipt later" is an optional convenience; it does not create placeholder data.

#### 3.2.4 Per-day features

- **Day strip** at the top of the Expenses screen: previous day, selected day, next day, date picker. Shows daily net and count.
- **Today card** on the dashboard: today's net spend, number of entries, and a comparison to the daily average.
- **Day summary** in the Expenses list: gross, refunds (if any), and net for that date.
- **Zero-spend days**: tours may contain days with no records. The expense list shows a compact "No expenses recorded on this day" row when a day is explicitly selected. PDF day-wise tables include every date with any financial transaction (expense, refund, or advance), while the tour header makes the travel period clear. A full report may include a "No transactions" note for a selected zero day.
- **Repeat yesterday**: opens a confirmation sheet listing yesterday's expenses; user selects which to copy (defaults off if ambiguous), then new rows are created for today with new IDs. It is never automatic.
- **Duplicate**: copies a single expense to a chosen date, excluding refunds and receipt files unless the user explicitly chooses to copy receipts. The copy is a new record; the original remains.

#### 3.2.5 Favourites and custom presets

- v1.0: fixed 12-tile grid, responsive to 3/4 columns, with user-pinned top four (stored in `AppSettings.quickAddFavoritesJson`).
- v1.1: editable presets (label, category, default amount, icon key, order). Any saved preset is validated against the fixed category enum.
- Pin/unpin via long press or Settings → Quick Add. An accessibility-friendly "Edit favourite" action is also provided; no gesture-only requirement.

### 3.3 Manual expense form additions

Beyond the brief's fields:

- **Payment method** shown in the PDF particulars as a short tag, e.g. `Lunch · UPI · Café XYZ`.
- **Receipt coverage**: a form badge shows `1 receipt attached` / `No receipt`.
- **Conveyance fields** appear for `local_conveyance`, `bus_train_flight`, `parking_toll`, and `fuel`:
  - From location, To location, Transport mode, Vehicle/ticket reference.
  - Optional distance and rate fields are v1.1; the v1.0 report formats route + mode + ticket reference.
- **Draft autosave**: the form survives ordinary configuration changes through a keep-alive controller. v1.0 also persists an unsaved draft locally for process death, with a discard/restore prompt on return. Drafts are not financial records and never appear in totals.
- **Clear category-specific fields** when switching to a non-conveyance category, after confirmation if values were entered.

### 3.4 Tour lifecycle and safety additions

- Statuses: `active`, `completed`.
- Completing a tour:
  - sets status and `completedAtUtc`;
  - does not alter a single financial record or total;
  - locks editing/adding/refunds until reopened;
  - shows a banner "Completed. Figures remain available; reopen to make corrections.";
  - does not imply company approval or payment.
- Reopening:
  - sets status to active;
  - preserves all records and report history;
  - logs the action in an optional local audit log (v1.1).
- Tour switching:
  - available from every top-level screen;
  - completed tours remain selectable for viewing/reporting;
  - a tour switch resets filters, closes forms, and loads the new ledger atomically.
- Deleting:
  - Empty tour: allowed after confirmation.
  - Tour with records: blocked by default. Settings → Danger Zone offers "Delete this tour and all its records" after an automatic backup, a typed tour-title confirmation, and a warning that this cannot be undone.
  - The currently active tour cannot be deleted; another tour must be selected first.
- Date edits:
  - Shrinking the tour date range is blocked if any expense would fall outside it; the UI lists the affected dates and lets the user fix the date or keep the range.
  - Advances may fall outside travel dates and are not a reason to block.
  - Refunds may fall after the travel end date and are not a reason to block.

### 3.5 Reporting additions

- Reports screen offers **Complete tour**, **Single day**, **Date range**.
- A **report readiness** panel checks:
  - employee name and company name present (required for export);
  - tour has at least one transaction in the selected period;
  - receipt coverage count;
  - selected period vs travel dates;
  - completed-tour status (informational, not blocking).
- **Report history** lists generated reports with report number, scope, period, generation time, totals, and file availability. Reports are regenerable from records; the saved PDF is an immutable snapshot for convenience.
- **Optional draft watermark** ("DRAFT — NOT APPROVED") is a v1.1 switch. v1.0 uses a clear footer disclaimer instead to avoid accidental submission of a draft-looking final report.
- **Receipt appendix** is off by default or on based on Settings; the report screen shows the number of images and an estimated page count before generating.
- Partial reports never display a full-tour "remaining balance" as if it were the period closing balance. A clearly separated "Full-tour position (reference only)" block is an optional v1.1 toggle; v1.0 shows period figures and only the full-tour settlement on complete-tour reports.

### 3.6 Recommended v1.0 inclusions versus deferrals

**Include in v1.0**

- Expanded Quick Add categories and amount pad.
- Day strip, daily summaries, zero-spend label.
- Duplicate/Repeat yesterday with confirmation.
- Report history/report numbers.
- Receipt appendix and honest missing-receipt indicators.
- Backup-before-delete and typed deletion confirmation.
- Responsive/accessibility support.
- All original mandatory features.

**Defer to v1.1+**

- Optional daily budget/cap (planning only).
- Mileage/rate calculator.
- Editable custom Quick Add presets.
- Draft watermark, biometric app lock, encrypted backups.
- OCR, cloud sync, multi-currency, custom categories, claim approval status.
- Hindi/Marathi UI.

---

## 4. Kotlin/Compose-to-Flutter mapping

The original brief specified Kotlin, Jetpack Compose, Room, ViewModel/StateFlow, and DataStore. The app is now Flutter, so these must be mapped to equivalent Flutter packages. “Equivalent” does not mean identical; the implementation must preserve the required behaviour.

| Original requirement | Flutter implementation | Notes |
|---|---|---|
| Kotlin app code | Dart 3.14, null-safe, strict analysis | Flutter 3.50.1 stable |
| Jetpack Compose UI | Flutter Material 3 widgets + a custom design system | No HTML/web view; fully native-rendered Flutter UI |
| Room persistence | **Drift 2.35.x** on SQLite | Typed queries, reactive streams, migrations, background isolate, schema export |
| Room migrations | Drift `MigrationStrategy` + generated schema snapshots + migration tests | Every schema change gets a migration test |
| ViewModel | Riverpod `Notifier` / `AsyncNotifier` controllers | Lifecycle-aware, testable, no BuildContext in business logic |
| StateFlow | Riverpod `StateNotifier`-style state + `StreamProvider` (Drift watches) | `AsyncValue` handles loading/data/error |
| Coroutines | Dart `async`/`await`, isolate for PDF/image/backup work | No blocking work on the UI isolate |
| DataStore | `shared_preferences` for tiny UI flags + Drift `AppSettings` row for authoritative settings | Flutter has no AndroidX DataStore; this is an honest substitution |
| Android PDF APIs | `pdf` 3.13.x document builder + `printing` 5.15.x preview/share | Proper text/tables, embedded fonts, A4 pages |
| Kotlin serialization | Manual immutable Dart models and explicit JSON codecs for backup | Avoids codegen weight; codecs are unit-tested |
| Android Sharesheet / SAF | `share_plus` and `file_picker` | Uses system mechanisms, not a custom file browser |

### 4.1 Why Drift instead of sqflite

- Drift provides compile-time checked SQL, relations, transactions, reactive queries, and migration tooling.
- It supports the schema fidelity required for refunds and foreign keys.
- It can run the database on a background isolate.
- It is the closest Flutter equivalent to Room and is actively documented for Flutter with `drift_flutter`.

### 4.2 Preference split

- **Drift `AppSettings`:** active tour, default payment method, PDF receipt-appendix default, quick-add favourites, last backup time. These are backed up.
- **`shared_preferences`:** onboarding-complete flag, last selected tab, non-critical UI hints. These are not financial data and are optional in a backup.
- The original DataStore requirement is therefore satisfied in spirit: lightweight preferences stay lightweight, while settings that belong with records live in the database.

### 4.3 Explicitly not used

- No Kotlin application code.
- No Jetpack Compose.
- No Room.
- No XML layouts.
- No web view for PDFs or receipts.
- No cloud backend.

---

## 5. Environment audit and toolchain

### 5.1 Current machine audit (03 Dec 2026)

| Check | Result | Consequence |
|---|---|---|
| Working directory | `D:\TripFinance`, empty | New project; no conventions to preserve |
| Flutter | Not found on PATH | Must install Flutter 3.50.1 |
| Dart | Not found separately | Bundled with Flutter |
| Java | JDK 21 (`jbr-21.0.8`) | Compatible with Gradle 9.5 / AGP 9.3.1 |
| Android SDK root | `%LOCALAPPDATA%\Android\Sdk` | Present |
| Platforms | `android-32`, `android-37.0` | **API 36 is missing**; Flutter 3.50.1 templates compile against 36 |
| Build tools | `30.0.3`, `36.0.0` | 36.0.0 is usable |
| NDK | Missing | Install `28.2.13676358` to match Flutter template |
| `cmdline-tools` | Missing | Install for `sdkmanager` |
| `adb` | 37.0.3 present | Device install possible once a device is connected |
| Emulator binary | Present | Need an API 36 system image |
| Git | 2.54.0 | Present |
| Reference image | Missing | Exact visual comparison blocked |

### 5.2 Required installs

1. **Flutter 3.50.1 stable** (Dart 3.14.0) from the official Windows stable archive.
2. **Android SDK platform 36** and **build-tools 36.0.0**.
3. **NDK 28.2.13676358**.
4. **Android SDK command-line tools**.
5. **Emulator + API 36 Google APIs x86_64 system image** or a physical Android device.
6. Optional: Android Studio for SDK management and device profiling. Not required for CLI builds.

Suggested PowerShell bootstrap (run in a normal terminal, not inside a path with spaces):

```powershell
$flutterRoot = "C:\dev\flutter"
New-Item -ItemType Directory -Force -Path "C:\dev" | Out-Null
Invoke-WebRequest `
  -Uri "https://storage.googleapis.com/flutter_infra_release/releases/stable/windows/flutter_windows_3.50.1-stable.zip" `
  -OutFile "C:\dev\flutter_3.50.1.zip"
Expand-Archive -Path "C:\dev\flutter_3.50.1.zip" -DestinationPath $flutterRoot
$env:Path = "$flutterRoot\flutter\bin;$env:Path"
flutter --version
flutter doctor -v
```

Then install Android pieces. If `sdkmanager` is not available, install Android Studio once or download the official command-line tools ZIP and place it under `%LOCALAPPDATA%\Android\Sdk\cmdline-tools\latest`.

```powershell
$sdk = "$env:LOCALAPPDATA\Android\Sdk"
& "$sdk\cmdline-tools\latest\bin\sdkmanager.bat" `
  "platform-tools" `
  "platforms;android-36" `
  "build-tools;36.0.0" `
  "ndk;28.2.13676358" `
  "emulator" `
  "system-images;android-36;google_apis;x86_64"
& "$sdk\cmdline-tools\latest\bin\sdkmanager.bat" --licenses
flutter config --android-sdk "$sdk"
flutter doctor --android-licenses
flutter doctor -v
```

Create an emulator only if a physical device is unavailable:

```powershell
& "$sdk\cmdline-tools\latest\bin\avdmanager.bat" create avd `
  -n "tet_api36" `
  -k "system-images;android-36;google_apis;x86_64" `
  -d "pixel_7"
& "$sdk\emulator\emulator.exe" -avd tet_api36
```

### 5.3 Pinned toolchain

These are the versions the plan is written against. They were selected because they are current stable releases and their SDK constraints are compatible with Dart 3.14 / Flutter 3.50.1.

| Component | Version | Compatibility notes |
|---|---|---|
| Flutter | **3.50.1 stable** (2026-11-20) | Current stable at planning time |
| Dart | **3.14.0** | Bundled with Flutter 3.50.1 |
| Java | **JDK 21** (minimum 17) | Gradle 9.5 / AGP 9.3.1 |
| Gradle | **9.5.0** | Flutter 3.50.1 template default |
| Android Gradle Plugin | **9.3.1** | Matches Flutter template |
| Kotlin Gradle Plugin | **2.4.20** | Matches Flutter template |
| compileSdk | **36** | Flutter 3.50.1 default |
| targetSdk | **36** | Flutter 3.50.1 default; current Play requirement |
| minSdk | **24** | Flutter default; covers Android 7.0+ |
| NDK | **28.2.13676358** | Flutter 3.50.1 default; install it |
| App version | **1.0.0+1** | `version: 1.0.0+1` in `pubspec.yaml` |
| Application ID | **com.tripfinance.tour_expense_tracker** | Stable; document before first release |
| Display name | **Tour Expense Tracker** | Android label and in-app title |

### 5.4 Pinned Dart/Flutter dependencies

The exact versions below are current stable as of the plan date. After `flutter pub get`, commit `pubspec.lock`; the lock file is the reproducible source of truth. Do not upgrade a package without rerunning analysis, unit tests, widget tests, PDF tests, and the manual smoke journey.

**Runtime dependencies**

| Package | Version | Purpose |
|---|---|---|
| `flutter_riverpod` | 3.5.0 | State management/DI |
| `go_router` | 18.1.5 | Declarative navigation, shell routes |
| `drift` | 2.35.4 | SQLite ORM and migrations |
| `drift_flutter` | 0.3.1 | Flutter database connection/native SQLite |
| `shared_preferences` | 2.5.6 | Small UI preferences |
| `path_provider` | 2.1.6 | App support/documents directories |
| `path` | 1.9.1 | Path joining |
| `intl` | 0.20.3 | Date/time formatting |
| `uuid` | 4.6.0 | UUID v4 identifiers |
| `pdf` | 3.13.1 | PDF document generation |
| `printing` | 5.15.1 | PDF preview and share integration |
| `image_picker` | 1.2.4 | Camera and gallery receipt capture |
| `image` | 4.13.1 | EXIF orientation, decode, resize, JPEG encode |
| `file_picker` | 13.4.1 | SAF save dialog for PDFs/backups |
| `share_plus` | 13.3.1 | Android share sheet |
| `archive` | 4.7.1 | ZIP backup container |
| `crypto` | 3.0.8 | SHA-256 checksums for receipts/backups |
| `mime` | 2.1.0 | MIME detection for files |
| `material_symbols_icons` | 4.2960.0 | Rounded icon family |
| `package_info_plus` | 10.2.2 | Version/build in About and report footer |
| `collection` | 1.19.1 | Utility collections |

**Development dependencies**

| Package | Version | Purpose |
|---|---|---|
| `flutter_lints` | 6.0.0 | Lint baseline |
| `build_runner` | 2.17.1 | Drift code generation |
| `drift_dev` | 2.35.3 | Drift generator |
| `riverpod_annotation` | 4.0.8 | Optional provider annotations |
| `riverpod_generator` | 4.0.10 | Optional provider codegen |
| `riverpod_lint` | 3.2.0 | Riverpod lint rules |
| `custom_lint` | 0.8.1 | Custom lint runner |
| `mocktail` | 1.0.5 | Mocks/fakes for tests |
| `integration_test` | Flutter SDK | On-device workflow tests |
| `flutter_test` | Flutter SDK | Unit/widget/golden tests |

**Optional (only if a concrete need appears)**

- `freezed`/`json_serializable`: not required in v1.0. Manual immutable models avoid analyzer/codegen churn.
- `timezone`: not needed if local calendar dates are stored as ISO text and timestamps as UTC.
- `permission_handler`: not needed. `image_picker` uses Android's photo picker/camera intent; handle platform exceptions rather than requesting broad storage permission.
- `local_auth`: deferred to v1.2 for app lock.
- `fl_chart`: avoid. Category bars can be built with simple `FractionallySizedBox`/`Container`; no chart dependency for a few bars.

### 5.5 Known dependency risks

- **`sqlite3_flutter_libs` is marked EOL (0.6.0+eol) and is a transitive dependency of `drift_flutter`.** This is a packaging/transition signal, not a runtime failure. Pin the resolved versions, run the full test suite, and track Drift's migration to native assets. If a later Drift release drops the EOL dependency, upgrade in a dedicated change and rerun all DB tests.
- **PDF pagination is library-sensitive.** The report layer must not depend on undocumented table splitting. Build the page-packing logic and test it with large datasets.
- **Android edge-to-edge** is enforced on modern targets. Design with SafeArea/insets from the start; do not rely on status-bar colour hacks.
- **Predictive back / Android 16**: test back gestures from expense forms, PDF preview, and unsaved drafts. Use `PopScope` to prompt only when there are unsaved changes.
- **Camera/photo picker behaviour** varies by OEM. Test denial and cancellation; never block expense saving on receipt access.

### 5.6 Project creation command

After installing Flutter:

```powershell
cd D:\TripFinance
flutter create `
  --platforms=android `
  --org com.tripfinance `
  --project-name tour_expense_tracker `
  --description "Offline tour expense tracking and PDF statements" `
  app
```

This creates `D:\TripFinance\app`. The application ID generated from the org/project name is `com.tripfinance.tour_expense_tracker`; confirm it in `android/app/build.gradle.kts` before the first release, because changing an application ID later creates a different app identity.

### 5.7 Android configuration decisions

- Portrait-first, but do not force orientation; support landscape/tablet layouts.
- Light theme only in v1.0. Dynamic colour is **disabled**; the fixed blue palette is applied explicitly. This satisfies the brief's requirement to avoid wallpaper-based colour changes.
- No `INTERNET` permission. The app is offline-only and uses no analytics/crash upload.
- `android:allowBackup="false"` and data-extraction rules disabled, so the OS does not silently restore an inconsistent database or upload private receipts. The app provides its own explicit backup/restore.
- No broad storage permissions. Receipts use the system photo picker/camera; PDF saving uses SAF.
- File sharing uses the system share sheet and the providers configured by the plugins.
- Set `android:enableOnBackInvokedCallback="true"` and test predictive back.
- Configure a splash screen matching the pale-blue gradient; no stock Flutter logo in release.

### 5.8 Build configuration notes

- The generated `android/app/build.gradle.kts` should remain on the Flutter template's Java 17 source/target compatibility.
- Do not embed release keystore passwords in the repository. Use `android/key.properties` locally and environment variables in CI.
- `compileSdk = 36`, `targetSdk = 36`, `minSdk = 24`, `ndkVersion = "28.2.13676358"`.
- Ensure `android:hardwareAccelerated="true"` (Flutter default).
- Verify the merged manifest contains no unexpected permissions after adding plugins.
- Build with `--split-per-abi` for smaller release APKs; keep a universal debug APK for easy installation.

---

## 6. Design system

### 6.1 Visual direction

The supplied reference description calls for a very light blue-to-white background, bold near-black headings, rounded white panels, pale blue inset cards, bright blue gradients, rounded blue icon tiles with white symbols, restrained mint status indicators, subtle shadows/borders, and generous spacing. The app adapts that language to a finance tool: the blue gradient is reserved for primary actions and key identity, while tables/lists stay calm and legible.

Because `14915.jpg` is unavailable, this plan does **not** claim a pixel match. It specifies a defensible system using the supplied tokens. When the screenshot is provided, perform a measured comparison of:

- background hue and gradient direction;
- heading weights and tracking;
- card radius and shadow softness;
- icon tile radius, size, and fill;
- button height, radius, and gradient stops;
- vertical rhythm around headings and KPI cards;
- exact label capitalization and font sizes.

### 6.2 Colour tokens

| Token | Value | Usage |
|---|---|---|
| `backgroundTop` | `#F5FAFF` | Top of screen background gradient |
| `backgroundBottom` | `#FFFFFF` | Bottom of screen background gradient |
| `surface` | `#FFFFFF` | Main cards, sheets, nav bar |
| `surfacePaleBlue` | `#EAF3FF` | Inset cards, selected chips, secondary icon tiles |
| `primary` | `#2688F5` | Primary blue, links, focused borders |
| `gradientEnd` | `#1766C2` | Deep end of primary gradient |
| `textPrimary` | `#111820` | Headings and amounts |
| `textSecondary` | `#647381` | Supporting text, labels |
| `border` | `#DFE8F1` | Card/input/table hairlines |
| `positive` | `#1B9F7A` | Positive remaining status |
| `positiveSurface` | `#E8F8F2` | Positive status background |
| `error` | `#B42318` | Overspending, destructive actions |
| `errorSurface` | `#FEF3F2` | Error banners/validation backgrounds |
| `warning` | `#B54708` | Missing-profile / caution banners |
| `warningSurface` | `#FFFAEB` | Warning backgrounds |
| `disabled` | `#F2F6FA` | Disabled fills |
| `disabledText` | `#98A6B5` | Disabled labels |
| `scrim` | `#0B1F33` at 40% | Modal scrim |
| `tableRule` (PDF) | `#D9E5F0` | Print table rules |
| `pdfBlue` | `#1766C2` | Print headings and accents |

Gradient for primary actions: horizontal, `#2F95FF` at 0% → `#2688F5` at 45% → `#1766C2` at 100%. Use `LinearGradient(begin: Alignment.centerLeft, end: Alignment.centerRight)`.

Do not use the gradient behind body text or in large background areas. Do not use pure black or pure white text on gradients without checking contrast.

### 6.3 Typography

**Font choice:** bundle **Inter** locally (Regular 400, Medium 500, SemiBold 600, Bold 700). This is the specified approximation when the original reference font cannot be identified. Inter's ₹ glyph must be verified in both Flutter and PDF rendering.:

- Add **Noto Sans** as a Latin fallback for any glyph Inter lacks.
- Add **Noto Sans Devanagari** Regular/Bold for Indian names/addresses in UI and PDF. This prevents tofu boxes for Hindi/Marathi names even though the UI itself is English.
- Bundle font files under `assets/fonts/`; no `google_fonts` runtime download, because the app must work offline.
- Include the SIL Open Font License files in `assets/licenses/` and the in-app license page.
- Use `FontFeature.tabularFigures()` for all monetary values and aligned columns.
- Do not use `FittedBox` below 14 sp for money. If a value cannot fit, the layout reflows or stacks instead of shrinking into illegibility.

| Role | Size / line height | Weight | Tracking |
|---|---|---|---|
| Page heading | 27 / 34 sp | 700 | -0.5 |
| Section heading | 19 / 26 sp | 600 | -0.2 |
| Card title | 15 / 21 sp | 600 | -0.1 |
| KPI amount | 22 / 28 sp (18 / 24 in compact 3-col) | 700 | -0.3 |
| KPI label | 12 / 16 sp | 600 | 0 |
| Body | 15 / 22 sp | 400 | 0 |
| Body strong | 15 / 22 sp | 600 | 0 |
| Supporting/caption | 12 / 16 sp | 400/500 | 0 |
| Button | 16 / 20 sp | 600 | 0 |
| Table body (PDF) | 8.4–9.0 pt | 400/600 | 0 |
| PDF report title | 16 pt | 700 | 0.2 |

Rules:

- Headings use near-black `textPrimary`, sentence case.
- Secondary text never falls below 12 sp in the UI. PDF footnotes never below 7.5 pt.
- Amounts never use abbreviations such as "₹5K". Use full Indian grouping and two decimals.
- Negative amounts keep the minus sign, e.g. `−₹800.00`. Use the typographic minus or ASCII hyphen consistently; the formatter should emit a normal `-` before `₹` for copy/paste safety, visually acceptable in Inter.
- Respect the system text scale. No global clamping. Layouts adapt.

### 6.4 Spacing, radii, elevation

**Spacing scale:** 4, 8, 12, 16, 20, 24, 32 dp. The brief's 8/12/16/24 are the primary rhythm.

| Element | Value |
|---|---|
| Screen horizontal padding | 18 dp (within 16–20 range) |
| Section gap | 24 dp |
| Card internal padding | 16–20 dp |
| KPI grid gap | 10–12 dp |
| List row internal padding | 14–16 dp |
| Major panel radius | 28 dp |
| Smaller card radius | 20 dp |
| Icon tile radius | 16 dp (large), 12 dp (small) |
| Input radius | 16 dp |
| Pill/chip radius | 999 dp |
| Primary button height | 56 dp |
| Secondary button height | 52 dp |
| Icon button hit target | 48 dp minimum |
| Card shadow | `BoxShadow(color: primary.withOpacity(0.07), blurRadius: 24, offset: Offset(0, 8))` |
| Card border | 1 dp `#DFE8F1` |
| Bottom nav | Rounded 24 dp top corners or floating 28 dp radius, white, soft shadow |

Shadows must remain subtle on the pale background. Use border + tinted shadow rather than heavy grey elevation. Cards should not look like floating boxes on every row; reserve elevation for major panels, bottom nav, sheets, and primary action surfaces.

### 6.5 Icon treatment

- Bundle/use **Material Symbols Rounded** via `material_symbols_icons` as a consistent approximation. The original icon family is not identifiable from the unavailable screenshot.
- Use filled symbols for selected navigation and outlined/rounded variants elsewhere where the package supports it.
- Prominent action: 46–52 dp rounded blue gradient tile, white icon.
- Secondary list/category: 38–44 dp pale blue tile, blue icon.
- Positive/refund: pale mint tile with `positive` icon; refund uses `undo`/`currency_exchange`, not a plus sign.
- Do not use emoji as category icons.
- Category icon mapping:

| Category | Icon concept |
|---|---|
| Breakfast | `free_breakfast` / `bakery_dining` |
| Lunch | `lunch_dining` |
| Dinner | `dinner_dining` |
| Tea & Snacks | `local_cafe` / `cookie` |
| Water | `water_drop` |
| Drinks | `local_drink` |
| Local Conveyance | `local_taxi` / `electric_rickshaw` |
| Bus / Train / Flight | `train` / `flight` |
| Hotel / Accommodation | `hotel` |
| Parking / Toll | `local_parking` / `toll` |
| Fuel | `local_gas_station` |
| Other | `receipt_long` |
| Advance | `account_balance_wallet` |
| Refund | `currency_exchange` / `undo` |
| Report | `description` / `picture_as_pdf` |
| Receipt | `receipt` / `photo_camera` |

Every icon-only control needs a `Semantics` label and a tooltip where appropriate. Icons are never the only signal for error/positive status.

### 6.6 Component inventory

Build these as reusable widgets before assembling screens:

- `AppScaffold`: gradient background, safe areas, optional scrolling, consistent horizontal padding.
- `PageHeader`: greeting/eyebrow, title, optional subtitle, actions, tour selector.
- `TourSelectorChip`: destination, dates, status dot, chevron; opens a modal.
- `GradientButton`: 56 dp, loading state, disabled state, optional leading icon.
- `SecondaryButton`: white/pale blue, border, icon.
- `IconTile`: gradient/primary or pale/blue variants, semantic label.
- `RoundedPanel`: white or pale-blue, border, radius, shadow toggle.
- `KpiCard`: label, amount, icon, supporting status; adaptive.
- `BudgetBar`: integer-percentage bar, cap at 100% width, actual percent text; handles zero advance.
- `SectionHeader`: title, action link, optional caption.
- `CategoryChip`: icon + label, selected state, 48 dp target.
- `QuickAddTile`: icon, label, optional pinned marker; tap and long-press semantics.
- `MoneyText`: tabular figures, sign handling, colour by semantic role, never truncates.
- `ExpenseRow`: category icon, title, subtitle, amount, time, receipt/refund badges.
- `DayGroupHeader`: date, daily net, count.
- `FilterBar`: search, date range, categories, clear-all.
- `EmptyState`: icon, title, explanation, primary/secondary action.
- `AsyncStateView`: loading/error/empty/data with retry.
- `ConfirmDialog`: destructive/neutral variants.
- `AmountPad`: keypad, preset chips, validation, formatted preview.
- `ReceiptThumbnail` / `ReceiptGallery`: add/replace/remove/preview/missing file.
- `StatusBanner`: info/success/warning/error; text and icon.
- `ProgressOverlay`: determinate/indeterminate, cancel when safe.
- `PdfToolbar`: preview, save, share, page count, generation time.
- `SettingsRow`, `SettingSwitch`, `DangerAction`.

### 6.7 Responsive layout rules

- Content max width on tablets: 720 dp, centred; the bottom nav may also be capped.
- KPI cards:
  - Try 3 columns at width ≥ 360 dp and text scale ≤ 1.15 **only if measured text fits**.
  - Measure the longest formatted amount and label with `TextPainter` at the target style.
  - If it does not fit, switch to three stacked full-width rows, preserving the order Given → Remaining → Spent.
  - At width < 360 dp or text scale > 1.3, always use stacked rows.
  - Never horizontal-scroll the KPI row; never hide a card; never abbreviate money.
- Quick Add grid: 4 columns ≥ 380 dp, 3 columns 320–379 dp, 2 columns only at very large text.
- Forms: single column; two-column rows only for short paired fields on tablets.
- Expense rows: amount may move to a second line at large text; never overlap the receipt badge.
- PDF is A4 portrait and unaffected by device text scale; it uses embeddable fonts and fixed print sizes.
- Bottom navigation: 4 destinations, always visible on top-level screens; hidden on full-screen forms/preview.
- Keyboard: forms scroll; sticky save bar sits above the keyboard and respects `viewInsets`.

### 6.8 Accessibility requirements

- Minimum 48×48 dp for all interactive targets, including icon buttons and chips.
- Contrast: text/background combinations must meet WCAG AA (4.5:1 body, 3:1 large text). Test `#647381` on white (should pass for normal text at 12 sp? verify; darken to `#5B6977` if not) and blue/white buttons.
- Do not use colour alone: positive/negative includes a label and/or icon.
- Add `Semantics` values such as "Given amount, ₹5,000.00, total company advances".
- TalkBack order: page title → tour → KPI cards in order → budget → actions → recent expenses.
- Announce validation errors with `SemanticsService.announce` and focus the first invalid field.
- Respect `MediaQuery.disableAnimations`; avoid essential motion.
- Support system font scaling up to 2.0 without clipping; test at 1.3 and 2.0.
- Avoid placeholder-only labels; use persistent field labels.
- Use `AutofillHints` for profile fields where appropriate.
- No gesture-only delete; provide an accessible menu/button.

### 6.9 Motion and feedback

- 180–240 ms `easeOutCubic` for sheet/modal transitions; 120 ms for chip selection.
- A single subtle fade/slide for KPI changes; do not animate every amount update for seconds.
- Show a progress indicator during report generation with phase text, not a fake percentage.
- Success snackbar after DB commit; error snackbar/banner with a retry when safe.
- Haptics: light impact on Quick Add success; medium on destructive confirmation. Respect platform/user settings.
- Avoid confetti or celebratory animations for financial actions.

### 6.10 Theme implementation

- Define `AppColors`, `AppTypography`, `AppSpacing`, `AppRadii`, `AppShadows` as immutable constants.
- Build a single `ThemeData` from a fixed `ColorScheme`; set `useMaterial3: true`.
- Set `scaffoldBackgroundColor` to transparent and paint the gradient in `AppScaffold`.
- Disable dynamic colour explicitly; never read wallpaper colours.
- Set `textTheme` from Inter with tabular figures for `MoneyText`.
- Set `inputDecorationTheme`, `filledButtonTheme`, `outlinedButtonTheme`, `chipTheme`, `bottomSheetTheme`, `dialogTheme`, `navigationBarTheme`, `snackBarTheme`.
- Keep `ThemeMode.light` in v1.0. Do not add a dark theme until the design has an approved dark reference; a broken automatic dark mode would violate the consistent appearance requirement.

---

## 7. Information architecture and screens

### 7.1 Navigation model

Use `go_router` with a `StatefulShellRoute.indexedStack` for the four top-level tabs so each tab preserves its scroll/filter state. Full-screen flows (expense form, PDF preview, backup/restore) sit above the shell and can use a modal presentation.

| Route | Screen | Notes |
|---|---|---|
| `/bootstrap` | Splash/bootstrap | Open DB, load profile/settings, choose active tour |
| `/onboarding` | First-run wizard | Optional; can be skipped |
| `/dashboard` | Dashboard tab | Default |
| `/expenses` | Expenses tab | Search/filter/list |
| `/reports` | Reports tab | Scope + generate + history |
| `/settings` | Settings tab | Profile, tours, backup, about |
| `/tours` | Tour list | Active/completed tabs |
| `/tours/new` | Create tour | Full-screen |
| `/tours/:tourId` | Tour overview | Details, status actions, advances link |
| `/tours/:tourId/edit` | Edit tour | Date-shrink guard |
| `/tours/:tourId/advances` | Advances list | Add/edit/delete |
| `/tours/:tourId/advances/new` | Advance form | Initial/additional |
| `/advances/:advanceId/edit` | Advance form | Recalc on save |
| `/expenses/new` | Manual expense form | `?tourId=&date=` |
| `/expenses/:expenseId` | Expense detail | Receipts, refunds, edit/delete |
| `/expenses/:expenseId/edit` | Edit expense form | Refund guard |
| `/expenses/:expenseId/refunds/new` | Add refund | Amount cap |
| `/reports/preview` | PDF preview | Receives a generation request/snapshot ID |
| `/reports/history` | Report history | Reopen/save/share |
| `/settings/profile` | Employee/company profile | Essential-field badges |
| `/settings/quick-add` | Quick Add preferences | v1.0 favourites; v1.1 presets |
| `/settings/backup` | Backup | Create/share/save |
| `/settings/restore` | Restore | Validate/confirm/replace |
| `/settings/storage` | Storage/cleanup | Orphaned receipts, report files |
| `/settings/about` | About/licenses | Offline/privacy statement |
| `/receipts/:receiptId` | Receipt viewer | Full-screen zoom |

Route guards:

- If no tour is selected, `/expenses`, `/reports`, and add flows show a "Create or select a tour" gate rather than crashing.
- Every route containing a `tourId` validates that the tour exists and that referenced records belong to it. Never trust a record ID alone.
- Completed-tour edit routes redirect to the tour overview with a "Reopen to edit" prompt.
- Unsaved forms use `PopScope` to confirm discard.

### 7.2 Bootstrapping

1. Initialize Flutter bindings and error handling.
2. Open Drift on a background isolate.
3. Run migrations; if migration fails, show a blocking recovery screen with "Retry" and "Restore from backup" (never silently wipe).
4. Load `EmployeeProfile` and `AppSettings`.
5. Resolve `activeTourId`; if invalid/deleted, fall back to the most recent active tour, then most recent completed tour, then null.
6. If onboarding is incomplete and no profile exists, route to onboarding; otherwise route to dashboard.
7. Reconcile orphaned receipt files (files with no DB row) and missing receipt references in the background; show a quiet warning in Settings, not a startup modal.

### 7.3 Onboarding (first run)

A three-step, skippable wizard:

1. **Welcome / identity:** app name, one-sentence value proposition, "Set up profile" and "Skip for now".
2. **Employee & company:** employee name (required for export, optional to skip now), employee code, designation, department, company name, company address, optional logo.
3. **First tour:** title, destination, purpose, start/end dates, optional initial advance (amount/date/ref) and "Create tour".

Rules:

- Skipping leads to a useful empty dashboard: "No tour yet" with Create Tour.
- Expenses can be recorded before the profile is complete, but export is blocked with a clear "Complete employee and company name" action.
- The initial advance is optional. A tour with no advance is valid.
- The profile can be edited later in Settings.
- No fake/demo data is created.

### 7.4 Dashboard

The dashboard must show exactly **three top KPI cards** immediately below the page heading and selected-tour information. Nothing else may be inserted between the tour information and those three cards.

#### 7.4.1 Structure

```
[Greeting / small eyebrow]                     [Profile avatar]
Tour Dashboard
[Selected tour chip/card: Pune · 03–06 Dec · Active · Purpose]
[Given Amount] [Remaining Amount] [Spent Amount]     ← exactly 3, in this order
[Budget used panel]
[Quick Add panel]
[Today's spending small card]
[Recent expenses, grouped by date]
[Add Expense primary gradient button]
[Add Advance] [Generate PDF Report]
[Bottom navigation]
```

#### 7.4.2 Selected-tour information

- A white/pale-blue panel or chip row, not a fourth KPI.
- Shows destination, date range, active/completed status, and purpose (truncated to one line with expand in tour details).
- Tapping opens the tour selector; an overflow menu offers Tour details, Edit tour, Add advance, Complete/Reopen, and (if empty) Delete.
- Completed status is mint/neutral, not a success checkmark implying approval.
- If no tour exists, skip the KPI cards and show the "Create your first tour" empty state.

#### 7.4.3 Exactly three KPI cards

| Order | Label | Value definition | Supporting line |
|---|---|---|---|
| 1 | Given Amount | Σ advances | "Company funds received" |
| 2 | Remaining Amount | Given − Spent | If ≥ 0: mint dot + "Balance available"; if < 0: red text + "Extra spent" |
| 3 | Spent Amount | Gross expenses − refunds | "Net of refunds" when refunds > 0 |

Visual:

- White cards with pale-blue icon tiles; the Remaining card may use a pale-blue wash but must keep the same structure.
- Label 12 sp semibold; amount 22 sp bold (18–20 sp in compact 3-column); supporting line 11–12 sp.
- Given icon: wallet; Remaining icon: account balance/pie; Spent icon: receipt.
- Entire card is not a button. A semantic label combines label/amount/meaning.
- Amount colour is `textPrimary`, except a negative Remaining amount, which is `error` red and keeps the minus sign. Supporting status text uses mint for positive/zero and red for negative; colour is always paired with a label.
- No filtering, category selection, or date range may change these values. A caption below the cards explicitly says "Full-tour totals for this tour".
- Update immediately after a successful database change via the reactive ledger stream. Do not wait for a screen refresh.
- On first render with no transactions: Given ₹0.00, Remaining ₹0.00, Spent ₹0.00 (if a tour exists but has no advance/expenses). A tour with ₹5,000 advance shows Given ₹5,000.00, Remaining ₹5,000.00, Spent ₹0.00.

#### 7.4.4 Budget-used indicator

Below the KPI cards, a compact panel:

- If Given > 0:
  - integer arithmetic percentage; bar capped at 100% width;
  - text shows the actual percentage, even above 100% (e.g. "116.0% of advance used");
  - label "₹X of ₹Y advance used";
  - normal blue bar below 100%; warning/error styling if > 100% or if remaining < 0.
- If Given = 0:
  - do not divide; show "No company advance recorded" and a CTA "Add advance";
  - if expenses exist, show "Spent ₹X with no advance" in error styling.
- Never use the daily budget here; this is the tour advance usage.
- Accessible semantics include the actual percentage and remaining balance.

#### 7.4.5 Quick Add panel

- Section header "Quick add" + "All categories".
- 8 tiles visible on the dashboard (Breakfast, Lunch, Dinner, Tea/Snacks, Water, Drinks, Local Travel, Other); "All" opens the full 12-tile sheet including Train/Flight, Hotel, Parking/Toll, Fuel.
- Each tile: icon tile, short label, optional pinned marker.
- Tapping opens the amount pad with that category selected.
- Manual Add link always visible: "Enter full details".
- If the selected tour is completed, the panel is replaced with a "Tour completed" banner and a "Reopen tour" button. Reports remain available.

#### 7.4.6 Today summary

- Small pale-blue inset panel.
- Date label, today's net spend, entry count, and daily average for the tour so far.
- Net today = today's gross expenses − today's refunds; label "Net today" so a refund can make it lower/negative.
- If today is outside the tour, show "—" or the last tour day? Use "Today is outside this tour" and no number, to avoid implying relevance.
- Does not affect KPIs.

#### 7.4.7 Recent expenses

- Last 5–7 entries, grouped by date with daily net subtotals.
- Each row: category icon, description/merchant fallback, time, amount, receipt icon if attached, refund badge if applicable.
- Tap → expense detail.
- "View all" → Expenses tab.
- Empty state: "No expenses yet. Add your first tea, cab, or hotel bill." with Quick Add and Manual Add actions.
- If no tours: "Create a tour to start tracking."

#### 7.4.8 Actions

- **Add Expense** is the most prominent action: full-width 56 dp primary gradient button.
- **Add Advance** is accessible as a secondary pale-blue button; also in the tour menu and Advances screen.
- **Generate PDF Report** is a white/blue outlined button with a report icon; disabled with an explanatory label if the profile is incomplete or no transactions exist.
- Buttons never lie about state: "Saving…", "Generating…", disabled while in flight.
- Bottom navigation is not used as the add button; avoid ambiguous central-FAB patterns.

#### 7.4.9 KPI edge cases

| Case | Expected |
|---|---|
| ₹5,000 advance, no expenses | Given ₹5,000.00; Remaining ₹5,000.00; Spent ₹0.00 |
| ₹5,000 advance, ₹750 expenses | Given ₹5,000.00; Remaining ₹4,250.00; Spent ₹750.00 |
| ₹5,000 advance, ₹5,800 expenses | Remaining `−₹800.00`, red, supporting "Extra spent"; message "Extra spent: ₹800.00" |
| No advance, ₹400 expenses | Given ₹0.00; Remaining `−₹400.00`; Spent ₹400.00; budget panel says no advance |
| Advance ₹5,000, expense ₹5,000 | Remaining ₹0.00; "No balance"; not "paid" or "approved" |
| Expense ₹1,000, refund ₹100 | Gross ₹1,000; Spent ₹900; Given unchanged |
| Refund linked after tour end | Full-tour Spent reduced, report includes it; completed tour must be reopened to add it |

### 7.5 Expenses tab

#### 7.5.1 Header and controls

- Page title "Expenses" + tour chip.
- Search field with debounced query (250 ms) over description, merchant/location, bill/receipt ref, route, and notes? Search all textual fields except internal IDs.
- Date filter: quick chips Today, Yesterday, This tour, Custom. Custom opens a start/end date picker.
- Category filter: multi-select chips from the 12 categories, with an "All" state.
- Clear-all action visible when any filter is active.
- A small "Full-tour balance is unchanged by filters" caption or info icon near the filtered total.

#### 7.5.2 List

- Group entries by local expense date, newest first by default. Within a day, sort by optional time ascending, then `createdAtUtc`, then ID. Refunds are shown as separate mint/blue rows with a `Refund` label, negative amount, refund date, and a reference to the original expense; the original expense row also shows a small refund badge with the cumulative refunded amount. This is the single presentation used everywhere.
- Day header: `Wed, 03 Dec` + daily net (not gross only) + entry count.
- Each row: 40–44 dp pale-blue icon tile, category label, description/merchant, time, amount, receipt indicator, refund indicator.
- Daily subtotal row at the end of each group:
  - If no refunds: "Day total ₹X".
  - With refunds: "Gross ₹X · Refunds −₹Y · Net ₹Z".
- Filtered total banner at the top of results: "Filtered result: 8 entries · Net ₹X" and a note that dashboard KPIs remain full-tour. Always show filtered gross/refunds/net if refunds are included.
- Empty states:
  - No tour: Create/select tour.
  - No expenses: "No expenses recorded" + Quick Add / Manual Add.
  - No filter results: "No expenses match these filters" + Clear filters.
- FAB or bottom action: "Add expense" opens Quick Add.
- Swipe actions are optional; use a row menu for Edit/Delete/Refund so actions remain accessible.

#### 7.5.3 Expense detail

Display:

- Amount prominently, category tile, description, date, time, merchant/location, payment method, bill/ref, notes.
- Conveyance card: from/to, mode, ticket/vehicle ref.
- Receipt gallery with thumbnails and `No receipt attached` honest label. Missing files show a "File missing" badge and actions to reattach/remove.
- Refund section: list of refunds (date, amount, reason), cumulative refunded, remaining refundable, and "Add refund".
- Actions: Edit, Duplicate, Add refund, Delete.
- Completed tour: read-only banner with "Reopen tour" action. Delete/refund/edit disabled until reopened.
- Delete confirmation includes the amount/category and warns that reports will change. If refunds exist, block with "Refunded ₹X. Delete or reduce refunds first."

#### 7.5.4 Manual expense form

Fields and order:

1. **Amount** — large ₹ field + Indian-formatted preview; numeric keypad; max ₹99,99,99,999.99; >0; up to 2 decimals.
2. **Category** — 12 icon tiles/chips, required.
3. **Date** — defaults today; date picker; must be within selected tour dates; if outside, show inline error + "Extend tour dates" action.
4. **Time** — optional; default blank; 24-hour picker with readable display.
5. **Description / particulars** — optional but strongly encouraged; 240 character limit; counter; used in report.
6. **Merchant / location** — optional; 120 characters.
7. **Payment method** — Cash, UPI, Card, Other; default from settings; required.
8. **Bill / receipt number** — optional; 60 characters; no auto-generation.
9. **Conveyance details** for conveyance/transport/fuel/parking categories: From, To, Mode, Vehicle/ticket reference; optional per brief except category/amount/date.
10. **Receipts** — up to 5 images; camera/gallery; thumbnails; replace/remove/preview; optional.
11. **Notes** — optional; 1,000 characters; not printed in the main table by default, but available in detail and optionally as a report footnote (v1.1).
12. **Selected tour** — shown read-only in the header; cannot accidentally change it mid-form.

Form behaviour:

- Save button: "Save expense"; disabled while saving; shows spinner and "Saving…".
- Validation runs on submit, focuses/scrolls to the first invalid field, and uses inline text plus semantics.
- "Saved" only after DB commit. Then pop and show a success snackbar with details.
- A draft is kept across configuration changes. On discard/back, prompt if dirty.
- If tour dates are extended from the form, return and revalidate; do not silently save an out-of-range date.
- Receipt errors (permission denied, picker cancelled, file decode failure) do not block save unless the user explicitly attached a broken file; show a warning and allow save without receipt.
- Switching category away from conveyance asks before clearing route fields.
- Repeated save taps reuse the same client-generated ID; the repository returns the existing row instead of inserting a duplicate.
- Editing a saved expense uses the same ID; the amount cannot go below the total refunded.
- The form remains usable offline; no network waits.

### 7.6 Tour screens

#### 7.6.1 Tour list/selector

- Tabs: Active, Completed (history).
- Each card: title, destination, date range, purpose (one line), status badge, Spent/Remaining summary, entry count.
- Tap selects the tour and returns to the previous screen/dashboard.
- "New tour" action.
- Completed cards show "Reopen" action in details.
- Empty active state + completed history empty state.
- Never mix totals; each card loads its own tour's ledger.

#### 7.6.2 Create/edit tour

Fields:

- Tour title (required; 80 chars).
- Destination/locations (required; 120 chars).
- Purpose of travel (required; 240 chars).
- Start date, end date (required; end ≥ start).
- Optional project/client reference (80 chars).
- Optional notes (1,000 chars).
- Initial advance (optional; create only; amount/date/reference; default today).
- Status is `active` on creation; editing can complete/reopen via separate actions.
- No daily budget field in v1.0.

Validation:

- Required fields non-empty after trim.
- Dates valid; end ≥ start; no expense outside a shrunken range.
- Initial advance >0 if entered; date can be before/after travel dates.
- Save only after DB success; set newly created tour active.
- If editing changes the selected tour's dates/title, the tour selector and dashboard header update reactively.

#### 7.6.3 Tours history

- Completed tours remain visible and selectable.
- Totals never reset on completion.
- Reopen is a deliberate action with a confirmation, available even if a PDF was generated.
- Report history is retained across reopen.
- No deletion from the history card unless the empty-tour rule/danger flow is satisfied.

### 7.7 Advances

- Screen header shows total advances for the tour and the rule: "Advances increase Given and Remaining; they do not increase Spent."
- List sorted by received date descending, then created time.
- Rows: amount, received date, method, reference/note; edit/delete menu.
- Add advance form: amount >0, received date (default today), optional payment method, optional reference/note.
- Initial advance created during tour setup appears in this list and can be edited.
- Editing/deleting recalculates the ledger immediately.
- Empty state: "No company advance yet. Expenses can still be recorded; remaining will be negative." + Add advance.
- Support advances received before travel start and after end (full report includes them).
- Do not use "income" language; these are company funds, not employee income.

### 7.8 Reports tab

#### 7.8.1 Scope selection

- Segmented control or radio cards: Complete tour, Single day, Date range.
- Single day: date picker default today/clamped to the financial span.
- Date range: start/end pickers; inclusive; end ≥ start.
- Quick presets: Full tour, Today, Tour start/end, Custom.
- A scope summary card shows:
  - travel period vs financial reporting period;
  - transaction count;
  - opening balance (partial scopes);
  - projected closing balance;
  - receipt count and missing-receipt count.
- For single-day/range, show "Opening balance = all earlier transactions in this tour" explicitly to avoid the common mistake of subtracting one day's expenses from the whole advance.

#### 7.8.2 Readiness checks

- Employee name and company name required. If missing, a warning card "Complete employee and company details before export" with a link to Settings → Profile. Generate is disabled or routes to complete the profile; the user must not get a fake "submission-ready" PDF.
- No transactions in scope: disable generate and show "No financial records in this period."
- Receipts: show "X entries · Y receipts · Z entries without receipts"; no blocks.
- Completed tour: information only ("Tour completed on …").
- Full-tour vs period statement label is shown before generation.

#### 7.8.3 Generation

- "Generate report" primary gradient button.
- While generating: modal progress with phases (Preparing data, Calculating, Building pages, Preparing preview) and a Cancel action when safe.
- Duplicate taps are blocked at the controller level, not just the button.
- Generation uses a consistent `ReportSnapshot`; edits made after the snapshot cannot change that report.
- On success: navigate to PDF preview; persist a `ReportExport` row with report number/totals/scope/time/file.
- On failure: stay on Reports, preserve scope, show actionable error and retry.
- Do not show "Report generated" until bytes are valid and the private copy is written.

#### 7.8.4 Report history

- List generated reports newest first with report number, scope, period, generated time, totals, page count, and file status (available/missing).
- Actions: Preview, Save a copy, Share, Delete history entry + private file (with confirmation). Deleting a report file does not delete financial records.
- If an old report file is missing, offer "Regenerate from current records" and clearly label it as regeneration, not the original file.
- Report numbers are unique and stored. Do not reuse a number after deletion.

### 7.9 PDF preview

- Full-screen, read-only A4 preview with page navigation/zoom from the `printing` preview or an equivalent local renderer.
- Header: report title/scope, page count, generated time.
- Bottom/toolbar actions: **Save PDF**, **Share PDF**, **Regenerate**, Close.
- Save: system SAF dialog; cancellation returns without a success message. Write completes before success.
- Share: Android share sheet; if the user cancels, do not report "Shared".
- Preview must work offline; no external viewer or network.
- If the private file was deleted but bytes are still in memory, Save/Share can still work; otherwise offer regeneration.
- Do not allow editing the report content in preview.
- Handle back with an unsaved-draft-style guard only if a save is actively in progress.

### 7.10 Settings

Sections:

1. **Employee & company** — profile completeness, edit, logo.
2. **Tours** — active, completed, create/select.
3. **Preferences** — default payment method; PDF include receipts by default; Quick Add favourites; theme "Light (fixed)" with explanation; no dynamic colour.
4. **Reports** — report history; default scope is complete tour; no direct folder browser, so saved copies are handled through the system SAF picker.
5. **Backup & restore** — last backup time, create backup, restore, format/version explanation, warning that backups are unencrypted in v1.0.
6. **Storage** — database/receipt/report sizes; clean orphaned files; missing files list; no silent deletion of referenced receipts.
7. **Privacy** — offline-only, no analytics, permissions explanation, app backup disabled.
8. **About** — version/build, licenses, offline/privacy statement. Do not fabricate company support or contact details; omit the row if no real support channel exists.
9. **Danger zone** — delete empty tours; delete all app data; reset onboarding. Typed confirmation, automatic backup offer, no accidental one-tap wipe.

Settings must show real values and every row must work. No "coming soon" rows unless clearly labelled and non-interactive.

### 7.11 Profile screen

- Employee name (required for export; marked "Required for reports").
- Employee code, designation, department (optional).
- Company name (required for export; marked).
- Company address (optional, multiline).
- Company logo (optional): pick from gallery, preview, replace/remove; copy into app storage; max 512 px long edge; missing file fallback to company name.
- Contact email/phone are not in the brief; do not add without approval. If added later, they must also appear in the report header intentionally.
- Save only after DB success; user can record expenses while incomplete.
- A completeness checklist shows what is missing for export, not a blocking modal during normal use.

### 7.12 Backup/restore screens

- **Create backup:**
  - Explain contents (records, settings, receipts, logo, report metadata; optionally report PDFs).
  - Show estimated counts/size.
  - Generate in an isolate; progress; cancel.
  - Save via SAF or share the `.tetbackup` file.
  - Verify file exists and size/checksum before success.
  - Update `lastBackupAtUtc` only after success.
- **Restore:**
  - Pick `.tetbackup` via SAF.
  - Validate manifest, format version, schema version, checksums, JSON shapes, FK relationships, money/refund invariants, duplicate IDs, receipt file presence.
  - Show a preview: app version, creation time, tour/expense/receipt counts, total size, missing files.
  - Require explicit "Replace all current data" confirmation with a warning. Optionally offer "Back up current data first".
  - Stage restore; never overwrite live data until validation and staging succeed.
  - On success, close/reopen the DB, invalidate providers, route to dashboard; show counts imported.
  - On failure, leave existing data untouched and show a precise error.
- v1.0 backup is a ZIP, unencrypted. State this honestly in the UI. Encrypted backup is v1.2.

---

## 8. Financial rules and calculation layer

### 8.1 Integer money model

- Store money as **integer paise** in SQLite (`INTEGER`, 64-bit) and in Dart as `int` (64-bit on Android).
- Never store, sum, or compare money using `double` or `float`.
- Input cap: **₹99,99,99,999.99** = `9_999_999_999_999` paise. This is far below `9.22e18`, avoids display/PDF overflow, and is generous for a tour.
- Reject negative amounts in forms. Corrections are made by editing/deleting the record, never by entering a negative expense/advance.
- Refunds are stored as positive paise with a separate transaction type; they are subtracted, not stored as negative expenses. This keeps the audit meaning explicit.
- Money formatting is done with an integer-based formatter, not `NumberFormat.currency` and not division to `double`, to avoid any precision ambiguity. It must produce Indian grouping:

```text
0          -> ₹0.00
30         -> ₹0.30
75000      -> ₹750.00
500000     -> ₹5,000.00
12345678   -> ₹1,23,456.78
-80000     -> -₹800.00
```

- The PDF uses the same formatter. A different formatter may produce grouping differences and is therefore forbidden.
- Percentage display may use integer basis points/tenths; no financial total depends on a floating percentage.

### 8.2 Money parsing

Accept user input such as:

- `750`
- `750.5` → ₹750.50
- `750.50`
- `1,23,456.78`
- `₹ 1,234.5` (UI may strip the symbol before parsing, but the parser can tolerate it)

Reject:

- empty, `0`, negative, more than two decimal places;
- multiple decimal points;
- non-digit junk;
- values above the cap;
- exponent notation, `NaN`, `Infinity`;
- a decimal point with no digits after it (reject `750.` with a clear message).

Algorithm:

1. Trim whitespace.
2. Remove a single leading `₹` and thousands separators `,` and narrow no-break spaces.
3. Match `^\d+(\.\d{1,2})?$`.
4. Split integer/fraction; pad fraction to two digits.
5. Use integer arithmetic: `rupees * 100 + paise`.
6. Reject > cap and <= 0 (for transaction amounts).
7. Never call `double.parse`.

### 8.3 Local dates and times

- `LocalDate` is stored as a strict ISO `yyyy-MM-dd` **text** in the database, representing the user-selected local calendar date. It is never converted through UTC.
- `LocalTime` is optional, stored as `HH:mm` text.
- Technical timestamps (`createdAtUtc`, `updatedAtUtc`, `completedAtUtc`) are UTC epoch milliseconds.
- The device timezone may change; a historical expense must not move to another day. Local date text guarantees this.
- Date comparisons use the ISO text (lexicographic order equals chronological order) or parsed `LocalDate` values, never `DateTime` local conversion.
- "Today" is computed from the device's current local date at the time of entry. If the device timezone changes later, existing dates stay as entered.
- Report generation timestamp includes an explicit timezone offset/abbreviation, e.g. `03 Dec 2026, 18:42 (GMT+05:30)`.
- CSVs/backups must preserve local date strings exactly.

### 8.4 Core definitions

For the selected tour, over the entire tour's dataset:

```text
Given Amount       = Σ advance.amountPaise
Gross Expenses     = Σ expense.amountPaise
Recorded Refunds   = Σ refund.amountPaise
Spent Amount       = Gross Expenses − Recorded Refunds
Remaining Amount   = Given Amount − Spent Amount
```

Equivalent:

```text
Remaining = Given − (Gross − Refunds)
          = Given − Gross + Refunds
```

Interpretation:

- **Remaining** is the tour expense-account balance, not the physical cash in the employee's wallet. A UPI payment, card payment, or cash payment all affect the same balance.
- A payment method never changes a formula.
- Advances increase Given and Remaining. They do **not** increase Spent.
- Refunds reduce Spent and increase Remaining. They are **not** advances and never increase Given.
- A tour may have zero advances; expenses then produce a negative remaining amount.
- A positive remaining balance is not automatically "money to return" until the tour is complete; the report labels it as a settlement position, not a completed transfer.

### 8.5 Invariants

These must hold in the database, repository, ledger engine tests, and backup validation:

1. `advance.amountPaise > 0`.
2. `expense.amountPaise > 0`.
3. `refund.amountPaise > 0`.
4. `refund.expenseId` references an expense in the same tour.
5. `sum(refunds for expense) <= expense.amountPaise`.
6. Deleting an expense is forbidden while it has refunds.
7. Reducing an expense amount below its refunded total is forbidden.
8. Every financial record belongs to exactly one existing tour.
9. Expense date is within `[tour.startDate, tour.endDate]` after any tour-date edit.
10. Refund date is `>= linked expense date` and may be after `tour.endDate`.
11. Advance dates may be before, during, or after the travel dates.
12. Given, Gross, Refunds, Spent, and Remaining are derived; no stored cached totals may diverge.
13. Money is integer paise and never floating point.
14. The sum of per-day net amounts equals Spent (for all transaction dates).
15. The sum of category net amounts equals Spent.
16. The sum of period transaction effects plus opening equals closing.
17. Reports use the same snapshot and formulas as the in-app ledger.
18. A completed tour cannot have records edited until reopened.
19. A refund cannot be linked across tours.
20. A repeated Save must not create duplicate financial records.

### 8.6 Day ledger algorithm

For all dates that contain at least one transaction in the relevant scope:

```text
For each date D, in ascending order:
  grossD    = Σ expenses with expenseDate == D
  refundsD  = Σ refunds with refundDate == D
  advancesD = Σ advances with receivedDate == D
  netD      = grossD − refundsD
  openingD  = givenBefore(D) − grossBefore(D) + refundsBefore(D)
  closingD  = openingD + advancesD − grossD + refundsD
             = openingD + advancesD − netD
```

Where `givenBefore`, `grossBefore`, and `refundsBefore` include all transactions with dates strictly earlier than D **in the full tour**, not just the selected report range. This is essential for period reports.

The day summary table shows:

| Opening | Advances | Gross | Refunds | Net | Closing |
|---:|---:|---:|---:|---:|---:|

For a complete tour, the first day's opening is ₹0.00 (unless there are advances/refunds dated before the first expense day, in which case those earlier dates should also be day rows or the opening correctly reflects them). Include dates for advances/refunds even if they have no expenses, so the ledger reconciles.

### 8.7 Period report algorithm

For a selected date range `[Pstart, Pend]` (inclusive), for the selected tour:

```text
Opening Balance =
  Σ advances with date < Pstart
  − Σ expenses with date < Pstart
  + Σ refunds with date < Pstart

Advances in Period = Σ advances with Pstart <= date <= Pend
Gross in Period    = Σ expenses with Pstart <= date <= Pend
Refunds in Period  = Σ refunds with Pstart <= date <= Pend

Closing Balance = Opening Balance + Advances in Period
                  − Gross in Period + Refunds in Period
```

Requirements:

- Include all earlier transactions from the same tour when calculating opening, including transactions before the travel start date.
- Exclude transactions after the period end from the closing.
- Do not use the full-tour Given/Remaining as the period closing.
- A single-day report is simply a period where start = end.
- If an expense's refund has a different date, the expense remains gross on its date and the refund appears on the refund date. This is why period reports can show a refund with no same-day expense.
- For complete-tour scope, report period covers all transactions. It must include advances before travel and refunds after travel. If the financial span differs from the travel span, show both explicitly in the header.

### 8.8 Refund rules in detail

- Refund action lives on an existing expense.
- Fields: amount (positive paise), refund date (default today, must be ≥ original expense date), optional reason/note.
- Maximum refundable for the expense = `expense.amountPaise − sum(existing refunds)`.
- The UI must display the remaining refundable before allowing entry.
- The repository performs the check inside a transaction; a SQLite trigger provides a second layer of protection.
- Multiple partial refunds are allowed until the total equals the expense.
- A refund reduces Spent immediately and appears in:
  - expense detail;
  - transaction history as a distinct refund row;
  - daily net/subtotals on the refund date;
  - category net summary;
  - period/full PDF tables and totals.
- Refund does not change Given.
- Refund does not change the original expense amount or its gross contribution.
- Editing the original expense amount:
  - must remain ≥ cumulative refunds;
  - may change category/description/date;
  - recalculations are immediate.
- Deleting the original expense:
  - blocked if refunds exist;
  - instructs the user to delete/reduce refunds first;
  - after refunds are removed, deletion is allowed with confirmation.
- Deleting a refund is allowed; recalculates Spent and remaining.
- A refund with the same date as the expense is shown after expense rows in the day for clarity, while totals include it in that day.

### 8.9 Overspending

Example: advance ₹5,000, gross expenses ₹5,800, no refunds.

| Metric | Value |
|---|---:|
| Given Amount | ₹5,000.00 |
| Gross Expenses | ₹5,800.00 |
| Refunds | ₹0.00 |
| Spent Amount | ₹5,800.00 |
| Remaining Amount | −₹800.00 |
| Supporting text | "Extra spent: ₹800.00" |

- Saving is allowed; never block overspend.
- The negative remaining amount is preserved and displayed with a minus sign.
- The budget bar is capped at 100% visually, but the label shows `116.0%`.
- Full-tour report settlement label: **"Excess expenses to claim from company."**
- Do not label it "approved", "reimbursed", "paid", or "settled" unless a future workflow records that separately.

### 8.10 Zero and exact-balance cases

| Scenario | Given | Gross | Refunds | Spent | Remaining | Label |
|---|---:|---:|---:|---:|---:|---|
| No advance, no expenses | 0 | 0 | 0 | 0 | 0 | No balance |
| No advance, ₹400 expenses | 0 | 400 | 0 | 400 | −400 | Excess expenses to claim |
| ₹5,000 advance, no expenses | 5,000 | 0 | 0 | 0 | 5,000 | Advance balance to return |
| ₹5,000 advance, ₹5,000 expenses | 5,000 | 5,000 | 0 | 5,000 | 0 | No balance |
| ₹5,000 advance, ₹5,000 gross, ₹100 refund | 5,000 | 5,000 | 100 | 4,900 | 100 | Advance balance to return |
| Rounding example ₹0.10 + ₹0.20 | 0 | 0.30 | 0 | 0.30 | −0.30 | Exact 30 paise |

"Advance balance to return" is a calculated settlement label, not proof that money was returned. The report includes a disclaimer.

### 8.11 Acceptance fixture

The exact fixture required by the brief:

| Day | Opening | Advances | Expenses | Refunds | Closing |
|---|---:|---:|---:|---:|---:|
| Day 1 | ₹0.00 | ₹5,000.00 | ₹1,000.00 | ₹0.00 | ₹4,000.00 |
| Day 2 | ₹4,000.00 | ₹1,000.00 | ₹3,200.00 | ₹0.00 | ₹1,800.00 |
| Day 3 | ₹1,800.00 | ₹0.00 | ₹2,200.00 | ₹100.00 | −₹300.00 |

Expected full-tour results:

| Metric | Expected |
|---|---:|
| Given Amount | ₹6,000.00 |
| Gross Expenses | ₹6,400.00 |
| Recorded Refunds | ₹100.00 |
| Spent Amount | ₹6,300.00 |
| Remaining Amount | −₹300.00 |
| Day 3-only opening | ₹1,800.00 |
| Day 3-only closing | −₹300.00 |
| Day 3-only settlement label | Period statement; closing balance −₹300.00 |

Test details:

- Day 1 expense ₹1,000; Day 2 expenses total ₹3,200 (for example two same-category expenses to test multiple entries); Day 3 gross ₹2,200 with a ₹100 refund linked to one Day 3 expense.
- The refund reduces Day 3 net to ₹2,100 and full-tour Spent to ₹6,300.
- The refund must not increase Given beyond ₹6,000.
- A Day 3-only report must not show Remaining as −₹300 by subtracting the whole advance; it must show Opening ₹1,800 → Closing −₹300.
- Add assertions that the sum of daily net equals Spent and sum of category net equals Spent.

### 8.12 Category summaries

For each category used in the scope:

```text
categoryGross   = Σ expense amounts in category
categoryRefunds = Σ refunds linked to expenses in category
categoryNet     = categoryGross − categoryRefunds
```

- The category summary must reconcile to Spent: `Σ categoryNet = Spent`.
- Advances are not a category.
- Include refunds in the category of the linked expense, even if the refund date is outside the period for a complete-tour report. For a period report, include only refunds dated within the period; the period category net therefore reconciles to period net, not full-tour Spent. Label this clearly.
- Sort by the fixed category order, then include a grand total row.
- If a category has zero in the scope, omit it from the summary (or show it only in a full breakdown; choose omit for a clean statement).

### 8.13 Display rules

- Given/Spent/Remaining always show two decimal places, Indian grouping.
- Negative remaining: `-₹800.00`; use red plus "Extra spent: ₹800.00".
- Positive remaining: no plus sign; mint status. Zero: "No balance" in neutral/mint.
- Do not use parentheses for negative amounts in the app; use a minus sign. In PDF, a minus sign plus a `Refund` label is clearest. Accounting parentheses are optional but must be consistent; choose minus.
- Do not round away paise. Do not display `₹750` without `.00` in financial contexts.
- The dashboard must show full-tour figures even when the Expenses tab has filters. A caption makes this explicit.
- Aggregated labels use "Spent Amount" rather than "Total Spend" to match the brief; dashboard KPI labels must be exactly "Given Amount", "Remaining Amount", "Spent Amount".

### 8.14 Percentage calculation

Use integer math for the budget-used text:

```text
tenthsOfPercent = givenPaise == 0 ? null : (spentPaise * 1000) ~/ givenPaise
displayPercent  = tenthsOfPercent / 10  // only at formatting boundary
```

- Example: 75000 / 500000 → 150 → 15.0%.
- Overspend example: 580000 / 500000 → 1160 → 116.0%.
- Bar width uses `min(tenthsOfPercent, 1000) / 1000` as a double only for painting width, never for money.
- If given = 0: no percentage; show "No advance recorded".
- If spent is negative (data corruption), treat as an error, not a negative percentage.

---

## 9. Data architecture and schema

### 9.1 Entity relationship overview

```text
EmployeeProfile (single row)
        │ (not a FK; profile is global)
        ▼
Tour 1 ──────< Advance
  │
  ├──────────< Expense 1 ──────< ExpenseRefund
  │                │
  │                └──────────< ReceiptAttachment
  │
  └──────────< ReportExport

AppSettings (single row) ── activeTourId ──> Tour
```

All financial tables carry `tourId` even where it is derivable through an expense, so every query can enforce tour isolation efficiently and accidental cross-tour links are detectable.

### 9.2 Identifier policy

- Use **UUID v4** strings generated on-device with `uuid`.
- IDs are stable across backup/restore and are not reused after deletion.
- The employee profile uses a fixed primary key `'primary'`; enforce only one row.
- App settings use fixed primary key `1` or `'primary'`.
- Report export IDs are UUIDs; report numbers are human-readable and unique.
- Never use SQLite auto-increment IDs for financial records, because they are device-local and awkward to preserve through backup/restore. (An internal integer rowid may still exist in SQLite; do not expose it as the business ID.)

### 9.3 Tables

#### EmployeeProfile

| Column | Type | Constraints | Notes |
|---|---|---|---|
| `id` | TEXT | PK, fixed `'primary'` | one profile |
| `employeeName` | TEXT | NOT NULL, default `''` | required for export, not for recording |
| `employeeCode` | TEXT | NULL | optional |
| `designation` | TEXT | NULL | optional |
| `department` | TEXT | NULL | optional |
| `companyName` | TEXT | NOT NULL, default `''` | required for export |
| `companyAddress` | TEXT | NULL | optional, multiline |
| `logoRelativePath` | TEXT | NULL | relative to app support dir |
| `createdAtUtc` | INTEGER | NOT NULL | epoch ms UTC |
| `updatedAtUtc` | INTEGER | NOT NULL | epoch ms UTC |

Validation: trim strings; max lengths (name 120, code 40, designation 80, department 80, company 160, address 500). Empty name/company is allowed while recording; export readiness blocks until both non-empty.

#### Tour

| Column | Type | Constraints | Notes |
|---|---|---|---|
| `id` | TEXT | PK | UUID |
| `title` | TEXT | NOT NULL | 80 chars |
| `destination` | TEXT | NOT NULL | 120 chars |
| `purpose` | TEXT | NOT NULL | 240 chars |
| `projectClientRef` | TEXT | NULL | 80 chars |
| `notes` | TEXT | NULL | 1,000 chars |
| `startDate` | TEXT | NOT NULL | ISO `yyyy-MM-dd` |
| `endDate` | TEXT | NOT NULL | ISO `yyyy-MM-dd`, >= start |
| `status` | TEXT | NOT NULL | `active` or `completed`; CHECK |
| `completedAtUtc` | INTEGER | NULL | set only when completed |
| `createdAtUtc` | INTEGER | NOT NULL | UTC |
| `updatedAtUtc` | INTEGER | NOT NULL | UTC |

Indices: `(status, startDate)`, `(startDate)`.  
Checks: status enum; end >= start; non-empty title/destination/purpose (trim at repository; SQL CHECK can enforce length > 0).

Do **not** store cached totals. They are derived.

#### Advance

| Column | Type | Constraints | Notes |
|---|---|---|---|
| `id` | TEXT | PK | UUID |
| `tourId` | TEXT | NOT NULL, FK Tour(id) ON DELETE CASCADE | tour isolation |
| `amountPaise` | INTEGER | NOT NULL, CHECK > 0 | int64 |
| `receivedDate` | TEXT | NOT NULL | ISO local date |
| `paymentMethod` | TEXT | NULL | Cash/UPI/Card/Bank Transfer/Other (optional) |
| `reference` | TEXT | NULL | 80 chars; cheque/UTR/note |
| `note` | TEXT | NULL | 240 chars |
| `createdAtUtc` | INTEGER | NOT NULL | UTC |
| `updatedAtUtc` | INTEGER | NOT NULL | UTC |

Indices: `(tourId, receivedDate)`.  
Advances may be dated outside travel dates. Deleting/editing recalculates by derivation.

#### Expense

| Column | Type | Constraints | Notes |
|---|---|---|---|
| `id` | TEXT | PK | UUID generated once per form session |
| `tourId` | TEXT | NOT NULL, FK Tour(id) ON DELETE CASCADE | |
| `expenseDate` | TEXT | NOT NULL | ISO local date |
| `expenseTime` | TEXT | NULL | `HH:mm`, optional |
| `categoryCode` | TEXT | NOT NULL | enum CHECK (12 codes) |
| `amountPaise` | INTEGER | NOT NULL, CHECK > 0 | |
| `description` | TEXT | NULL | 240 chars; particulars |
| `merchantLocation` | TEXT | NULL | 120 chars |
| `paymentMethod` | TEXT | NOT NULL | Cash/UPI/Card/Other; CHECK |
| `billRef` | TEXT | NULL | 60 chars; never auto-generated |
| `notes` | TEXT | NULL | 1,000 chars |
| `fromLocation` | TEXT | NULL | 120 chars, conveyance |
| `toLocation` | TEXT | NULL | 120 chars, conveyance |
| `transportMode` | TEXT | NULL | 60 chars |
| `vehicleTicketRef` | TEXT | NULL | 80 chars |
| `createdAtUtc` | INTEGER | NOT NULL | UTC |
| `updatedAtUtc` | INTEGER | NOT NULL | UTC |

Indices: `(tourId, expenseDate)`, `(tourId, categoryCode)`, `(tourId, amountPaise)`, `(tourId, createdAtUtc)`.  
Optional v1.1 columns (reserve conceptually, do not add without migration): `distanceMeters`, `ratePaisePerKm`.

Constraints enforced in repository/DB:
- Expense date within tour range. SQLite cannot easily CHECK across tables; enforce in a transaction and validate on tour-date edits. Add a trigger if practical.
- Amount > 0.
- Category/payment enums.
- Completed tour immutable (repository check; optionally a trigger).
- Update amount ≥ cumulative refunds (trigger).

#### ExpenseRefund

| Column | Type | Constraints | Notes |
|---|---|---|---|
| `id` | TEXT | PK | UUID |
| `expenseId` | TEXT | NOT NULL, FK Expense(id) ON DELETE RESTRICT | must resolve before delete |
| `tourId` | TEXT | NOT NULL, FK Tour(id) ON DELETE RESTRICT | redundant, enforced equal to expense tour |
| `amountPaise` | INTEGER | NOT NULL, CHECK > 0 | |
| `refundDate` | TEXT | NOT NULL | ISO local date; >= expense date |
| `reason` | TEXT | NULL | 240 chars |
| `createdAtUtc` | INTEGER | NOT NULL | UTC |
| `updatedAtUtc` | INTEGER | NOT NULL | UTC |

Indices: `(expenseId)`, `(tourId, refundDate)`.  
Triggers:
1. Before insert/update: `NEW.tourId` must equal the tour of the linked expense.
2. Before insert/update: cumulative refunds for the expense + new amount must not exceed the expense amount.
3. Optional before expense update: new amount must not be below cumulative refunds.
4. Before expense delete: if refunds exist, `RAISE(ABORT, 'Resolve linked refunds first')`.

SQLite foreign keys must be enabled with `PRAGMA foreign_keys = ON` on every connection. Without it, `RESTRICT`/`CASCADE` do nothing.

#### ReceiptAttachment

| Column | Type | Constraints | Notes |
|---|---|---|---|
| `id` | TEXT | PK | UUID |
| `expenseId` | TEXT | NOT NULL, FK Expense(id) ON DELETE CASCADE | |
| `relativePath` | TEXT | NOT NULL, UNIQUE | e.g. `receipts/<tourId>/<expenseId>/<receiptId>.jpg` |
| `originalFilename` | TEXT | NULL | for provenance only |
| `mimeType` | TEXT | NOT NULL | image/jpeg by default |
| `sizeBytes` | INTEGER | NOT NULL > 0 | processed file |
| `sha256` | TEXT | NOT NULL | lowercase hex |
| `width` | INTEGER | NOT NULL > 0 | orientation-corrected |
| `height` | INTEGER | NOT NULL > 0 | orientation-corrected |
| `sortOrder` | INTEGER | NOT NULL default 0 | gallery order; 0…4 |
| `createdAtUtc` | INTEGER | NOT NULL | UTC |

Indices: `(expenseId, sortOrder)`, `(relativePath)`.  
Limit: 5 per expense (UI/repository); processed max long edge 1800 px, JPEG quality ~82; preserve readability. Store a copy, never the picker's temporary path.

#### AppSettings

| Column | Type | Constraints | Notes |
|---|---|---|---|
| `id` | INTEGER | PK fixed 1 | single row |
| `activeTourId` | TEXT | NULL, FK Tour(id) ON DELETE SET NULL | selected tour |
| `defaultPaymentMethod` | TEXT | NOT NULL default `Cash` | enum |
| `includeReceiptAppendixByDefault` | INTEGER | NOT NULL default 1 | 0/1 |
| `quickAddFavoritesJson` | TEXT | NOT NULL default `[]` | bounded category codes |
| `lastBackupAtUtc` | INTEGER | NULL | UTC |
| `onboardingCompleted` | INTEGER | NOT NULL default 0 | may also live in shared_preferences |
| `updatedAtUtc` | INTEGER | NOT NULL | UTC |

Add `CHECK` for booleans (0/1), validate favorites against the category enum on read/write. Do not store financial totals here.

#### ReportExport

| Column | Type | Constraints | Notes |
|---|---|---|---|
| `id` | TEXT | PK | UUID |
| `tourId` | TEXT | NOT NULL, FK Tour(id) ON DELETE CASCADE | |
| `reportNumber` | TEXT | NOT NULL, UNIQUE | e.g. `TET-20261203-AB12-001` |
| `scope` | TEXT | NOT NULL | `full`, `day`, `range` |
| `periodStart` | TEXT | NULL | ISO date; full = first financial date |
| `periodEnd` | TEXT | NULL | ISO date; full = last financial date |
| `generatedAtUtc` | INTEGER | NOT NULL | UTC |
| `includeReceipts` | INTEGER | NOT NULL | 0/1 |
| `fileRelativePath` | TEXT | NULL | private reports dir |
| `fileSha256` | TEXT | NULL | integrity |
| `fileSizeBytes` | INTEGER | NULL | |
| `pageCount` | INTEGER | NULL | |
| `totalsJson` | TEXT | NOT NULL | snapshot totals for history display |
| `snapshotHash` | TEXT | NOT NULL | hash of canonical snapshot for audit |
| `missingReceiptCount` | INTEGER | NOT NULL default 0 | informative |

Report numbers are unique. Deleting report history does not renumber later reports. The `totalsJson` is a display convenience, not a source for new calculations.

### 9.4 Fixed category enum

| DB code | Display | Conveyance |
|---|---|---|
| `breakfast` | Breakfast | no |
| `lunch` | Lunch | no |
| `dinner` | Dinner | no |
| `tea_snacks` | Tea & Snacks | no |
| `water` | Water | no |
| `drinks` | Drinks & Beverages | no |
| `local_conveyance` | Local Conveyance | yes |
| `bus_train_flight` | Bus / Train / Flight | yes |
| `hotel` | Hotel / Accommodation | no |
| `parking_toll` | Parking / Toll | yes (route optional) |
| `fuel` | Fuel | yes |
| `other` | Other | no |

Dart uses an enhanced enum with stable code, label, icon, conveyance flag, and report order. Database stores the stable code, not the display label, so wording changes do not corrupt data. A `CategoryCodeConverter` validates unknown values and surfaces a data error rather than silently mapping to Other.

### 9.5 Payment methods

Expense: `Cash`, `UPI`, `Card`, `Other` (exact brief).  
Advance: `Cash`, `UPI`, `Card`, `Bank Transfer`, `Other`, or null.  
Store stable codes (`cash`, `upi`, `card`, `bank_transfer`, `other`) and display labels. Do not use ordinal indices.

### 9.6 Database connection and background execution

- Use `driftDatabase(name: 'tour_expense_tracker', native: DriftNativeOptions(databaseDirectory: getApplicationSupportDirectory))`.
- Open the DB in a background isolate with `NativeDatabase.createInBackground` semantics. `drift_flutter`'s default path handles this; verify the actual isolate configuration in implementation.
- Enable foreign keys, WAL mode if supported, and a busy timeout.
- Wrap multi-table reads (ledger snapshot, report snapshot) in a transaction for a consistent view.
- Wrap writes (expense + attachments, refund + validation, tour date edits) in transactions.
- Database files live in app support storage, not shared/external storage.
- Database name and path must be stable across app updates.

### 9.7 Migration policy

- Initial `schemaVersion = 1`.
- Export schema snapshots with `drift_dev schema dump` or the current recommended command; commit them.
- Each subsequent schema change:
  1. increment `schemaVersion`;
  2. write a migration in `MigrationStrategy.onUpgrade`;
  3. generate/commit schema JSON for both versions;
  4. add a migration unit test that creates the old schema, seeds representative data, migrates, and asserts preservation/invariants;
  5. run `PRAGMA integrity_check` on the migrated DB;
  6. test a backup made on the old version restoring into the new version.
- Never drop financial data silently. If a column is removed, migrate values or explicitly document loss.
- Never reset the database on failure. Show a recovery screen with backup restore.
- If downgrading the app (new DB opened by older binary), show a clear unsupported-version error; do not destroy data.

### 9.8 Receipt storage layout

```text
<application-support>/tour_expense_tracker/
  database.sqlite
  receipts/
    <tourId>/<expenseId>/<receiptId>.jpg
  branding/
    company_logo.jpg
  reports/
    <tourId>/<reportExportId>.pdf
  drafts/
    expense_<draftId>.json
  backups/            (only if app creates a temporary backup before restore/delete)
```

Rules:

- Store relative paths in the DB; resolve against app support at runtime. Absolute paths break after restore/device changes.
- Generate a new receipt ID and filename on add; never reuse a deleted file path.
- Write to a temporary file, validate image decode, then atomically rename.
- If DB insert/update fails, delete the newly written temp copy (best effort) and report failure.
- If file deletion fails after DB delete, log and leave cleanup to the orphan sweep; never fail the user-visible DB operation after it committed.
- On startup, scan receipt files and DB references:
  - orphan file → offer cleanup in Settings (do not auto-delete immediately);
  - missing file → mark attachment as missing in UI/report; keep the DB row until the user removes/replaces it.
- Backups preserve the same relative paths.

### 9.9 Receipt image pipeline

1. Pick from camera or gallery via `image_picker`.
2. Read the file bytes; decode with `image` in an isolate.
3. Apply EXIF orientation (`bakeOrientation` equivalent) so the saved image is upright.
4. Downscale so the long edge ≤ 1800 px (keep aspect ratio); never upscale.
5. Encode JPEG (quality 82) on a white background if the source has alpha.
6. Compute SHA-256, byte size, width/height.
7. Write to the final receipt path atomically.
8. Insert the attachment row in the same expense transaction.
9. For PDF appendix, downscale/recompress again to keep PDF size bounded; do not use the full-resolution image if not needed.
10. If camera/gallery is denied or cancelled, keep the expense form usable and show an honest message. Do not block save.

### 9.10 Backup format

Suggested extension: `.tetbackup` (ZIP). This is a **v1.0 plain ZIP**; say so in the UI. Potential future encryption must change the format version.

```text
manifest.json
data/employee.json
data/tours.json
data/advances.json
data/expenses.json
data/refunds.json
data/receipts.json
data/settings.json
data/report_exports.json
receipts/<relativePath>
branding/<logo file>
```

`manifest.json` example shape:

```json
{
  "format": "tour-expense-tracker-backup",
  "formatVersion": 1,
  "schemaVersion": 1,
  "appVersion": "1.0.0+1",
  "createdAtUtc": "2026-12-03T13:12:00.000Z",
  "timeZone": "Asia/Kolkata",
  "counts": {
    "tours": 2,
    "advances": 3,
    "expenses": 120,
    "refunds": 4,
    "receipts": 37,
    "reportExports": 5
  },
  "entries": [
    {
      "path": "data/tours.json",
      "sha256": "…",
      "bytes": 12345,
      "kind": "data"
    },
    {
      "path": "receipts/tourId/expenseId/receiptId.jpg",
      "sha256": "…",
      "bytes": 123456,
      "kind": "receipt"
    }
  ],
  "missingFiles": []
}
```

Rules:

- Create from a consistent DB transaction snapshot.
- Include all records and receipt files required to reconstruct the app. Exclude generated report PDFs by default to keep backups small; report history can regenerate them from the records. Include report metadata (numbers, scopes, totals) so history remains meaningful.
- Validate before saving: counts match arrays, every receipt path exists or is listed in `missingFiles`, every checksum matches.
- The backup file itself is written to a temp file, fsynced/closed, then offered via SAF/share. Only mark success after the destination is written or the app-private backup is complete.
- Restore validation:
  - ZIP path traversal protection (reject `..`, absolute paths, backslashes normalized);
  - max entry count/size and zip-bomb guard;
  - manifest format/version;
  - JSON schema and field types;
  - category/payment enums;
  - UUID validity/uniqueness;
  - FK integrity;
  - amount/refund invariants;
  - expense dates within tour dates;
  - receipt checksums and file presence;
  - report numbers uniqueness.
- Stage into a temp directory and temp DB; run `PRAGMA integrity_check`; then replace with an atomic/rollback-capable sequence. If anything fails, existing data must remain intact.
- Require explicit confirmation before replacement. Offer a safety backup of current data first.
- Restore report must tell the user exactly what was restored and any missing receipts.

### 9.11 Schema tests

- Foreign keys are actually enabled (`PRAGMA foreign_keys`).
- Deleting a tour cascades to advances/expenses/refunds/receipts in test (only used by the dangerous delete flow; normal UI blocks non-empty tours).
- Deleting an expense with refunds fails at DB level with the expected error.
- Refund over-cap insert/update fails.
- Reducing an expense below refunded total fails.
- Cross-tour refund link fails.
- Unique expense ID prevents duplicate saves.
- Unique report number prevents collisions.
- Indexes exist and query plans use them for tour/date/category.
- Migration preserves data and report rows.

---

## 10. Application architecture

### 10.1 Folder layout

```text
D:\TripFinance\
  Tour_Expense_Tracker_Flutter_Implementation_Plan.md
  app/
    pubspec.yaml
    pubspec.lock
    build.yaml
    analysis_options.yaml
    android/
    assets/
      fonts/
        Inter-Regular.ttf
        Inter-Medium.ttf
        Inter-SemiBold.ttf
        Inter-Bold.ttf
        NotoSans-Regular.ttf
        NotoSans-Bold.ttf
        NotoSansDevanagari-Regular.ttf
        NotoSansDevanagari-Bold.ttf
      licenses/
    lib/
      main.dart
      app/
        app.dart
        router.dart
        bootstrap.dart
        theme/
          app_colors.dart
          app_typography.dart
          app_spacing.dart
          app_theme.dart
      core/
        money/
          money.dart
          money_formatter.dart
          money_parser.dart
        dates/
          local_date.dart
          local_time.dart
          date_formats.dart
        errors/
          app_failure.dart
          result.dart
        utils/
          debouncer.dart
          file_utils.dart
          id_generator.dart
          clock.dart
      data/
        db/
          app_database.dart
          tables/
          converters/
          daos/
            tour_dao.dart
            expense_dao.dart
            refund_dao.dart
            settings_dao.dart
            report_export_dao.dart
          migrations/
        repositories/
          employee_repository.dart
          tour_repository.dart
          advance_repository.dart
          expense_repository.dart
          refund_repository.dart
          receipt_repository.dart
          settings_repository.dart
          report_export_repository.dart
        storage/
          receipt_storage.dart
          logo_storage.dart
          report_file_storage.dart
        backup/
          backup_models.dart
          backup_service.dart
          restore_service.dart
        pdf/
          report_models.dart
          report_builder.dart
          report_fonts.dart
          pdf_paginator.dart
          pdf_theme.dart
      domain/
        entities/
          employee_profile.dart
          tour.dart
          advance.dart
          expense.dart
          refund.dart
          receipt.dart
          report_export.dart
        ledger/
          ledger_engine.dart
          ledger_models.dart
          category.dart
          payment_method.dart
        usecases/
          create_tour.dart
          add_advance.dart
          record_expense.dart
          record_refund.dart
          load_report_snapshot.dart
      features/
        onboarding/
        dashboard/
        expenses/
        tours/
        advances/
        reports/
        settings/
        backup/
        shared/
          widgets/
          providers/
      providers.dart
    test/
      unit/
      drift/
      widget/
      golden/
      pdf/
    integration_test/
      app_flow_test.dart
    test_driver/ (if needed)
  artifacts/
    apk/
    pdfs/
    screenshots/
  docs/
    (design notes, generated PDFs, test reports)
```

### 10.2 Layered architecture

1. **Presentation:** widgets/screens; no SQL, no money math beyond formatting.
2. **Application/controllers:** Riverpod notifiers; orchestrate use cases, loading/error state, form state.
3. **Domain:** immutable entities, `LedgerEngine`, validation rules, report models; pure Dart; no Flutter/Drift imports.
4. **Data:** Drift database/DAOs, repositories, file storage, backup, PDF renderer adapters.
5. **Platform:** image picker, share, SAF, file system, clock; behind interfaces for testability.

Dependency direction: presentation → domain/application → data abstractions → platform. The domain layer never imports `flutter/material.dart` or Drift.

### 10.3 Ledger engine API (conceptual)

```dart
class LedgerEngine {
  const LedgerEngine();

  TourLedger computeTourLedger({
    required List<Advance> advances,
    required List<Expense> expenses,
    required List<ExpenseRefund> refunds,
  });

  PeriodLedger computePeriod({
    required TourLedger fullTour,
    required LocalDate start,
    required LocalDate end,
  });

  ReportModel buildReportModel({
    required ReportScope scope,
    required LocalDate? start,
    required LocalDate? end,
    required EmployeeProfile profile,
    required Tour tour,
    required TourLedger ledger,
    required DateTime generatedAt,
    required List<ReceiptData> receipts,
  });
}
```

Key types:

- `Money` wraps `int paise`; supports add/subtract/comparison, negate, isZero/isNegative; **no multiplication by float**.
- `TourLedger` is immutable and contains transaction lists sorted deterministically.
- `DayLedger` contains opening, advances, gross, refunds, net, closing, and rows.
- `CategorySummary` contains category, gross, refunds, net.
- `PeriodLedger` contains opening, period advances/gross/refunds, closing, and period rows.
- `ReportModel` contains all display strings preformatted by the shared formatter and all totals for assertions.

No widget computes `given - spent`; it asks the ledger provider. No PDF builder computes a subtotal with its own code; it consumes report model values.

### 10.4 Riverpod provider graph

```text
appDatabaseProvider
  ├── employeeRepositoryProvider
  ├── tourRepositoryProvider
  ├── advanceRepositoryProvider
  ├── expenseRepositoryProvider
  ├── refundRepositoryProvider
  ├── receiptRepositoryProvider
  ├── settingsRepositoryProvider
  └── reportExportRepositoryProvider

employeeProfileProvider         StreamProvider<EmployeeProfile>
appSettingsProvider             StreamProvider<AppSettings>
toursProvider                   StreamProvider<List<Tour>>
activeTourIdProvider            NotifierProvider<ActiveTourController, String?>
activeTourProvider              Provider<Tour?>
tourLedgerProvider(tourId)      StreamProvider<TourLedger>
expensesFilterProvider          NotifierProvider<ExpensesFilterController, ExpensesFilter>
filteredExpensesProvider        StreamProvider<FilteredExpenseResult>
recentExpensesProvider(tourId)  Provider<List<Expense>>
todaySummaryProvider(tourId)    Provider<TodaySummary>
quickAddControllerProvider      NotifierProvider<QuickAddController, QuickAddState>
expenseFormControllerProvider(id) NotifierProvider.family<ExpenseFormController, ExpenseFormState, String>
reportScopeProvider             NotifierProvider<ReportScopeController, ReportScopeState>
reportGenerationProvider        NotifierProvider<ReportGenerationController, ReportGenerationState>
reportHistoryProvider(tourId)   StreamProvider<List<ReportExport>>
backupControllerProvider        NotifierProvider<BackupController, BackupState>
restoreControllerProvider       NotifierProvider<RestoreController, RestoreState>
```

Provider rules:

- Use `autoDispose` for forms/report controllers where appropriate; keep form state alive while the route is open.
- Override `appDatabaseProvider` with an in-memory database in tests.
- Use `ref.watch(tourLedgerProvider(tourId))` in dashboard; do not build multiple independent sum providers.
- `tourLedgerProvider` re-emits after any relevant table change. Implementation: combine a transaction snapshot with Drift `tableUpdates` (debounced to the next microtask) or use a custom watch query with a consistent multi-table snapshot. Avoid independent `StreamZip` sums that can display mismatched intermediate values.
- Invalidate `tourLedgerProvider` on tour changes only if the stream does not already cover them. Do not manually mutate totals.
- Use `select` to limit rebuilds where useful.

### 10.5 Reactive ledger loading

Pseudo-code:

```dart
Stream<TourLedger> watchTourLedger(String tourId) async* {
  yield await _loadSnapshot(tourId);
  await for (final update in database.tableUpdates) {
    if (update.affectsAny({tours, advances, expenses, expenseRefunds, receiptAttachments})) {
      yield await _loadSnapshot(tourId); // one transaction, consistent
    }
  }
}

Future<TourLedger> _loadSnapshot(String tourId) {
  return database.transaction(() async {
    final tour = await tourDao.getById(tourId);
    final advances = await advanceDao.forTour(tourId);
    final expenses = await expenseDao.forTour(tourId);
    final refunds = await refundDao.forTour(tourId);
    final receipts = await receiptDao.forTour(tourId);
    return LedgerEngine().computeTourLedger(...);
  });
}
```

Filter out updates for other tours at the repository/provider layer where feasible. Debounce bursts (e.g., receipt insert + expense insert in one transaction yields one commit update anyway). There should be no visible flash of zero values; use `AsyncValue.keepPrevious`/previous data while refreshing.

### 10.6 Repository transaction rules

#### Create expense

1. Validate form and tour status/date.
2. Copy/process new receipt files to staging.
3. In a transaction:
   - re-check tour active and date range (prevent race);
   - insert expense with the pre-generated client ID using `onConflictDoNothing`/upsert semantics;
   - insert attachment rows;
   - if the insert was a duplicate (same ID), do not create duplicate attachments.
4. Commit.
5. Delete any unused staging files.
6. Return the saved expense.
7. If any step fails, ensure no partial expense/attachment row is committed and clean up new files.

#### Update expense

- Re-check refund cap if amount is reduced.
- Re-check tour/date if date changed.
- Add/replace/remove receipts; do file writes around the DB transaction so a commit is never made for a file that failed to copy.
- Recalculate through reactive ledger; no manual total updates.

#### Delete expense

- Within a transaction, check refunds; if present, abort with a typed `RefundConflict`.
- Delete attachment rows and expense; commit.
- Best-effort delete files; orphan cleanup handles leftovers.

#### Add refund

- Within a transaction, load expense + sum refunds.
- Validate amount/date and tour match.
- Insert.
- DB trigger is the final guard.
- Return updated ledger via stream.

#### Advance create/update/delete

- Validate amount/date/tour.
- Update rows; derivation handles totals.
- No manual KPI mutation.

#### Tour completion/reopen

- Transaction updates status/completedAt.
- All financial tables unchanged.
- UI invalidates editable actions; ledger remains.

### 10.7 Idempotency and rapid taps

- The expense ID is generated when the form/Quick Add controller is created and reused for every save attempt.
- Repository uses `insertOnConflictDoNothing` (or an explicit existence check) for new saves; if the ID exists and represents the same record, return success without a second row.
- The button is disabled while `isSaving`; this is UX protection, not the only protection.
- The database primary key is the final protection.
- A genuine second purchase gets a new form/controller and therefore a new ID. The app must never de-duplicate by category/amount/date, because genuine repeats are valid.
- A duplicate detection *warning* may be added later (same category/amount within 2 minutes) but must never block a deliberate duplicate. v1.0 only blocks repeated save taps, as required.

### 10.8 Error model

Define typed failures:

```dart
sealed class AppFailure {
  String get userMessage;
  String get technicalMessage;
  bool get retryable;
}

final class ValidationFailure extends AppFailure { ... }
final class DatabaseFailure extends AppFailure { ... }
final class RefundConflictFailure extends AppFailure { ... }
final class TourStateFailure extends AppFailure { ... }
final class FileStorageFailure extends AppFailure { ... }
final class ReceiptPermissionFailure extends AppFailure { ... }
final class PdfGenerationFailure extends AppFailure { ... }
final class BackupValidationFailure extends AppFailure { ... }
final class CancelledByUser extends AppFailure { ... }
```

Rules:

- Never show raw exception/stack traces to the user.
- Log technical details locally (debug builds) without employee/financial data where possible.
- Show actionable user messages: "Not enough free space to save the receipt. Remove a receipt or free space, then retry."
- Distinguish cancellation from failure. Cancelling a picker/share/save is not an error; do not show a success toast.
- Do not catch and ignore write errors. Only show "Saved" after a successful commit.
- A report generation failure must keep the user on Reports with a retry and a stable scope.

### 10.9 Report snapshot consistency

`LoadReportSnapshot` executes inside one DB transaction and returns:

- tour, employee profile, company logo bytes (if available);
- all relevant advances/expenses/refunds/receipt metadata and receipt bytes needed for the selected scope/opening;
- computed `ReportModel`;
- a canonical JSON hash (`snapshotHash`) and generated timestamp.

Generation flow:

1. Controller acquires a generation lock; duplicates return the existing operation.
2. Snapshot loaded in a transaction.
3. Snapshot validated (refund invariants, date range, totals).
4. Report model built on the main isolate (cheap).
5. PDF page rendering/encoding runs in a background isolate with font bytes and image bytes passed in; returns `Uint8List`.
6. Validate bytes (non-empty, starts with `%PDF`, page count known).
7. Write private copy atomically; compute hash.
8. Insert `ReportExport` row with report number/scope/totals/page count/hash.
9. Return preview bytes/path.
10. Release the lock.

Edits during generation do not alter the snapshot; the report header says "Data snapshot: <timestamp>". If the user edits afterwards, the report is still a truthful statement of the snapshot. Report history displays the generation time and totals.

### 10.10 Report number and filename generation

- Report number:
  - Format: `TET-YYYYMMDD-<shortTourId>-<seq>`.
  - `YYYYMMDD` = local generation date.
  - `shortTourId` = last 4 uppercase hex/alphanumeric of tour UUID, or a sanitized short code.
  - `seq` = zero-padded sequence per tour (001, 002…). Persist and enforce unique.
  - Example: `TET-20261203-7F3A-001`.
- Filename:
  - Full: `Tour_Expense_<Destination>_<start>_to_<end>.pdf`.
  - Day: `Tour_Expense_<Destination>_Day_<date>.pdf`.
  - Range: `Tour_Expense_<Destination>_<from>_to_<to>.pdf`.
  - Sanitize: replace `<>:"/\|?*` and control chars with `_`; collapse whitespace/underscores; trim dots/spaces; cap 90 characters; fallback `Tour`; preserve Unicode letters if safe (Android SAF handles them), but keep the example form.
  - Collision: append `_2`, `_3`; never overwrite an existing user file silently.
  - Example required: `Tour_Expense_Pune_2026-12-03_to_2026-12-06.pdf`.

### 10.11 Offline and lifecycle behaviour

- No network stack; no sync/queue.
- All writes local and synchronous from the user's perspective (async under the hood).
- On app pause/resume, reload settings/profile only if needed; reactive streams keep data current.
- Force-stop/restart: DB and receipts persist; unsaved form drafts are restored from local draft JSON if enabled.
- Device restart: no difference; data is on disk.
- Low storage: detect write failures and show an actionable error; never claim success.
- Database corruption: show a blocking recovery screen; offer restore from backup; do not auto-delete.
- App update with a migration: preserve data; if migration fails, stop and offer backup/recovery. Do not run destructive fallbacks.

### 10.12 Security and privacy

- Data stays in app-private storage.
- `allowBackup=false` prevents OS cloud backup of the DB/receipts; explicit `.tetbackup` is the portable path.
- No analytics, ad SDKs, or network permission.
- Receipts may contain personal/bank info; never upload.
- App screenshots: optional FLAG_SECURE (v1.2 with app lock), because blocking screenshots can be user-hostile for legitimate reports.
- Logs must not print receipt contents, full amounts, or employee identifiers in release builds.
- Backups are unencrypted in v1.0; warn the user and recommend storing them securely. Encryption/app lock are v1.2.
- Share sheet actions are user-initiated and use the system UI.
- Do not embed a hard-coded company name/logo or fake approval.

---

## 11. PDF report specification

### 11.1 Purpose and guarantees

The PDF is the formal artefact of the app. It must look like it came from a finance department, not from a mobile expense logger. It must also be **provably consistent** with the in-app ledger for the same snapshot.

Non-negotiable guarantees:

1. A4 portrait, 210 × 297 mm, single-sided.
2. Every page has a header (except optionally page 1, which carries the full report header) and a footer with page number and total pages.
3. Table column headers repeat on every page that continues a table.
4. A row is never split across pages. An expense row moves whole to the next page.
5. The ₹ glyph renders from an embedded font, not a system fallback. If the glyph is missing, generation fails validation rather than printing a box or a blank.
6. All money uses the exact same `MoneyFormatter` as the app.
7. The report uses a single immutable `ReportModel`; the PDF builder is forbidden from recomputing Given/Spent/Remaining, opening/closing, or category totals.
8. Partial reports show an **opening balance** and a **closing balance**, not the full-tour remaining.
9. The settlement label is calculated language, never approval/payment language.
10. Missing receipts are stated honestly (`No receipt` / `N without receipts`), never implied.
11. The generation completes off the UI isolate and the app stays responsive.
12. The saved file is validated (`%PDF` header, non-zero size, expected page count) before success is shown.

### 11.2 Report scopes

| Scope | Period | Opening balance | Closing balance | Settlement block |
|---|---|---|---|---|
| **Complete tour** | First to last financial transaction, including advances before travel and refunds after travel | ₹0.00 at the start of the tour ledger | Full-tour remaining | Full settlement label + amounts |
| **Single day** | One local calendar date | All tour transactions strictly before that date | Opening + that day's advances − gross + refunds | Period closing only; no full-tour settlement claim |
| **Date range** | Inclusive start/end | All tour transactions strictly before start | Opening + period advances − gross + refunds | Period closing only; no full-tour settlement claim |

The travel period (`tour.startDate`–`tour.endDate`) is shown separately from the financial reporting period when they differ. For example, an advance received two days before travel makes the financial span longer than the travel span. The report says so explicitly.

For a complete-tour report, the period is the union of all transaction dates and the travel dates, so no advance/refund is omitted. Opening is ₹0.00, closing equals full-tour Remaining.

### 11.3 Page geometry

All units in millimetres unless stated.

| Element | Value |
|---|---|
| Page | A4 portrait, 210 × 297 |
| Left margin | 16 |
| Right margin | 16 |
| Top margin | 14 |
| Bottom margin | 16 |
| Content width | 178 |
| Header band height | 20 |
| Footer band height | 12 |
| Table font | 8.2–9.0 pt |
| Body font | 9.0 pt, line height 1.35 |
| Section gap | 4–6 mm |

The bottom margin reserves space for the footer so a table row cannot collide with it. Pagination uses measured heights from the `pdf` package's layout, not guessed row counts alone, with a conservative fixed-row fallback for regression safety.

### 11.4 Fonts

Bundle and embed:

| Purpose | Font | Weights |
|---|---|---|
| Latin UI/report text | Inter | 400, 500, 600, 700 |
| Latin fallback (extended glyphs) | Noto Sans | 400, 700 |
| Devanagari names/addresses | Noto Sans Devanagari | 400, 700 |
| Rupee sign | Must exist in Inter; verify with a glyph test | — |

Rules:

- Load font bytes once per generation and pass them to the isolate; do not download at runtime.
- Register `fontFallback` for Devanagari so a Marathi company name or employee name does not produce tofu.
- The PDF builder includes a startup/generation assertion that renders `₹` and a Devanagari sample and checks the output is non-empty? Full glyph introspection is not available in `pdf`; instead, include a golden PDF page containing `₹`, Hindi characters, and the longest expected amount, reviewed visually and by raster comparison. A missing glyph in a text extraction test is a release blocker.
- Font sizes are fixed print sizes; device text scaling never affects the PDF.
- Use tabular figures for all amounts. Right-align money columns.

### 11.5 Colour and line work

| Role | Hex | Usage |
|---|---|---|
| `pdfBlue` | `#1766C2` | Report title, table header fill, section rules |
| `pdfBlueDark` | `#0F4C93` | Header text on light fills if needed |
| `pdfHeaderFill` | `#EAF3FF` | Table header background alternative |
| `pdfRule` | `#D9E5F0` | Table grid lines |
| `pdfText` | `#111820` | Primary text |
| `pdfMuted` | `#647381` | Captions, disclaimers |
| `pdfPositive` | `#1B9F7A` | Positive closing (with sign/label, never colour alone) |
| `pdfNegative` | `#B42318` | Negative closing / excess |
| `pdfWhite` | `#FFFFFF` | Page background, text on blue |

Use 0.4–0.6 pt rules. Do not use heavy black borders. No background photographs. A pale-blue title band is acceptable on page 1; it must not consume more than 28 mm.

### 11.6 Page 1 layout (complete tour)

```text
┌──────────────────────────────────────────────────────────────┐
│  [Company logo]   COMPANY NAME                    TOUR       │
│                   Company address (optional)      STATEMENT  │
│                   (wrapped, max 2 lines)                      │
│──────────────────────────────────────────────────────────────│
│  TOUR EXPENSE STATEMENT                                       │
│  Pune Client Visit · 03 Dec 2026 – 06 Dec 2026               │
│  Purpose: Quarterly client review and site inspection         │
│  Employee: A. Sharma (EMP-1042) · Designation: Engineer       │
│  Report No: TET-20261206-7F3A-001 · Generated: 06 Dec 2026,  │
│  18:42 (GMT+05:30)                                            │
│──────────────────────────────────────────────────────────────│
│  SUMMARY                                                      │
│  Given Amount      ₹6,000.00    Spent Amount     ₹6,300.00    │
│  Gross Expenses    ₹6,400.00    Refunds          −₹100.00     │
│  Opening Balance   ₹0.00        Remaining        −₹300.00     │
│  Closing Balance   −₹300.00                                   │
│  Status: Excess expenses to claim from company: ₹300.00       │
│──────────────────────────────────────────────────────────────│
│  DAY-WISE SUMMARY                                             │
│  Date        Opening   Advances   Gross   Refunds   Net  Closing│
│  03 Dec      0.00      5,000.00  1,000.00   0.00  1,000.00 4,000.00│
│  04 Dec  4,000.00      1,000.00  3,200.00   0.00  3,200.00 1,800.00│
│  05 Dec  1,800.00          0.00  2,200.00 100.00  2,100.00  -300.00│
│  TOTAL       0.00      6,000.00  6,400.00 100.00  6,300.00  -300.00│
│──────────────────────────────────────────────────────────────│
│  EXPENSE DETAILS                                              │
│  Date  Time  Category       Particulars            Payment  Amount│
│  03 Dec 09:10 Breakfast     Hotel buffet           Cash     350.00│
│  ...                                                          │
│──────────────────────────────────────────────────────────────│
│  CATEGORY SUMMARY                                             │
│  Category            Gross      Refunds       Net              │
│  Breakfast          350.00         0.00    350.00              │
│  ...                                                          │
│  TOTAL            6,400.00       100.00  6,300.00              │
│──────────────────────────────────────────────────────────────│
│  ADVANCES RECEIVED                                            │
│  Date        Method   Reference              Amount            │
│  03 Dec      UPI      UTR123456              5,000.00          │
│  04 Dec      Cash     —                      1,000.00          │
│  TOTAL                                       6,000.00          │
│──────────────────────────────────────────────────────────────│
│  SETTLEMENT                                                   │
│  Closing balance: −₹300.00                                    │
│  Excess expenses to claim from company: ₹300.00                │
│  This statement is a calculation from recorded entries. It is  │
│  not an approval, payment, or reimbursement confirmation.      │
│──────────────────────────────────────────────────────────────│
│  Declaration: I declare that the expenses shown are genuine...│
│  Employee signature ______________   Date ____________         │
│  Verified by ______________         Date ____________         │
│                                                               │
│  Page 1 of N · Tour Expense Tracker · Generated ...           │
└──────────────────────────────────────────────────────────────┘
```

Notes:

- The summary uses a 2-column key/value grid, not four oversized cards. This keeps the formal document dense and scan-friendly.
- Given, Gross, Refunds, Spent, Remaining are all shown, so a reader can reconcile without doing mental arithmetic. The dashboard's three KPIs remain exactly three; the PDF summary is a different surface and may show the full reconciliation.
- The summary values are taken from the report model; the PDF makes no arithmetic decisions beyond laying out precomputed values.
- The day-wise summary is chronological. It includes days with advances/refunds but no expenses. Days with no transaction at all may be omitted from the table; the travel period is still stated. A "No transactions" note is used for an explicitly selected zero day.
- If there are no refunds, the Refunds column may show `0.00` consistently rather than being hidden.
- If there are no advances, the Advances table is replaced with `No company advances recorded for this tour.` and the summary shows Given ₹0.00.

### 11.7 Expense table columns

Complete tour and period detail use the same table structure, with the period in the header.

| # | Column | Width (mm) | Align | Content rules |
|---|---|---:|---|---|
| 1 | Date | 17 | left | `dd MMM` (year in header if range crosses years) |
| 2 | Time | 11 | left | `HH:mm` or `—` |
| 3 | Category | 26 | left | Display label; wrap to 2 lines max, then ellipsis |
| 4 | Particulars | 58 | left | Description; else merchant; else category; max 2 lines |
| 5 | Payment | 14 | left | Short label: Cash/UPI/Card/Other |
| 6 | Bill/Ref | 18 | left | Optional, truncated to one line |
| 7 | Amount | 22 | right | Two decimals, no `₹` in each row if the header says `Amount (₹)`; include minus only for explicit refund rows |
| 8 | Rcpt | 12 | center | `Y`, `—`, or count; appendix reference |

Total: 17 + 11 + 26 + 58 + 14 + 18 + 22 + 12 = 178 mm.

Rules:

- Header row is blue fill with white text, repeated at the top of every continued page.
- Rows alternate a very light tint or use hairlines only; choose hairlines for print reliability and clean photocopies. No heavy zebra stripes.
- Text wraps; long descriptions are clamped to two lines with an ellipsis. Full notes are not printed in the main table.
- A refund is **not** printed as a negative expense row. The expense amount stays gross. Refunds are listed in the separate refund table (section 11.9) and reduce the day-wise and category net totals. The `Rcpt` column is for receipts only. A footnote below the detail table reads: `Refunds are listed separately and reduce the category and day-wise totals.` No per-row refund marker is printed in the PDF; the in-app detail screen carries the link.
- Amount columns right-align on the decimal point. With a fixed 2-decimal formatter, right alignment achieves this.
- Do not print internal IDs, timestamps, or UUIDs.

### 11.8 Day-wise summary table

| Column | Width | Align |
|---|---:|---|
| Date | 24 | left |
| Opening | 26 | right |
| Advances | 26 | right |
| Gross | 26 | right |
| Refunds | 24 | right |
| Net | 26 | right |
| Closing | 26 | right |
| Total | 178 | |

- Header includes `(₹)` once, e.g. `Opening (₹)`.
- Negative values use a leading minus and red only if the whole row is a loss? Avoid excessive colour; print negatives in dark text with a minus. Use red only for the final closing balance and settlement line to keep the document professional and photocopy-safe.
- The total row is bold with a top rule.
- For a complete tour, the total row advances/gross/refunds/net/closing reconcile to the summary.
- For a period, the total row covers only the period; opening is shown above and is **not** added into the period total in a misleading way. Show `Opening balance (before period)` as a separate line above the table and `Closing balance (end of period)` below it.

### 11.9 Refund and advance tables

**Refunds**

| Date | Linked expense | Category | Reason | Amount (₹) |
|---|---|---|---|---:|
| 05 Dec | 05 Dec · Local Conveyance | Local Conveyance | Cab cancelled | 100.00 |
| **Total** | | | | **100.00** |

- Linked expense is identified by date + short particulars, not an internal ID.
- If no refunds: `No refunds recorded in this period.`

**Advances**

| Date | Method | Reference | Amount (₹) |
|---|---|---|---:|
| 03 Dec | UPI | UTR123456 | 5,000.00 |
| 04 Dec | Cash | — | 1,000.00 |
| **Total** | | | **6,000.00** |

- Advances may be dated outside the travel period; the date is still printed.
- If an advance is dated after the report period end but belongs to the tour, it is excluded from a period report and included in a complete-tour report. The complete-tour financial span reflects it.

### 11.10 Category summary

| Category | Gross (₹) | Refunds (₹) | Net (₹) |
|---|---:|---:|---:|
| Breakfast | 350.00 | 0.00 | 350.00 |
| ... | | | |
| **Total** | **6,400.00** | **100.00** | **6,300.00** |

- Fixed category order, not alphabetical and not by amount, for deterministic reports.
- Categories with zero gross and zero refunds in the scope are omitted.
- A category with a refund but zero gross in the period cannot happen if refunds are linked to expenses in the same tour; for period reports, a refund may fall in the period while its expense is earlier. In that case, the category row shows gross 0.00, refunds 100.00, net −100.00, which is correct for the period but requires an explanatory caption: `Category gross reflects expenses dated in this period; refunds reflect refunds dated in this period and may relate to earlier expenses.` The category total still reconciles to period net.
- For the full tour, category net always equals Spent.

### 11.11 Settlement block

The only three labels allowed:

| Condition | Label | Amount line |
|---|---|---|
| Remaining > 0 | **Advance balance to return to company** | `₹X` |
| Remaining < 0 | **Excess expenses to claim from company** | `₹X` (absolute value; closing shown as negative above) |
| Remaining = 0 | **No balance** | `₹0.00` |

Rules:

- Never use "Approved", "Reimbursed", "Paid", "Settled", or "Due from employee" unless a future workflow explicitly records that state. This app only calculates.
- For single-day/range reports, do **not** print the full-tour settlement label. Print `Closing balance at end of period` with the period closing value, plus a note: `This is a period statement. Full-tour settlement is shown only on the complete-tour report.`
- The declaration and signature blocks appear on the complete-tour report and on period reports if the user requested a signable statement. They do not imply company verification; the signature lines are for the employee and an authorised reviewer.
- A footer disclaimer appears on every page:
  `Calculated from entries recorded in Tour Expense Tracker. Not an approval, payment, or reimbursement confirmation.`

### 11.12 Declaration and signatures

Complete-tour final page (or immediately after settlement if space allows):

```text
DECLARATION
I declare that the expenses and advances recorded in this statement are
true and correct to the best of my knowledge, and that the supporting
receipts are available for verification where indicated.

Employee name: ______________________________
Signature:     ______________________________
Date:          ______________________________

Reviewed by:   ______________________________
Designation:   ______________________________
Signature:     ______________________________
Date:          ______________________________
```

- The declaration text is fixed and reviewed for honesty.
- No company seal graphic is fabricated.
- If the employee name is missing, export is blocked earlier, so the signature block never prints an empty name.
- The signature blocks should not be split from the declaration heading; keep them as one unbreakable block. If they do not fit, move the whole block to the next page.

### 11.13 Receipt appendix

Optional, controlled by the report request (default from Settings).

Cover page:

```text
RECEIPT APPENDIX
Tour: Pune Client Visit · 03–06 Dec 2026
Report No: TET-20261206-7F3A-001
Receipts attached: 14 of 22 expenses
Expenses without receipts: 8
```

Then, for each receipt:

- Two receipts per A4 page in a 2 × 1 grid, or one large receipt per page for tall images.
- Each cell: image scaled to fit within 84 × 110 mm, caption below: date, category, amount, merchant/description, receipt file index.
- Preserve aspect ratio; never stretch.
- Add a thin border around the image area.
- Downscale images for the PDF to a max long edge of ~1400 px and JPEG quality ~75 to control file size; the app's stored original remains higher quality.
- If an expense has multiple receipts, print them all with `1/2`, `2/2` labels.
- Missing receipt files are listed in a final `Missing receipts` table rather than printing a blank box.
- The appendix is excluded from the main page count shown on page 1? No — page numbers must be continuous and `Page X of N` must include the appendix. The summary page can state `Includes receipt appendix` and the appendix starts on a new page.
- Receipt appendix images are never used to prove an amount; they are supporting evidence.

### 11.14 Pagination algorithm

1. Build the full `ReportModel` first (all rows, all totals) before laying out pages.
2. Start page 1 with the report header, summary, and day-wise summary.
3. Lay out sections in order: summary → day-wise → expense details → refunds → advances → category summary → settlement → declaration → appendix.
4. For each table:
   - measure the header height + first row height;
   - if the row does not fit in the remaining content height, finish the page with a `Continued on next page` footer line, then start a new page with the repeated report mini-header and the table header row;
   - never split a row's text across pages;
   - if a single row is taller than the page's content area (pathological description), clamp it to two lines and add a footnote; this is a last resort, and the model should have capped description length at entry.
5. Keep section headings with at least the first row (`keepWithNext` equivalent implemented manually by measuring).
6. Avoid orphan headings: if a heading would be the last item on a page, move it to the next page.
7. Number pages after all content is laid out, so `Page X of N` is correct. Two-pass approach: lay out with a placeholder total, count pages, then rebuild footers with the final count. Since adding page numbers does not change content height, the count is stable.
8. Validate page count > 0 and every page has a footer.
9. For very large tours (e.g., 500 expenses + 300 receipts), cap the receipt appendix images per report (e.g., 100) with an explicit note, or split into multiple appendix volumes? v1.0: warn before generating if estimated pages > 80; allow generation, but show progress and a size warning. Do not silently omit receipts. If the user chooses `Exclude receipts`, the report states that.
10. The PDF generator must be deterministic for a given snapshot and settings: same fonts, same row order, same page breaks. This makes golden tests meaningful.

### 11.15 Page header and footer

**Header (pages 2+):**

```text
Pune Client Visit · 03–06 Dec 2026              Tour Expense Statement
Report No: TET-20261206-7F3A-001                            Page 2 of 7
──────────────────────────────────────────────────────────────────────
```

- Header height 14 mm; small 7.5–8 pt muted text.
- Do not repeat the company logo on every page unless it fits cleanly; a small logo mark is acceptable. v1.0 uses text only on continuation pages to reduce clutter.
- Header aligns with the content margins.

**Footer (every page):**

```text
──────────────────────────────────────────────────────────────────────
Calculated from recorded entries. Not an approval, payment, or reimbursement confirmation.
Tour Expense Tracker · Generated 06 Dec 2026, 18:42 (GMT+05:30)          Page 2 of 7
```

- Footer text 7 pt; disclaimer may wrap to two lines at 178 mm.
- Page number right-aligned; generated timestamp left/center.
- Never omit the disclaimer on the settlement page.

### 11.16 Report number and file name

Report number: `TET-YYYYMMDD-<shortTourId>-<seq>`

- Date is the local generation date, not the tour date.
- `shortTourId` is the last four characters of the tour UUID, uppercased, sanitized to A–Z0–9. If the result is shorter than four, pad with `X`.
- `seq` is per tour, starting at 001, persisted in `ReportExport`; never reuse.
- Uniqueness is enforced by a DB unique index; on collision (should not happen), increment and retry within a transaction.

File name:

| Scope | Pattern | Example |
|---|---|---|
| Full | `Tour_Expense_<Destination>_<start>_to_<end>.pdf` | `Tour_Expense_Pune_2026-12-03_to_2026-12-06.pdf` |
| Day | `Tour_Expense_<Destination>_Day_<date>.pdf` | `Tour_Expense_Pune_Day_2026-12-05.pdf` |
| Range | `Tour_Expense_<Destination>_<from>_to_<to>.pdf` | `Tour_Expense_Pune_2026-12-04_to_2026-12-05.pdf` |

Sanitization: replace path separators and Windows-reserved characters `<>:"/\|?*` plus control characters with `_`; collapse repeated underscores/spaces; trim leading/trailing dots/spaces; limit each component to 60 chars and the whole stem to 90 chars; fallback destination `Tour`. Unicode letters are allowed if the filesystem/SAF supports them, but ASCII-transliteration is not attempted. On save collision, append `_2`, `_3`; never overwrite.

### 11.17 Generation pipeline and performance

```text
User taps Generate
  → controller lock (ignore duplicate taps)
  → DB transaction: load snapshot (tour, profile, logo bytes, advances,
    expenses, refunds, receipt metadata + selected image bytes)
  → validate snapshot and compute ReportModel on the main isolate
  → spawn isolate:
        load font bytes
        lay out pages
        render receipt images at target size
        build PDF document
        save to bytes
  → main isolate:
        validate bytes (%PDF, size, page count)
        write private copy atomically
        insert ReportExport row
        release lock
  → PDF preview
```

Targets:

- Typical 30-expense report without receipts: < 2 seconds on a mid-range device.
- 60 expenses with 20 receipts: < 5 seconds.
- 200 expenses with 100 receipts: show progress; allow up to 30 seconds; warn about size.
- Memory: stream/paginate receipt images; avoid holding all decoded bitmaps at once. Decode one image, draw it, release.
- Cancellation: allow cancel before rendering starts; once isolate rendering begins, mark cancellation requested and discard the result. Do not leave a partial file.
- Progress: report phases, not fake percentages. If using a page-count estimate, label it as approximate.
- If the app is backgrounded during generation, let the isolate finish and write the file; the UI can resume to the preview. Do not lose the result.

### 11.18 Output validation

Before showing success:

1. Bytes non-empty and begin with `%PDF-`.
2. Page count matches the model's expected page count (±0).
3. File size > 1 KB and < a sane cap (e.g., 100 MB); warn above 20 MB.
4. All required text present? At minimum, assert the model's totals strings appear in the extracted text where extraction is available. The `pdf` package does not provide text extraction; use a test-only parser or raster/golden verification. In production, at least verify the PDF opens in the `printing` preview without error.
5. SHA-256 computed and stored.
6. Private copy written before DB insert; if DB insert fails, delete the file and show an error.
7. `ReportExport` row contains the snapshot totals and page count.
8. Only then: `Report ready.` and navigate to preview.

### 11.19 Preview, save, share

- **Preview:** full-screen, pinch-zoom, page swipe, page indicator. Generated bytes are held in a controller; the private file path is also available. Preview works offline.
- **Save:** invoke the system SAF `CreateDocument` flow with a sanitized filename and `application/pdf`. Write bytes to the returned URI. On success, show `Saved to <location>`. On cancel, show nothing or a neutral `Save cancelled`. Never claim success on cancel.
- **Share:** write/copy to a cache file with the sanitized name and share via `share_plus` with MIME `application/pdf`. On success, no persistent toast is required; on cancel/error, do not claim shared.
- **Regenerate:** available from report history and preview; generates a new report number only if treated as a new export. Decision: `Regenerate` from a history row creates a new export with a new number and stores it, clearly labelled `Regenerated on …`. It never overwrites the original file.
- **Delete:** history deletion removes the private file and row after confirmation; shared/saved external copies cannot be recalled and the UI says so.
- Large PDFs: show file size in preview toolbar; warn before sharing > 20 MB.

### 11.20 PDF test matrix

| Test | Assertion |
|---|---|
| Full fixture report | Contains Given ₹6,000.00, Gross ₹6,400.00, Refunds ₹100.00, Spent ₹6,300.00, Closing −₹300.00; settlement label `Excess expenses to claim from company`; 3 day rows correct |
| Day 3 report | Opening ₹1,800.00, period advances 0, gross 2,200.00, refunds 100.00, closing −300.00; no full-tour settlement label |
| Zero advance | Given ₹0.00; closing negative; `No company advance recorded` context; no divide-by-zero |
| Exact balance | `No balance`; not `Paid`/`Approved` |
| No receipts | `0 receipts`; no blank appendix; missing-receipt caption |
| Receipt appendix | Image count matches; captions correct; page numbers include appendix |
| Long description | Wraps/clamps to 2 lines; row not split; no overflow warning |
| 100+ rows | Header repeats; no row split; page count correct; footer on every page |
| ₹ glyph | Renders in embedded font; no tofu; golden comparison |
| Devanagari name | Renders with fallback; no tofu |
| Multi-year range | Dates show year when needed; report period unambiguous |
| Refund-only period day | Refund appears, net negative, category reconciliation correct |
| Save/share cancellation | No false success message |
| Corrupt snapshot | Generation aborts; no partial file; error is actionable |
| Duplicate generate taps | Exactly one export row/file |

### 11.21 PDF acceptance checklist

- [ ] A4 portrait, margins as specified.
- [ ] Company/employee/tour/report metadata correct.
- [ ] Exactly one consistent snapshot timestamp.
- [ ] Summary reconciles to day-wise totals.
- [ ] Day-wise totals reconcile to category totals and settlement.
- [ ] Opening/closing correct for period reports.
- [ ] Refunds listed separately and subtracted.
- [ ] Advances listed separately and added to Given.
- [ ] Settlement label calculated, never approval language.
- [ ] Declaration and signature blocks intact and not split.
- [ ] Missing receipts stated honestly.
- [ ] Table headers repeat, rows never split.
- [ ] Page numbers `X of N` on every page.
- [ ] Disclaimer on every page.
- [ ] ₹ and Devanagari glyphs render.
- [ ] No raw IDs/timestamps beyond the generated timestamp.
- [ ] Preview/save/share work offline.
- [ ] Filename sanitized and non-destructive.

---

## 12. Validation, errors, and empty states

### 12.1 Validation philosophy

- Validate at the edge (form) for fast feedback, and again in the repository/transaction for correctness.
- Never rely on a disabled button as the only validation.
- Never save a financial record and then discover a validation failure.
- Never lose user-entered text because a receipt failed, a date is out of range, or a dialog was dismissed.
- Error messages say what happened, why, and what to do next. They do not say "Invalid input" or show stack traces.
- Cancellation is not an error. A dismissed camera, picker, share sheet, or save dialog returns silently (or with a neutral message).

### 12.2 Field validation

| Field | Rule | Message |
|---|---|---|
| Amount | Required; parses to paise; > 0; ≤ ₹99,99,99,999.99; ≤ 2 decimals | `Enter an amount greater than ₹0.00.` / `Use at most two decimal places.` / `Amount is too large.` |
| Category | Required; one of 12 | `Choose a category.` |
| Date | Required; valid ISO date; within tour dates for expenses/advances? Advances outside allowed; refunds ≥ expense date | `This date is outside the tour (03–06 Dec 2026).` / `Refund date cannot be before the expense date.` |
| Time | Optional; valid 00:00–23:59 | `Enter a valid time.` |
| Description | Optional; ≤ 240 chars | `Keep particulars under 240 characters.` |
| Merchant | Optional; ≤ 120 chars | Counter + limit |
| Payment method | Required (expense); enum | `Choose a payment method.` |
| Bill ref | Optional; ≤ 60 chars | Counter |
| Notes | Optional; ≤ 1,000 chars | Counter |
| From/To | Optional; ≤ 120 chars each | Counter |
| Transport mode | Optional; ≤ 60 chars | Counter |
| Vehicle/ticket ref | Optional; ≤ 80 chars | Counter |
| Advance amount | Required; > 0; cap | same money rules |
| Advance date | Required; valid | `Enter the date the advance was received.` |
| Refund amount | Required; > 0; ≤ remaining refundable | `Refund cannot exceed the remaining ₹X.` |
| Refund reason | Optional; ≤ 240 chars | Counter |
| Tour title | Required (trimmed); ≤ 80 | `Enter a tour title.` |
| Destination | Required; ≤ 120 | `Enter a destination.` |
| Purpose | Required; ≤ 240 | `Enter the purpose of travel.` |
| Start/end date | Required; end ≥ start | `End date must be on or after the start date.` |
| Employee name | Required only for export; ≤ 120 | `Add the employee name before generating a report.` |
| Company name | Required only for export; ≤ 160 | `Add the company name before generating a report.` |
| Company address | Optional; ≤ 500 | Counter |
| Receipts | ≤ 5; image decodes; writable storage | `Could not attach this image. The expense can still be saved without it.` |

### 12.3 Cross-field and state validation

| Situation | Behaviour |
|---|---|
| Expense date outside tour | Inline error; offer `Extend tour dates`; do not save until valid |
| Tour dates shrunk below existing expenses | Block save; list affected dates; offer to cancel or adjust |
| Tour completed | Editing/deleting blocked; banner with `Reopen tour`; report generation allowed |
| No tour selected | Gate to create/select tour; add actions disabled with explanation |
| Refund > remaining refundable | Inline error; repository re-checks in transaction |
| Expense amount reduced below refunded total | Inline error; repository re-checks |
| Delete expense with refunds | Blocked; `Refunded ₹X. Reduce or delete the refunds first.` |
| Delete tour with records | Blocked in normal UI; danger flow with typed title + backup offer |
| Delete active tour | Blocked until another tour is selected or it is the only empty tour? Decision: the selected tour cannot be deleted; select another or clear selection |
| Profile incomplete at export | Readiness card; generate disabled; link to profile |
| No transactions in scope | Generate disabled; `No financial records in this period.` |
| Zero advance | Allowed; remaining negative; budget panel explains |
| Exact zero remaining | `No balance`; never "paid" |
| Receipt permission denied | Expense can be saved; warning snackbar; no retry loop |
| Camera cancelled | No error; form unchanged |
| Storage full during save | Transaction fails; form preserved; actionable message |
| DB locked/busy | Retry once with short backoff; then error with retry |
| Clock changed/timezone changed | Existing local dates unchanged; "today" uses current local date |
| Duplicate save tap | Controller idempotency + PK; one row |
| Report generate double tap | Controller lock; one export |
| Backup restore wrong file | Validation error; current data untouched |
| Backup from newer schema | Refuse with `This backup was created by a newer app version. Update the app first.` |
| Backup from older schema | Migrate on a staged copy; validate; then restore |
| Missing receipt file | Show `File missing`; report counts it as missing; offer reattach/remove |
| Orphan receipt file | Settings storage cleanup; never auto-delete referenced files |
| Report file missing in history | Offer regenerate; original is lost and labelled so |

### 12.4 Error taxonomy and user-facing copy

| Failure | User message | Retry? | Technical handling |
|---|---|---|---|
| `ValidationFailure` | Field-specific | No | Focus first invalid field |
| `DatabaseFailure` | `Could not save your changes. Your data is unchanged. Try again.` | Yes | Log code/operation, no financial payload |
| `DatabaseBusy` | `The app is busy saving another change. Try again in a moment.` | Yes | Short backoff |
| `RefundConflictFailure` | `Refund exceeds the remaining refundable amount (₹X).` | No | Transaction abort |
| `TourStateFailure` | `This tour is completed. Reopen it to make changes.` | No | Guard |
| `FileStorageFailure` | `Could not save the receipt. Check free space and try again.` | Yes | Preserve form |
| `ReceiptPermissionFailure` | `Photo access was denied. You can still save the expense without a receipt, or enable access in Settings.` | No | No blocking |
| `PdfGenerationFailure` | `Could not build the report. Your records are safe. Try again or reduce the receipt appendix.` | Yes | Keep scope |
| `BackupValidationFailure` | `This backup is not valid: <specific reason>. Nothing was changed.` | No | Staged validation |
| `RestoreFailure` | `Restore failed. Your current data is unchanged.` | Yes | Rollback |
| `CancelledByUser` | Neutral/no message | — | Not logged as error |
| `UnexpectedFailure` | `Something went wrong. Your data is unchanged.` + diagnostic code | Yes | Local log, no PII |

### 12.5 Empty states

| Screen | Condition | Content |
|---|---|---|
| Dashboard | No tours | Illustration/icon, `Create your first tour`, short explanation; no KPI cards |
| Dashboard | Tour, no records | KPIs all ₹0.00; quick add; `No expenses yet. Add your first tea, cab, or hotel bill.` |
| Expenses | No expenses | Same, plus manual add |
| Expenses | No filter results | `No expenses match these filters.` + Clear filters |
| Expenses | Selected zero day | `No expenses recorded on this day.` + Add for this day |
| Advances | None | `No company advance yet. Expenses can still be recorded; remaining will be negative.` + Add advance |
| Reports | No records | Explain requirement; generate disabled |
| Report history | None | `No reports yet. Generate a complete-tour or day-wise statement.` |
| Receipts | None (detail) | `No receipt attached` with Add receipt |
| Receipt file | Missing | `File missing` with Reattach/Remove |
| Tour list | No completed | `Completed tours will appear here.` |
| Search | Empty query | Full list |
| Backup | Never | `No backup created yet.` |
| Profile | Incomplete | Checklist, not a blocking empty screen |

Every empty state has one clear action, not three competing ones. Illustrations are optional; use a restrained icon, not an emoji.

### 12.6 Loading, success, and failure feedback

- **Loading:** skeleton or spinner with a text label after 300 ms; do not flash a spinner for fast local reads.
- **Saving:** button becomes `Saving…` with spinner; inputs remain visible; back is guarded.
- **Success:** snackbar after commit, e.g. `Lunch ₹350.00 added`; Undo only where safe.
- **Failure:** inline banner/snackbar; form remains; retry where idempotent.
- **Report generation:** modal with phase text; cancel before isolate render; no fake percentage.
- **Restore:** staged progress; explicit confirmation before replacement; final counts.
- **No success toast on cancel.** This is a repeated rule because it is the most common trust-breaking bug.

### 12.7 Confirmation and destructive-action policy

| Action | Confirmation |
|---|---|
| Delete expense without refunds | Dialog naming amount/category; warns reports change |
| Delete expense with refunds | Blocked (not a confirmable destructive action) |
| Delete advance | Dialog naming amount/date; warns KPIs change |
| Delete refund | Dialog naming amount; warns totals change |
| Delete empty tour | Dialog with tour title |
| Delete tour with records | Danger flow: automatic backup offer + type tour title + final warning |
| Delete all data | Type `DELETE`; backup offer; second confirmation |
| Restore backup | Preview + `Replace all current data` + backup offer |
| Complete tour | Confirmation explaining edit lock, not data loss |
| Reopen tour | Confirmation; no data change |
| Discard unsaved expense | `Discard changes?` only if dirty |
| Delete report history | Confirmation; notes external copies cannot be recalled |

Use destructive red for the final action, neutral for cancel. Default focus on Cancel for destructive dialogs; never make destructive the default action.

### 12.8 Accessibility of errors

- Inline error text is associated with the field via `Semantics`/`InputDecoration.errorText`.
- On submit failure, announce `Form has N errors` and focus the first invalid field.
- Error banners use `liveRegion` semantics where appropriate.
- Do not rely on red alone; include an icon and text.
- Dialog titles are announced; focus is trapped; back dismisses safely.

---

## 13. Test and QA plan

### 13.1 Test pyramid

| Level | Scope | Tooling | Required |
|---|---|---|---|
| Unit | Money, dates, ledger, report model, filenames, validation | `flutter_test` | Yes |
| Database | Drift CRUD, transactions, triggers, migrations | `drift_dev` schema tools + `sqlite3` in-memory | Yes |
| Repository | Idempotency, receipt association, refund caps, tour isolation | `flutter_test` + in-memory DB | Yes |
| Widget | Dashboard, forms, quick add, lists, errors, accessibility | `flutter_test` | Yes |
| Golden | KPI layouts, dark? (no dark), PDF pages | `matchesGoldenFile` | Yes for critical surfaces |
| Integration | Full journey on emulator/device | `integration_test` | Yes before delivery |
| Manual | Camera/gallery/SAF/share/OEM behaviour | Checklist | Yes |

Tests must run offline and deterministically. No test may depend on the current real date/time; inject a `Clock` and fixed timezone/locale.

### 13.2 Unit tests: money

| Test | Input | Expected |
|---|---|---|
| Zero | 0 paise | `₹0.00` |
| Paise only | 30 | `₹0.30` |
| Hundreds | 75000 | `₹750.00` |
| Thousands grouping | 500000 | `₹5,000.00` |
| Indian grouping | 12345678 | `₹1,23,456.78` |
| Crore grouping | 1000000000 | `₹1,00,00,000.00` |
| Negative | -80000 | `-₹800.00` |
| Cap | 999999999999 | `₹99,99,99,999.99` |
| Parse integer | `750` | 75000 |
| Parse decimal | `750.5` | 75050 |
| Parse grouping | `1,23,456.78` | 12345678 |
| Parse rupee symbol | `₹ 1,234.5` | 123450 |
| Reject empty | `` | error |
| Reject zero | `0` | error |
| Reject negative | `-5` | error |
| Reject three decimals | `1.234` | error |
| Reject junk | `12abc` | error |
| Reject multiple dots | `1.2.3` | error |
| Reject too large | `100000000000` | error |
| Reject dangling dot | `750.` | error |
| No double | values around 0.1 + 0.2 | exact 30 paise |

Add a property test (or seeded loop) over thousands of random valid paise values: formatter output parsed back equals the original; grouping has the expected comma positions; no `double` is used.

### 13.3 Unit tests: dates

- Local date parse/format round-trips across leap years and month ends.
- `2026-12-03` sorts before `2026-12-04` lexicographically.
- Adding days across DST in a timezone with DST does not change the stored local date (date arithmetic uses calendar days, not 24-hour durations).
- Device timezone change does not alter stored date text.
- Day range inclusivity: single day start = end.
- Date range start > end rejected.

### 13.4 Unit tests: ledger engine

**Acceptance fixture (must pass exactly):**

```dart
final ledger = engine.computeTourLedger(
  advances: [
    advance(day: '2026-12-03', paise: 500000),
    advance(day: '2026-12-04', paise: 100000),
  ],
  expenses: [
    expense(day: '2026-12-03', paise: 100000),
    expense(day: '2026-12-04', paise: 320000),
    expense(day: '2026-12-05', paise: 220000),
  ],
  refunds: [
    refund(expenseIndex: 2, day: '2026-12-05', paise: 10000),
  ],
);

expect(ledger.givenPaise, 600000);
expect(ledger.grossPaise, 640000);
expect(ledger.refundsPaise, 10000);
expect(ledger.spentPaise, 630000);
expect(ledger.remainingPaise, -30000);
```

Day rows:

| Date | Opening | Advances | Gross | Refunds | Net | Closing |
|---|---:|---:|---:|---:|---:|---:|
| 03 Dec | 0 | 500000 | 100000 | 0 | 100000 | 400000 |
| 04 Dec | 400000 | 100000 | 320000 | 0 | 320000 | 180000 |
| 05 Dec | 180000 | 0 | 220000 | 10000 | 210000 | -30000 |

Period tests:

- Day 3 only: opening 180000, advances 0, gross 220000, refunds 10000, closing -30000.
- Day 2 only: opening 400000, advances 100000, gross 320000, closing 180000.
- Days 2–3: opening 400000, advances 100000, gross 540000, refunds 10000, closing -30000.
- Range before any transaction: opening 0, closing 0; no rows.
- Refund dated after the expense but in a later period: expense period closing unaffected by refund until refund period; refund period opening includes gross but not refund; closing drops.

Invariant tests:

- Σ day net == spent.
- Σ category net == spent.
- Given + refunds − gross == remaining.
- Period closing == opening + advances − gross + refunds.
- Zero advance does not divide by zero.
- Refund never increases given.
- Multiple partial refunds sum correctly.
- Refund exactly equal to expense yields net 0 and is allowed; further refund rejected.
- Empty dataset yields all zeros and `No balance`.
- One expense with no advance yields negative remaining.
- Total of category gross equals gross.
- Ordering is deterministic: date asc, time asc/null first? Define: time null sorts before non-null on the same date, then createdAtUtc, then id. Test it.
- Advances dated before travel included in full tour and in opening for later periods.
- Refund dated after travel included in full tour closing.

### 13.5 Unit tests: percentages and labels

- 75000/500000 → 15.0%.
- 580000/500000 → 116.0%; bar width capped at 100%.
- 0/0 → no percentage, `No company advance recorded`.
- 500000/500000 → 100.0%, remaining 0 → `No balance`.
- Remaining < 0 → label `Extra spent: ₹800.00`.
- Settlement labels: positive/negative/zero exactly as specified; assert no forbidden words (`approved`, `reimbursed`, `paid`, `settled`) in generated label strings.
- Rounding of percent uses integer math; no float drift.

### 13.6 Database and repository tests

- Foreign keys enabled on every connection (`PRAGMA foreign_keys` returns 1).
- Insert expense with duplicate ID is idempotent; second save returns the same row; no duplicate attachments.
- Deleting a tour cascades in a raw test; normal repository blocks non-empty tour deletion.
- Deleting an expense with refunds fails with `RefundConflict`.
- Refund over cap fails at repository and trigger level.
- Cross-tour refund link fails at trigger.
- Expense amount update below refunded total fails.
- Refund date before expense date fails.
- Expense date outside tour fails at repository.
- Tour date shrink with out-of-range expenses fails and lists dates.
- Completed tour writes fail at repository.
- Category/payment unknown codes fail conversion instead of silently mapping.
- Unique report number enforced.
- Report export insert + file write ordering: DB failure removes orphan file; file failure prevents DB row.
- Reactive ledger emits one consistent snapshot after a transaction; no intermediate zero flash (test stream emissions).
- Tour isolation: two tours with overlapping dates never mix totals.
- Concurrent refund inserts cannot exceed cap (transaction serialization/trigger).
- Money stored as INTEGER and read back exactly at cap.
- Migration v1→v2 (when introduced) preserves rows and invariants.
- Backup restore into empty DB produces identical ledger and file hashes.
- Restore validation rejects: bad checksum, path traversal entry, missing manifest, unknown category, duplicate IDs, refund over cap, expense outside tour, truncated ZIP.

### 13.7 Widget tests

| Test | Assertion |
|---|---|
| Dashboard KPI order | Given, Remaining, Spent in that exact order; only three KPI cards |
| Negative remaining | Amount red, text contains `Extra spent`, minus sign present |
| Positive remaining | Mint status + `Balance available`; no red |
| Zero remaining | `No balance`; not `Paid` |
| No tour | Empty state; no KPI zeros pretending a tour exists |
| KPI update | Record expense → values update without manual refresh |
| Filters do not change KPIs | Apply category/date filter on Expenses; dashboard values unchanged |
| Quick add | Tap Water → amount 20 → save → row appears; snackbar; one DB row |
| Double tap save | One row only; button disabled during save |
| Save failure | Form remains; values preserved; error shown |
| Receipt denial | Expense saves; warning; no block |
| Manual form validation | Empty amount/category/date shows inline errors; focus first invalid |
| Refund cap | Enter too much → inline error; no save |
| Refund display | Original expense shows refund badge; refund row distinct |
| Completed tour | Edit/add disabled; reopen action present |
| Tour switch | Totals change; no stale previous-tour values |
| Reports readiness | Missing profile blocks generate with link |
| Report generation duplicate taps | One export row; progress shown |
| Backup restore confirmation | No replacement until explicit confirm |
| Large text 2.0 | No overflow exceptions; KPI stack; buttons reachable |
| Narrow width 320 dp | No clipping; labels wrap |
| Screen reader semantics | KPI semantics include label, amount, meaning; icon buttons labelled |
| Keyboard navigation | Form fields reachable; save bar above keyboard |
| Empty states | One primary action; no dead links |

Use `tester.binding.platformDispatcher.textScaleFactorTestValue` (or current API) for scaling; reset after each test. Test both LTR English and a Devanagari employee name.

### 13.8 Golden tests

Golden surfaces:

1. Dashboard with fixture at 360 × 800, 1.0× text.
2. Dashboard with negative remaining at 360 × 800.
3. Dashboard at 320 × 640, 1.3× and 2.0× text (stacked KPIs).
4. Dashboard tablet 800 × 1280.
5. Expense list with refunds and missing receipt.
6. Quick add sheet.
7. PDF page 1 (complete tour fixture).
8. PDF day-wise continuation page with repeated header.
9. PDF settlement/declaration page.
10. PDF receipt appendix page.
11. Empty dashboard.

Rules:

- Goldens run on a pinned CI image/font set; document platform differences.
- Generate goldens only after design approval; do not blindly accept changed goldens.
- PDF goldens are rasterized at a fixed DPI for comparison. Keep a text-based assertion alongside, because raster goldens can hide content changes? Actually raster catches visual changes; add structural tests for totals/row counts.
- Review every golden diff manually.

### 13.9 Integration tests

End-to-end on Android emulator/device:

1. Fresh install → onboarding skip → create tour with ₹5,000 advance.
2. Add Day 1 ₹1,000 expense via quick add.
3. Add Day 2 ₹1,000 advance and ₹3,200 expenses (two entries).
4. Add Day 3 ₹2,200 expense and ₹100 refund.
5. Assert dashboard: ₹6,000 / −₹300 / ₹6,300.
6. Open Expenses, filter Day 3, assert day net ₹2,100 and KPIs unchanged.
7. Generate Day 3 report; assert preview opens; save to Downloads; share sheet opens (cancel).
8. Generate full report; assert page count and settlement label; save.
9. Attach a camera/gallery receipt (or inject a fake picker in test); deny permission path separately.
10. Kill/relaunch app; data persists.
11. Complete tour; assert editing blocked; reopen; data unchanged.
12. Create second tour; assert isolation.
13. Backup to app-private/SAF; wipe data; restore; assert all totals and receipts return.
14. Restore a corrupt file; assert data untouched.
15. Change system text scale to 2.0; smoke dashboard/form; no overflow.

Use a test-only `ImagePicker` abstraction (fake) for deterministic integration tests; keep a manual device test for the real picker.

### 13.10 Performance and resource tests

- Cold start to dashboard < 2 s on a mid-range device with 1,000 expenses.
- Ledger recompute < 50 ms for 1,000 expenses on a mid-range device; if not, optimize query/indexes.
- Expense save < 300 ms excluding receipt processing.
- Receipt processing (decode/resize/encode) off the UI isolate; UI remains responsive.
- Report generation for 60 expenses + 20 receipts < 5 s; memory stable.
- Backup/restore 100 MB does not OOM; streams files.
- No jank on scrolling a 1,000-row list (use lazy list; paginate/group).
- Database size reasonable; WAL checkpoint policy.

### 13.11 Accessibility QA

- TalkBack pass on dashboard, quick add, expense form, report readiness, restore confirmation.
- 48 dp targets; no overlapping semantics.
- Contrast check for all token combinations, especially `#647381` on white and white on gradient.
- Text scale 1.0, 1.3, 1.5, 2.0; no clipping/overflow; test with bold text setting if available.
- Colour-blind check: status uses text/icons, not colour alone.
- Switch access/keyboard: all actions reachable; focus order logical.
- Reduce motion respected.
- Error announcements and focus management verified.

### 13.12 Manual device checklist

| Area | Checks |
|---|---|
| Install | Debug APK installs via adb; app opens; no missing native lib |
| Camera | Permission allow/deny; cancel; rotate; large photo; low storage |
| Gallery | Photo picker; multiple selection if supported; HEIC/PNG/JPEG |
| Receipts | Thumbnail orientation; zoom; delete; replace; missing file |
| SAF save | Save to Downloads, Drive provider if present, cancel, duplicate name |
| Share | Share sheet opens; cancel; target app receives valid PDF |
| PDF viewer | External viewer opens; ₹/Devanagari render; pages complete |
| Keyboard | Numeric keyboard; decimal; back; save bar; no obscured fields |
| Back | Form dirty prompt; PDF preview; sheet; predictive back |
| Lifecycle | Background during save/generate; rotate; process death/draft restore |
| Timezone | Change timezone; existing dates stable; today updates |
| Storage | Low storage error; orphan cleanup; database size |
| Large data | 500+ expenses; long descriptions; many receipts; report speed |
| OEMs | At least one Samsung/Xiaomi/Pixel if available; camera differences |

### 13.13 Test data and fixtures

- Never ship fixtures in the release app.
- Tests use in-memory Drift DB and fixed `Clock`.
- The acceptance fixture is a named builder in test utilities so every layer uses identical data.
- PDF golden fixtures use fixed fonts and a fixed generation timestamp/timezone.
- Backup fixtures include a small ZIP with receipts and a corrupt variant.

### 13.14 CI and local commands

```powershell
cd D:\TripFinance\app
flutter pub get
dart run build_runner build --delete-conflicting-outputs
flutter analyze
flutter test
flutter test --coverage
flutter test test/golden --update-goldens   # only when intentionally updating
flutter build apk --debug
flutter build apk --release --split-per-abi
```

CI should run analyze, unit/DB/widget tests, and build on every change; golden and integration tests on a pinned emulator image. A release is blocked by any failing test, analyzer error, or golden diff not reviewed.

### 13.15 Definition of done

A feature is done only when:

- behaviour matches this plan and the brief;
- unit/DB/widget tests exist and pass;
- accessibility labels and large-text behaviour are verified;
- error and empty states are implemented;
- no new analyzer warnings;
- relevant golden/integration tests pass;
- PDF changes have a visual review with the fixture;
- the manual smoke journey on a device passes;
- documentation is updated.

---

## 14. Implementation phases

The sequence below is dependency-ordered. Each phase has an exit criterion; do not start the next phase on a failing criterion. Estimates assume one senior Flutter developer with design/QA support, after the environment is ready.

### Phase 0 — Environment readiness (0.5–1 day)

Tasks:

- Install Flutter 3.50.1 stable; verify `flutter --version` and `flutter doctor -v`.
- Install Android SDK command-line tools, platform 36, build-tools 36.0.0, NDK 28.2.13676358.
- Accept licenses; set `flutter config --android-sdk`.
- Create or connect an API 36 emulator; confirm `adb devices`.
- Add the missing reference screenshot `14915.jpg` if pixel matching is required.
- Create the project with `flutter create` and confirm a debug APK builds before adding packages.

Exit criteria:

- `flutter doctor` shows no blocking Android issue.
- `flutter run` launches the counter app on the emulator/device.
- A hello-world debug APK installs and opens.
- Reference image present or explicitly waived.

**This phase is currently blocked**: Flutter is not installed and API 36/NDK are missing. No code or APK can be produced until this is resolved.

### Phase 1 — Project foundation (1–2 days)

Tasks:

- Create folder structure under `app/lib` per section 10.1.
- Add pinned dependencies; commit `pubspec.lock`.
- Configure analysis options, lints, formatting, CI skeleton.
- Implement theme tokens, typography, spacing, `AppScaffold`, core widgets.
- Set up `go_router` shell with four placeholder tabs.
- Set Android manifest: no INTERNET, allowBackup false, edge-to-edge, predictive back, app label, splash.
- Add font assets and licenses; verify ₹/Devanagari rendering in a scratch screen.

Exit criteria:

- App builds and runs with the shell and design tokens.
- No analyzer warnings.
- Font/glyph smoke test passes.
- Navigation between four tabs works with state preservation.

### Phase 2 — Domain and financial engine (2–3 days)

Tasks:

- Implement `Money`, formatter, parser, `LocalDate`, `LocalTime`, `Clock`.
- Implement category/payment enums with stable codes.
- Implement `LedgerEngine`, day/period/category models, labels.
- Write all unit tests from section 13.2–13.5, including the acceptance fixture.
- Implement report model types and filename sanitizer.

Exit criteria:

- 100% of money/ledger/date unit tests pass.
- Fixture produces ₹6,000 / ₹6,400 / ₹100 / ₹6,300 / −₹300 and Day 3 opening ₹1,800.
- No floating-point money math; grep/CI check for `double` in money paths.
- `dart analyze` clean.

### Phase 3 — Database, schema, repositories (3–4 days)

Tasks:

- Define Drift tables, converters, checks, indices, triggers.
- Implement database connection, foreign keys, migrations baseline, schema export.
- Implement DAOs and repositories with transactions and idempotent saves.
- Implement receipt storage and image pipeline.
- Implement reactive ledger provider.
- Write DB/repository tests from section 13.6.

Exit criteria:

- Schema tests, trigger tests, idempotency tests pass.
- Tour isolation verified.
- Refund caps enforced at repository and DB.
- Ledger stream emits consistent snapshots.
- Migration baseline snapshot committed.

### Phase 4 — Tours, profile, advances (2–3 days)

Tasks:

- Onboarding/profile screens and completeness state.
- Tour list/selector, create/edit, complete/reopen, date guard.
- Advances list/form/edit/delete.
- Tour switching and active-tour persistence.
- Empty states, confirmations, validation.
- Widget tests for these flows.

Exit criteria:

- Create tour with/without initial advance.
- Multiple tours remain isolated.
- Date shrink guard works.
- Complete/reopen does not alter totals.
- Advances update KPIs immediately.

### Phase 5 — Expenses, Quick Add, receipts (4–5 days)

Tasks:

- Dashboard-independent expense list, search, filters, day strip, daily subtotals.
- Quick Add sheet with 12 categories, presets, amount pad, idempotent save, undo.
- Manual expense form with all fields, conveyance block, draft handling.
- Expense detail, edit, delete, duplicate.
- Refund add/edit/delete with caps.
- Receipt capture/gallery, thumbnails, viewer, missing-file handling.
- Widget tests and manual camera tests.

Exit criteria:

- ₹20 water can be added in a few taps; full form still available.
- Repeated taps never duplicate.
- Refunds reduce Spent and never increase Given.
- Receipt denial does not block saving.
- Filters do not change dashboard KPIs.
- Large text and 320 dp layouts pass.

### Phase 6 — Dashboard and responsive polish (2 days)

Tasks:

- Exactly three KPI cards in order, negative/zero/positive states.
- Tour chip, budget bar, quick add panel, today card, recent expenses.
- Responsive KPI measurement and stacked fallback.
- Semantics and TalkBack pass.
- Golden tests for dashboard states.

Exit criteria:

- KPI order/values exact for all edge cases.
- No clipping at 320 dp / 2.0× text.
- Negative remaining red with `Extra spent`.
- Dashboard updates reactively.
- Goldens reviewed.

### Phase 7 — PDF reports (5–6 days)

Tasks:

- Report readiness, scope selection, snapshot loading.
- Report model, fonts, theme, table layout, pagination.
- Full/day/range reports, settlement, declaration, receipt appendix.
- Isolate generation, validation, private file storage, export history.
- Preview, SAF save, share.
- PDF goldens and structure tests; fixture review.

Exit criteria:

- Fixture full/day PDFs match expected totals and labels.
- Headers repeat, rows don't split, footers/page numbers on every page.
- ₹ and Devanagari render.
- Report history survives restart.
- Duplicate generate taps produce one export.
- Save/share cancellation does not claim success.
- Generation does not block the UI.

### Phase 8 — Backup, settings, privacy (2–3 days)

Tasks:

- Settings sections, profile, preferences, storage, about.
- Backup ZIP creation with manifest/checksums; SAF save/share.
- Restore validation, staging, confirmation, rollback, reopen DB.
- Danger zone, orphan cleanup, missing-file report.
- Backup/restore integration tests.

Exit criteria:

- Backup → wipe → restore reproduces all totals/receipts.
- Corrupt/incompatible backup leaves data untouched.
- Restore requires explicit confirmation.
- Settings values are real and persisted.
- No network permission; allowBackup false.

### Phase 9 — QA, performance, accessibility, release (4–5 days)

Tasks:

- Full test suite, coverage review, integration journey.
- Performance profiling and large-data test.
- Accessibility audit at multiple text scales.
- Device matrix (at least emulator + one physical device if available).
- Screenshots and sample PDFs.
- Versioning, app icon, splash, release signing config.
- Build debug and release APKs; install and smoke test.
- Write README/build/install/test/limitations/release-signing docs.

Exit criteria:

- All automated tests pass; analyzer clean.
- Manual smoke journey passes on a clean install.
- Debug APK installs; release APK signed and installs (if keystore provided).
- Sample PDFs match the fixture.
- Screenshots captured from the real app.
- Documentation complete and honest about limitations.

### 14.1 Critical path and parallelisation

```text
Phase 0 → Phase 1 → Phase 2 → Phase 3 → Phase 5 → Phase 7 → Phase 9
                         └────→ Phase 4 ────┘
                                      └→ Phase 6 (after 4/5 data)
                                                       └→ Phase 8
```

- Phase 2 can overlap with Phase 1 only for pure Dart code.
- Phase 4 and Phase 5 can overlap once repositories exist.
- Phase 7 depends on stable report models and receipts, not on final dashboard visuals.
- Phase 8 depends on stable schema and receipt paths.
- Do not start Phase 7 pagination before the report model is frozen; otherwise totals logic will churn.

### 14.2 Risk buffers

Add 20% buffer to PDF (pagination/receipts) and 15% to receipts (OEM/camera). If the reference screenshot arrives late, visual polish may require an additional 1–2 days; do not compress financial testing to absorb it.

---

## 15. Deliverables

### 15.1 Deliverable register

| # | Deliverable | Acceptance | Status at planning date |
|---|---|---|---|
| D1 | Flutter source code in `D:\TripFinance\app` | Builds with pinned toolchain; analyzer clean; tests pass | **Not produced** |
| D2 | Installable debug APK | `adb install` succeeds; app launches on API 36 | **Not produced** |
| D3 | Release APK/AAB (optional, signed) | Signed with user-provided keystore; installs; upgrades debug? (different signature — uninstall required) | **Not produced** |
| D4 | Build/install instructions | Exact commands, SDK versions, troubleshooting | Planned (section 16) |
| D5 | Dependency/SDK version manifest | `pubspec.yaml`, `pubspec.lock`, Gradle files, `flutter doctor` output | Planned (section 5) |
| D6 | Financial-rule explanation | Definitions, integer paise, refunds, period opening/closing, fixture | Planned (section 8) |
| D7 | Screenshots | Real app, dashboard/expenses/quick add/report preview/settings, phone + large text | **Not produced** |
| D8 | Sample PDFs | Full-tour fixture and Day 3 report, generated by the app | **Not produced** |
| D9 | Test summary | Pass counts, coverage, device matrix, known gaps | **Not produced** |
| D10 | Limitations and substitutions | Flutter vs Kotlin, Drift vs Room, unencrypted backup, deferred features | Planned (sections 4, 17) |
| D11 | Release-signing instructions | Keystore creation, `key.properties`, Gradle config, Play upload notes | Planned (section 16.5) |
| D12 | Implementation plan (this document) | Reviewed and approved | **Complete (draft)** |

### 15.2 What "done" means for the final handoff

A handoff is complete only when D1–D12 are present or explicitly waived, with:

- source that builds from a clean checkout using documented commands;
- an APK the user can install;
- real screenshots, not mockups;
- sample PDFs matching the acceptance fixture;
- a test log with actual results, including any skipped manual tests;
- a limitations section that does not hide unbuilt features;
- no claim of Play Store publication or company approval.

### 15.3 Artifact layout after implementation

```text
D:\TripFinance\
  Tour_Expense_Tracker_Flutter_Implementation_Plan.md
  README.md
  app\                         Flutter source
  artifacts\
    apk\
      tour-expense-tracker-debug.apk
      tour-expense-tracker-release.apk   (if signed)
    pdfs\
      Tour_Expense_Pune_2026-12-03_to_2026-12-06.pdf
      Tour_Expense_Pune_Day_2026-12-05.pdf
    screenshots\
      01-dashboard.png
      02-dashboard-negative.png
      03-expenses.png
      04-quick-add.png
      05-expense-form.png
      06-report-preview.png
      07-settings.png
      08-large-text.png
  docs\
    TEST_REPORT.md
    BUILD_AND_INSTALL.md
    RELEASE_SIGNING.md
    FINANCIAL_RULES.md
    LIMITATIONS.md
```

### 15.4 Honest status statement

As of this document, **no source code, APK, screenshots, sample PDF, or test run exists**. This plan is the design and implementation baseline. Any later claim of completion must be backed by the artifacts above and a reproducible build. This is stated deliberately so the plan is not mistaken for a delivered app.

---

## 16. Build, install, and release runbook

### 16.1 Prerequisites

| Requirement | Version/notes |
|---|---|
| Windows | 10/11 x64 |
| Flutter | 3.50.1 stable |
| Dart | 3.14.0 (bundled) |
| Java | JDK 21 (17 minimum) |
| Android SDK | platform 36, build-tools 36.0.0 |
| NDK | 28.2.13676358 |
| adb | Platform tools current |
| Device | Android 7.0+ (minSdk 24); API 36 recommended |
| Disk | ≥ 10 GB free for SDK/builds |
| RAM | ≥ 8 GB recommended for Gradle/emulator |

### 16.2 First-time setup (already partially blocked)

See section 5.2 for the full bootstrap. Summary:

```powershell
# Flutter
$flutterRoot = "C:\dev\flutter"
Invoke-WebRequest `
  -Uri "https://storage.googleapis.com/flutter_infra_release/releases/stable/windows/flutter_windows_3.50.1-stable.zip" `
  -OutFile "C:\dev\flutter_3.50.1.zip"
Expand-Archive "C:\dev\flutter_3.50.1.zip" -DestinationPath $flutterRoot
$env:Path = "$flutterRoot\flutter\bin;$env:Path"
flutter --version

# Android SDK components
$sdk = "$env:LOCALAPPDATA\Android\Sdk"
& "$sdk\cmdline-tools\latest\bin\sdkmanager.bat" `
  "platforms;android-36" `
  "build-tools;36.0.0" `
  "ndk;28.2.13676358" `
  "platform-tools" `
  "emulator"
& "$sdk\cmdline-tools\latest\bin\sdkmanager.bat" --licenses
flutter config --android-sdk "$sdk"
flutter doctor -v
```

If `cmdline-tools` is absent, install Android Studio once or download the command-line tools ZIP and extract it to `%LOCALAPPDATA%\Android\Sdk\cmdline-tools\latest` with the expected `bin`, `lib`, etc. layout. A bare folder named `latest` without the tools inside will not work.

### 16.3 Project bootstrap

```powershell
cd D:\TripFinance
flutter create `
  --platforms=android `
  --org com.tripfinance `
  --project-name tour_expense_tracker `
  --description "Offline tour expense tracking and PDF statements" `
  app
cd app
flutter pub get
```

Then apply the dependencies and Android settings in sections 5.4 and 5.7. Do not run `flutter create` over an existing app directory without checking; it can overwrite template-owned files.

### 16.4 Debug build and install

```powershell
cd D:\TripFinance\app
flutter clean
flutter pub get
dart run build_runner build --delete-conflicting-outputs
flutter analyze
flutter test
flutter build apk --debug
adb devices
adb install -r build\app\outputs\flutter-apk\app-debug.apk
adb shell monkey -p com.tripfinance.tour_expense_tracker -c android.intent.category.LAUNCHER 1
```

Notes:

- `-r` replaces an existing install of the same signature and preserves app data. If the package is not installed, `-r` still works on modern adb.
- If install fails with `INSTALL_FAILED_UPDATE_INCOMPATIBLE`, the existing app has a different signing key (e.g., Play build). Uninstall first; this deletes app data. Warn the user and back up first.
- If `adb` shows `unauthorized`, accept the USB debugging prompt on the device.
- If the APK is `app-debug.apk` but the device is arm64, a universal debug APK installs fine. Release `--split-per-abi` produces per-ABI files; choose `arm64-v8a` for most phones.
- A debug APK is larger and slower; it is acceptable for review, not for production distribution.

### 16.5 Release signing

**Generate a keystore (once, keep it safe):**

```powershell
keytool -genkeypair `
  -v `
  -keystore D:\TripFinance\keystore\tour-expense-release.jks `
  -keyalg RSA `
  -keysize 4096 `
  -validity 10000 `
  -alias tour-expense `
  -storepass <STORE_PASSWORD> `
  -keypass <KEY_PASSWORD> `
  -dname "CN=Tour Expense Tracker, OU=Mobile, O=<Your Company>, L=<City>, ST=<State>, C=IN"
```

Do not commit the `.jks`, passwords, or `key.properties` to version control. Back up the keystore and passwords offline; losing them prevents updates to the same app identity.

**`android/key.properties` (local only, gitignored):**

```properties
storePassword=<STORE_PASSWORD>
keyPassword=<KEY_PASSWORD>
keyAlias=tour-expense
storeFile=D:/TripFinance/keystore/tour-expense-release.jks
```

**`android/app/build.gradle.kts` signing config (shape):**

```kotlin
import java.util.Properties
import java.io.FileInputStream

val keystoreProperties = Properties()
val keystorePropertiesFile = rootProject.file("key.properties")
if (keystorePropertiesFile.exists()) {
    keystoreProperties.load(FileInputStream(keystorePropertiesFile))
}

android {
    // ...
    signingConfigs {
        create("release") {
            if (keystorePropertiesFile.exists()) {
                keyAlias = keystoreProperties["keyAlias"] as String
                keyPassword = keystoreProperties["keyPassword"] as String
                storeFile = file(keystoreProperties["storeFile"] as String)
                storePassword = keystoreProperties["storePassword"] as String
            }
        }
    }
    buildTypes {
        release {
            signingConfig = signingConfigs.getByName("release")
            isMinifyEnabled = true
            isShrinkResources = true
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro"
            )
        }
    }
}
```

Verify the actual Flutter 3.50.1 template uses the Kotlin DSL shown; adapt if the generated file differs. Do not copy snippets blindly over a newer template.

**Build:**

```powershell
flutter build apk --release --split-per-abi
flutter build appbundle --release
```

Artifacts:

```text
build\app\outputs\flutter-apk\app-arm64-v8a-release.apk
build\app\outputs\flutter-apk\app-armeabi-v7a-release.apk
build\app\outputs\flutter-apk\app-x86_64-release.apk
build\app\outputs\bundle\release\app-release.aab
```

**Verify signature and install:**

```powershell
& "$sdk\build-tools\36.0.0\apksigner.bat" verify --print-certs `
  build\app\outputs\flutter-apk\app-arm64-v8a-release.apk
adb install -r build\app\outputs\flutter-apk\app-arm64-v8a-release.apk
```

**Play Store notes:**

- Use the AAB for Play; APKs are for direct distribution.
- Play App Signing may re-sign the app; the local keystore becomes the upload key. Follow Play Console instructions.
- `targetSdk 36` must satisfy the current Play requirement at submission time; verify the deadline.
- Complete Data safety (no collection, offline), privacy policy (if required), content rating, and store listing. Do not claim company endorsement.
- Keep version code monotonic (`version: 1.0.0+1`, then `+2`, etc.).

### 16.6 Build troubleshooting

| Symptom | Likely cause | Fix |
|---|---|---|
| `Flutter not found` | PATH not updated | Add `C:\dev\flutter\flutter\bin`; restart terminal |
| `No Android SDK found` | `ANDROID_HOME`/config missing | `flutter config --android-sdk <sdk>` |
| `platforms;android-36` missing | SDK incomplete | `sdkmanager "platforms;android-36"` |
| NDK version mismatch | Template expects 28.2.13676358 | Install exact NDK or set `ndkVersion` consistently |
| Gradle download slow/fails | Network/proxy | Configure Gradle proxy; retry; use a local mirror if allowed |
| `INSTALL_FAILED_UPDATE_INCOMPATIBLE` | Signature mismatch | Uninstall (back up first) or use matching key |
| `INSTALL_FAILED_INSUFFICIENT_STORAGE` | Device full | Free space; use a smaller split APK |
| `adb device unauthorized` | USB debugging prompt | Accept on device; revoke/reauth if needed |
| PDF missing ₹ glyph | Font not embedded/selected | Verify Inter glyph; add fallback; rebuild |
| Crash on DB open | Native SQLite lib missing | Check `drift_flutter` setup; clean build; verify ABI |
| White screen after splash | Routing/bootstrap error | Check logs; verify DB migration; add error screen |
| Release build fails after minify | Missing keep rules | Add ProGuard rules for plugins; test release build early |

### 16.7 Upgrade and data safety

- Test an upgrade install over the previous version with real data before release.
- Never change the application ID after release.
- Increment `version` code for every uploaded build.
- Migration failures must show a recovery screen, not wipe data.
- Keep a backup before installing a major update during QA.

---

## 17. Risks, assumptions, and open questions

### 17.1 Current blockers

| Blocker | Impact | Resolution |
|---|---|---|
| Flutter/Dart not installed | Cannot scaffold, analyze, test, or build | Install Flutter 3.50.1 stable |
| Android platform 36 missing | Flutter 3.50.1 template targets 36; build will fail or prompt | Install `platforms;android-36` |
| NDK 28.2.13676358 missing | Native build/plugin compatibility | Install exact NDK via sdkmanager |
| `cmdline-tools` missing | `sdkmanager`/`avdmanager` unavailable | Install command-line tools or Android Studio |
| No confirmed device/emulator | Cannot install or manually test | Create API 36 AVD or connect a physical device |
| `14915.jpg` missing | Cannot verify pixel-level visual match | Provide the image or accept token-based design |

### 17.2 Product and design risks

| Risk | Likelihood | Impact | Mitigation |
|---|---|---|---|
| Screenshot arrives late and changes layout | Medium | Rework of dashboard/components | Keep tokens centralized; defer final goldens; design for variants |
| Three KPI cards don't fit at 320 dp/large text | High | Clipping/illegibility | Measured 3-column → stacked fallback; test at 2.0× |
| PDF pagination bugs (split rows, wrong page counts) | High | Unprofessional report, wrong `X of N` | Model-first layout, row-height measurement, two-pass page numbers, large-data tests |
| ₹ or Devanagari glyph missing | Medium | Tofu in PDF | Bundle fonts, glyph golden, fallback; block release if broken |
| Receipt images make PDFs huge | High | Slow generation, share failures | Downscale appendix images, estimate size, warn, allow exclude |
| Camera/gallery differences by OEM | Medium | Receipt failures | Abstract picker, test deny/cancel, never block expense save |
| Backup restore corruption | Low | Data loss | Stage/validate, rollback, checksum, explicit confirmation |
| User expects approval/payment tracking | Medium | Trust/semantics | Explicit labels and disclaimers; defer workflow |
| Large text breaks forms | Medium | Accessibility failure | Test 1.3/2.0; scrollable forms; no fixed heights for text |
| Timezone/date drift | Low | Wrong day totals | Store local ISO date text; never UTC-convert expense dates |
| Currency formatting differs between UI/PDF | Medium | Mismatch | One formatter, tests, PDF consumes preformatted strings |
| Double-save duplicates | Medium | Incorrect totals | Client ID per form + PK + idempotent repository |
| Refund race exceeds cap | Low | Negative net per expense | Transaction + trigger |
| Data loss on migration | Low | Severe | Schema snapshots, migration tests, backup/recovery screen |
| Dependency breakage/EOL (`sqlite3_flutter_libs`) | Medium | Build/runtime issues | Pin lockfile; test; track Drift native-assets migration |
| Play policy changes (target SDK, data safety) | Medium | Release delay | Verify current requirements before submission |

### 17.3 Assumptions

1. Single employee, single device, offline use; no login or sync.
2. INR only; Indian digit grouping; two decimals.
3. The employee may record expenses before completing their profile; export requires name/company.
4. Company advances are funds provided, not income; refunds are linked to expenses.
5. A tour can have zero advances and still be valid.
6. Expenses are dated within the tour travel dates; advances and refunds may fall outside.
7. Receipts are optional; missing receipts are allowed and disclosed.
8. Completed tours are read-only until explicitly reopened.
9. Backup files are unencrypted in v1.0 and may contain sensitive data.
10. The app does not enforce company policy, approval, or reimbursement.
11. The reference design tokens supplied in the brief are authoritative until the screenshot is available.
12. The user will provide a release keystore/passwords if a signed release build is required; otherwise only a debug APK is delivered.
13. Package versions pinned in section 5.4 are the planned baseline; `pubspec.lock` after `pub get` is the build truth.
14. A physical device is preferable for camera/SAF/share testing; an emulator alone cannot prove all OEM behaviour.

### 17.4 Open questions for the user

These do not block the plan, but answers affect implementation details:

1. **Reference image:** Can you provide `14915.jpg`? Without it, the UI will follow the supplied tokens but cannot be pixel-matched.
2. **Signed release:** Do you want a release-signed APK/AAB, or is a debug APK sufficient? If signed, provide keystore details securely (never in chat if avoidable).
3. **Tour dates vs expense dates:** Should expenses be strictly limited to the travel date range, or allow late entries outside it? This plan restricts expenses to the tour range and allows advances/refunds outside.
4. **Refund semantics:** Is a refund always linked to a specific expense, or can it be a general company refund? This plan links every refund to an expense to preserve category reconciliation.
5. **Receipt limit:** Is 5 images per expense acceptable, or do you need more?
6. **Report branding:** Do you have a company logo and exact legal name/address for the PDF header, or should it use the profile entered in the app?
7. **Language:** Is English-only acceptable for v1.0, with Devanagari font support for names? Full Hindi/Marathi UI is deferred.
8. **Daily budget:** Is the optional planning-only daily cap needed in v1.0, or can it wait for v1.1?
9. **Backup encryption:** Is an unencrypted local ZIP acceptable for v1.0? If receipts contain sensitive data, encryption may need to move earlier.
10. **Distribution:** Direct APK, Play Store, or both? This affects signing, versioning, and store assets.

### 17.5 Deliberate deferrals

| Feature | Why deferred |
|---|---|
| Cloud sync/multi-device | Needs backend, auth, conflict resolution, privacy review |
| Multi-employee/teams | Changes data model and permissions substantially |
| Approval/reimbursement workflow | Requires company process and server state; would complicate honest labels |
| OCR/AI receipt extraction | Adds model size, privacy risk, error handling; not needed for manual entry |
| Multi-currency | Requires exchange rates and reporting rules; out of scope |
| Custom categories | Migration, icons, report ordering; "Other" covers v1.0 |
| Editable quick-add presets | Fixed 12-tile grid covers common cases; v1.1 |
| Mileage/rate calculator | Useful but not required; v1.1 |
| Biometric lock/encrypted backup | Security hardening; v1.2 |
| Dark theme | No approved reference; a broken dark mode is worse than none |
| Full Hindi/Marathi UI | Requires translation/QA; font support is included now |
| Home-screen widgets | Platform-specific work; not required |

### 17.6 Go/no-go criteria before coding

- [ ] Environment ready (Flutter, API 36, NDK, device).
- [ ] Plan reviewed; scope confirmed.
- [ ] Reference image provided or visual matching waived.
- [ ] Signed-release expectation clarified.
- [ ] Acceptance fixture agreed.
- [ ] Data/privacy expectations for backups agreed.

If these are not met, coding can start on non-blocked parts (domain/money/ledger), but a final APK cannot be promised.

---

## 18. Appendices

### Appendix A — Requirement traceability matrix

| # | Requirement | Plan location | Verification |
|---|---|---|---|
| R1 | Flutter app | §4, §5.6, §10 | Build + install |
| R2 | Dashboard: exactly three KPIs, order Given → Remaining → Spent | §7.4.3 | Widget/golden; §13.7 |
| R3 | INR grouping + two decimals | §8.1, §8.2 | Unit tests; §13.2 |
| R4 | Negative remaining red + `Extra spent` | §7.4.3, §8.9 | Widget/golden; §13.7 |
| R5 | Multiple isolated tours | §9.3, §10.6 | DB/repo tests; §13.6 |
| R6 | Single employee profile | §9.3 | DB test/widget |
| R7 | Tour create/edit/select | §7.6 | Widget/integration |
| R8 | Initial + later advances | §7.7, §9.3 | Repo/widget tests |
| R9 | Refunds linked to expenses | §8.8, §9.3 | Unit/DB tests |
| R10 | Overspending allowed | §8.9 | Unit test |
| R11 | Zero advance | §8.10 | Unit/widget |
| R12 | Zero balance | §8.10 | Unit/label test |
| R13 | Integer paise only; no float money | §8.1, §8.2 | Unit + code review |
| R14 | One shared calculation layer | §8, §10.3 | Architecture review; no duplicate sums |
| R15 | Expense fields (date/time, category, amount, description, merchant, payment, bill, receipts, notes) | §7.5.4, §9.3 | Form tests |
| R16 | Conveyance fields (from/to, mode, vehicle/ticket) | §7.5.4, §9.3 | Form tests |
| R17 | 12 categories incl. defaults | §3.1, §9.4 | Enum/DB tests |
| R18 | Per-day quick add (meals, tea, water, drinks, travel, etc.) | §3.2, §7.4.5 | Widget/integration |
| R19 | Full manual add path | §3.2.1, §7.5.4 | Widget test |
| R20 | Receipts copied to durable storage | §9.8, §9.9 | Repo/file test |
| R21 | Missing receipts labelled honestly | §7.5.3, §11.13 | Widget/PDF test |
| R22 | Camera/photo denial doesn't block save | §12.3, §13.12 | Manual/widget |
| R23 | PDF A4 portrait | §11.3 | PDF golden |
| R24 | Repeated table headers | §11.14, §11.7 | Large-data PDF test |
| R25 | Page numbers | §11.15 | PDF test |
| R26 | ₹ glyph embedded | §11.4 | Glyph golden |
| R27 | Bundled fonts (offline) | §11.4, §5.4 | Asset check |
| R28 | Daily/period/full reports | §11.2 | PDF fixtures |
| R29 | Opening/closing balances | §8.6, §8.7, §11.2 | Unit/PDF tests |
| R30 | Advances in report | §11.9 | PDF test |
| R31 | Category summary | §8.12, §11.10 | PDF test |
| R32 | Settlement labels | §11.11 | String/PDF test |
| R33 | Declaration/signature | §11.12 | PDF review |
| R34 | Optional receipt appendix | §11.13 | PDF test |
| R35 | Preview/save/share | §11.19, §7.9 | Integration/manual |
| R36 | Consistent snapshot | §10.9, §11.17 | Repo/report test |
| R37 | Generation off UI thread | §11.17 | Performance/manual |
| R38 | Backup/restore with schema + validation + confirmation | §9.10, §7.12 | Integration |
| R39 | Fixture totals | §8.11 | Unit + PDF |
| R40 | Source + debug APK + docs + screenshots + sample PDFs | §15 | Handoff audit |
| R41 | Test summary + limitations | §13, §17 | Handoff audit |
| R42 | Release-signing instructions | §16.5 | Document review |
| R43 | Implementation plan MD | This document | Review |

### Appendix B — Stable codes

**Categories:** `breakfast`, `lunch`, `dinner`, `tea_snacks`, `water`, `drinks`, `local_conveyance`, `bus_train_flight`, `hotel`, `parking_toll`, `fuel`, `other`.

**Expense payment methods:** `cash`, `upi`, `card`, `other`; display Cash, UPI, Card, Other.

**Advance payment methods:** `cash`, `upi`, `card`, `bank_transfer`, `other`, or null.

**Tour status:** `active`, `completed`.

**Report scope:** `full`, `day`, `range`.

**Report status:** file available/missing; no approval state exists.

### Appendix C — Required label copy

Dashboard:

- `Given Amount`
- `Remaining Amount`
- `Spent Amount`
- `Company funds received`
- `Balance available`
- `Extra spent`
- `Net of refunds`
- `Full-tour totals for this tour`

Settlement:

- `Advance balance to return to company`
- `Excess expenses to claim from company`
- `No balance`

Disclaimers:

- `Calculated from recorded entries. Not an approval, payment, or reimbursement confirmation.`
- `This is a period statement. Full-tour settlement is shown only on the complete-tour report.`
- `No receipt attached`
- `File missing`

Buttons:

- `Quick Add`
- `Add Expense`
- `Add Advance`
- `Enter full details`
- `Generate report`
- `Save PDF`
- `Share PDF`
- `Reopen tour`

Do not use: `Approved`, `Reimbursed`, `Paid`, `Settled`, `Due from employee`, `Income`, `Wallet balance` (unless referring to a specific payment method), `Claim approved`.

### Appendix D — Glossary

| Term | Meaning |
|---|---|
| Given | Sum of company advances for the tour |
| Gross expenses | Sum of expense amounts before refunds |
| Refund | Money returned/reduced against a specific expense |
| Spent | Gross − refunds |
| Remaining | Given − spent; can be negative |
| Opening balance | Ledger position before the report period |
| Closing balance | Opening + period advances − period gross + period refunds |
| Settlement | Calculated amount to return or claim; not an approval |
| Snapshot | Immutable set of records/totals used to generate one report |
| Advance | Company funds provided to the employee for the tour |
| Net (day/category) | Gross − refunds for that day/category |

### Appendix E — Pre-implementation checklist

- [ ] Approve scope and deferrals.
- [ ] Provide `14915.jpg` or waive pixel matching.
- [ ] Confirm signed release requirement.
- [ ] Install Flutter 3.50.1 and verify `flutter doctor`.
- [ ] Install API 36, build-tools 36.0.0, NDK 28.2.13676358.
- [ ] Create/connect an API 36 device.
- [ ] Confirm category list (including Water, Drinks, Fuel).
- [ ] Confirm expense-date restriction.
- [ ] Confirm receipt limit (5).
- [ ] Confirm unencrypted backup acceptable for v1.0.
- [ ] Confirm company/employee details or plan to enter in-app.
- [ ] Agree fixture interpretation (Day 3 refund on the same day).
- [ ] Freeze dependency versions after first successful `pub get`.

### Appendix F — Document control

| Version | Date | Change |
|---|---|---|
| 1.0 draft | 03 Dec 2026 | Initial implementation plan; environment audit; financial rules; screen/PDF specification; QA and delivery plan |

**Author note:** This document is intentionally explicit about what is not built. The next action is environment setup and plan approval, followed by Phase 1. No APK or source code should be described as delivered until the artifacts in §15 exist and the tests in §13 pass.

