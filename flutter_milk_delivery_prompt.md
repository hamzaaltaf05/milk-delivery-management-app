# Flutter App Development Prompt
## Milk Delivery Management App

> Use this prompt with any capable coding AI (Claude, Cursor, Copilot, etc.) to generate a complete, production-ready Flutter application based on the full product documentation.

---

## TECH STACK (NON-NEGOTIABLE)

| Layer | Package | Version |
|-------|---------|---------|
| Framework | Flutter (Dart) | Latest stable |
| State Management | Riverpod 2.x | `@riverpod` annotations |
| Local Database | drift (SQLite) | Full migrations support |
| Navigation | go_router | Declarative, named routes |
| PDF Generation | pdf + printing | On-device, no server |
| Share | share_plus | OS-level share intent |
| Settings | shared_preferences | Vendor config |
| UUID | uuid | v4 for all primary keys |

---

## ARCHITECTURE

Follow strict **Clean Architecture** with 3 layers per feature module:

```
lib/
├── main.dart
├── app/
│   ├── router.dart          # go_router config
│   ├── database.dart        # drift AppDatabase
│   └── theme.dart           # ThemeData
├── features/
│   ├── customers/
│   │   ├── presentation/    # screens, widgets
│   │   ├── domain/          # providers, models
│   │   └── data/            # repositories, DAOs
│   ├── deliveries/
│   │   ├── presentation/
│   │   ├── domain/
│   │   └── data/
│   ├── billing/
│   │   ├── presentation/
│   │   ├── domain/
│   │   └── data/
│   ├── reports/
│   └── settings/
└── shared/
    ├── widgets/             # reusable components
    ├── services/            # ShareService, PDFService
    └── utils/               # formatters, validators, constants
```

---

## DATABASE SCHEMA

Create a **drift AppDatabase** with these 5 tables:

### Table 1: `vendors`
```sql
CREATE TABLE vendors (
  id           TEXT PRIMARY KEY NOT NULL,
  name         TEXT NOT NULL,
  phone        TEXT UNIQUE,
  default_rate REAL NOT NULL DEFAULT 0,
  default_qty  REAL NOT NULL DEFAULT 1.0,
  bill_footer  TEXT,
  created_at   TEXT NOT NULL,
  updated_at   TEXT NOT NULL
);
```

### Table 2: `customers`
```sql
CREATE TABLE customers (
  id          TEXT PRIMARY KEY NOT NULL,
  vendor_id   TEXT NOT NULL REFERENCES vendors(id),
  name        TEXT NOT NULL,
  phone       TEXT NOT NULL,
  address     TEXT,
  rate        REAL NOT NULL,
  default_qty REAL NOT NULL DEFAULT 1.0,
  balance     REAL NOT NULL DEFAULT 0,
  notes       TEXT,
  is_active   INTEGER NOT NULL DEFAULT 1,
  created_at  TEXT NOT NULL,
  updated_at  TEXT NOT NULL
);
CREATE INDEX idx_customers_vendor ON customers(vendor_id);
```

### Table 3: `deliveries`
```sql
CREATE TABLE deliveries (
  id               TEXT PRIMARY KEY NOT NULL,
  customer_id      TEXT NOT NULL REFERENCES customers(id),
  vendor_id        TEXT NOT NULL REFERENCES vendors(id),
  delivery_date    TEXT NOT NULL,
  quantity         REAL NOT NULL DEFAULT 0,
  status           TEXT NOT NULL DEFAULT 'delivered',
  rate_at_delivery REAL NOT NULL,
  notes            TEXT,
  created_at       TEXT NOT NULL,
  updated_at       TEXT NOT NULL,
  UNIQUE(customer_id, delivery_date)
);
CREATE INDEX idx_deliveries_date ON deliveries(delivery_date, customer_id);
```

### Table 4: `bills`
```sql
CREATE TABLE bills (
  id           TEXT PRIMARY KEY NOT NULL,
  customer_id  TEXT NOT NULL REFERENCES customers(id),
  vendor_id    TEXT NOT NULL REFERENCES vendors(id),
  month        TEXT NOT NULL,
  total_qty    REAL NOT NULL,
  amount       REAL NOT NULL,
  balance_bf   REAL NOT NULL DEFAULT 0,
  grand_total  REAL NOT NULL,
  paid_amount  REAL NOT NULL DEFAULT 0,
  balance_cf   REAL NOT NULL,
  is_shared    INTEGER NOT NULL DEFAULT 0,
  shared_at    TEXT,
  created_at   TEXT NOT NULL,
  UNIQUE(customer_id, month)
);
```

### Table 5: `payments`
```sql
CREATE TABLE payments (
  id            TEXT PRIMARY KEY NOT NULL,
  customer_id   TEXT NOT NULL REFERENCES customers(id),
  vendor_id     TEXT NOT NULL REFERENCES vendors(id),
  amount        REAL NOT NULL,
  payment_date  TEXT NOT NULL,
  method        TEXT NOT NULL DEFAULT 'cash',
  reference_no  TEXT,
  notes         TEXT,
  month_applied TEXT NOT NULL,
  created_at    TEXT NOT NULL
);
```

---

## SCREENS TO BUILD

### 1. `DashboardScreen` (Home)
- Summary cards: today's delivery count, month total qty, total outstanding balance
- **"Enter Today's Deliveries"** CTA button — large, prominent, 60dp height
- Recent delivery sessions list (last 5 entries)
- Bottom navigation: **Home | Customers | Reports | Settings**
- Empty state if no customers added yet → "Add First Customer" CTA

### 2. `CustomerListScreen`
- Search bar (filters by name or phone in real time)
- Filter chips: **All | Active | Inactive**
- Customer cards: initials avatar, name, phone, rate (Rs/L), balance badge (red if > 0)
- FAB (`+`) to add new customer
- Long press → context menu: Edit / Deactivate / View History
- Swipe left → quick deactivate with confirmation

### 3. `AddEditCustomerScreen`
- Fields: `name*`, `phone*`, `address`, `rate*` (defaults to vendor default), `default_qty`, `starting_balance`, `notes`
- Inline validation: required fields, 10–11 digit phone format
- Save button disabled until required fields are valid
- Warning if editing rate on a customer with existing deliveries

### 4. `DailyEntryScreen` ← **MOST CRITICAL SCREEN**
- Date selector with `<` prev / next `>` arrows (defaults to today)
- Live **total quantity** display at top (updates as vendor types)
- **"Mark All Delivered"** button — fills all empty rows with each customer's `default_qty`
- Virtualized customer list (`ListView.builder`) — supports 100+ customers
- Each row: initials avatar | customer name | quantity `TextField` (numeric) | No Milk toggle
- Quantity fields **pre-filled** with `customer.default_qty`
- **No Milk toggle**: grays out row, sets `qty = 0`, status = `no_milk`
- Progress indicator: `"X of Y customers entered"`
- Fixed **Save All** button at bottom
- Warning on Save if any customers have neither a quantity nor No Milk marked
- Banner shown when editing a past date

> **Performance target: complete entry for 50 customers in under 2 minutes**

### 5. `MonthlyBillScreen`
- Month/year picker (defaults to current month)
- Summary cards: total qty, total billed, total collected, total outstanding
- Customer bill list with payment status badges (Paid / Partial / Due)
- Tap customer → `BillDetailScreen`
- "Share All Bills" action button

### 6. `BillDetailScreen`
- Customer name and phone header
- Daily delivery breakdown table: **Date | Qty | Status**
- Bill calculation box:
  ```
  Total Quantity:    XX.X L
  Rate:              Rs. XX/L
  Amount:            Rs. XXXX
  Previous Balance:  Rs. XXXX
  Payments:          Rs. XXXX
  ─────────────────────────
  Grand Total Due:   Rs. XXXX
  ```
- **"Share on WhatsApp"** button — triggers OS share intent with formatted bill text
- **"Record Payment"** button → opens `PaymentFormSheet` (bottom sheet)

### 7. `SettingsScreen`
- Vendor name (used on all bills)
- Default milk rate (Rs per litre)
- Default daily quantity (pre-fill for new customers)
- Bill footer text (contact info, bank details, etc.)
- Export data as CSV
- App version info

---

## BILLING CALCULATION LOGIC

Implement as `BillingService` in `features/billing/domain/`:

```dart
// Step 1: Aggregate deliveries for the month
bill.total_qty = SUM(delivery.quantity)
  WHERE delivery_date LIKE 'YYYY-MM-%'
  AND customer_id = target_customer
  AND status = 'delivered';

// Step 2: Calculate amount
bill.amount = bill.total_qty * customer.rate;

// Step 3: Carry forward balance
bill.balance_bf = previousMonth.balance_cf ?? customer.balance;

// Step 4: Grand total
bill.grand_total = bill.amount + bill.balance_bf;

// Step 5: Balance carried forward
bill.balance_cf = bill.grand_total - bill.paid_amount;
```

> **Important:** `rate_at_delivery` is snapshotted at the time of each delivery entry so historical bills remain accurate even if the rate changes later.

---

## WHATSAPP BILL SHARING

Generate this exact text format and trigger via `share_plus`:

```
*Milk Bill - [Month YYYY]*
Customer: [Customer Name]
─────────────────────────
Total Quantity:    [X.X] L
Rate:              Rs. [Y]/L
Amount:            Rs. [Z]
Previous Balance:  Rs. [B]
Payments Received: Rs. [P]
*Grand Total Due:  Rs. [G]*
─────────────────────────
[Vendor Name]
[Vendor Phone]
[Bill Footer Text]
```

---

## KEY UX REQUIREMENTS

1. **Pre-fill quantities** — Daily entry screen must pre-fill from `customer.default_qty`
2. **Auto-open numpad** — Numeric keyboard opens automatically on quantity field tap; pre-selects existing value
3. **Bulk action** — "Mark All Delivered" fills all blank entries in a single tap
4. **Confirmation dialogs** — All destructive actions (delete, deactivate) require confirmation
5. **Empty states** — Every list screen has an empty state widget with an actionable CTA
6. **Touch targets** — Minimum 48dp for all interactive elements (WCAG AA)
7. **Offline-first** — Zero internet dependency for any MVP feature; all data stored locally in SQLite
8. **Editing past entries** — Past delivery dates can be edited; changes reflect in billing automatically

---

## REUSABLE WIDGETS

Build these in `lib/shared/widgets/`:

```dart
// Customer list item
CustomerCard({
  required Customer customer,
  required VoidCallback onTap,
  required VoidCallback onLongPress,
})

// Daily entry list row
DeliveryRow({
  required Customer customer,
  required double quantity,
  required bool isNoMilk,
  required ValueChanged<double> onQuantityChanged,
  required VoidCallback onNoMilkToggle,
})

// Dashboard stat card
SummaryCard({
  required String label,
  required String value,
  required Color color,
  required IconData icon,
  VoidCallback? onTap,
})

// List empty state
EmptyState({
  required IconData icon,
  required String title,
  required String subtitle,
  String? ctaText,
  VoidCallback? onCtaTap,
})

// Generic confirm dialog
ConfirmDialog({
  required String title,
  required String message,
  required VoidCallback onConfirm,
})

// Delivery / balance status indicator
StatusBadge({
  required String status,   // 'paid' | 'due' | 'partial' | 'no_milk'
  String? value,
})
```

---

## `pubspec.yaml` DEPENDENCIES

```yaml
dependencies:
  flutter:
    sdk: flutter
  
  # State management
  flutter_riverpod: ^2.5.1
  riverpod_annotation: ^2.3.5

  # Database
  drift: ^2.18.0
  sqlite3_flutter_libs: ^0.5.0
  path_provider: ^2.1.3
  path: ^1.9.0

  # Navigation
  go_router: ^14.2.7

  # PDF & Sharing
  pdf: ^3.11.1
  printing: ^5.13.1
  share_plus: ^9.0.0

  # Storage
  shared_preferences: ^2.3.2

  # Utilities
  uuid: ^4.4.2
  intl: ^0.19.0

dev_dependencies:
  flutter_test:
    sdk: flutter
  build_runner: ^2.4.11
  drift_dev: ^2.18.0
  riverpod_generator: ^2.4.3
  flutter_lints: ^4.0.0
```

---

## WHAT TO GENERATE (in order)

1. `pubspec.yaml` — all dependencies as listed above
2. `lib/app/database.dart` — full drift schema, all 5 tables, all DAOs
3. `lib/app/router.dart` — go_router with all named routes
4. `lib/app/theme.dart` — MaterialTheme with primary blue color scheme
5. `lib/main.dart` — ProviderScope, theme setup, router binding
6. **Feature: customers** — model, DAO, repository, provider, all screens
7. **Feature: deliveries** — model, DAO, repository, provider, DailyEntryScreen
8. **Feature: billing** — BillingService, model, DAO, repository, provider, bill screens
9. **Feature: reports** — summary provider, ReportsScreen
10. **Feature: settings** — SettingsScreen, vendor provider
11. `lib/shared/` — all reusable widgets, ShareService, PDFService
12. `README.md` — setup instructions, how to run, folder structure

> **Instruction:** Generate each file completely with no placeholder `TODO` comments. Start from `pubspec.yaml` and work through the list in order.

---

## REFERENCE

This prompt is based on the full product documentation for the **Milk Delivery Management App**, which includes:

- Business Requirements Document (BRD)
- Product Requirements Document (PRD)
- UX/UI Design Document
- C4 Architecture Document (4 levels)

For the complete specification including user personas, wireframes, deployment architecture, and risk register, refer to: `Milk_Delivery_App_Documentation.docx`
