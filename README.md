# Milk Delivery Management App

A production-ready Flutter app for managing milk deliveries, billing, and customers — fully offline, built with Clean Architecture.

## Features

- **Daily Entry** — Enter deliveries for all customers in under 2 minutes
- **Customer Management** — Add, edit, deactivate customers with balance tracking
- **Monthly Billing** — Auto-calculate bills with carried-forward balances
- **Bill Sharing** — Share formatted bills via WhatsApp using share_plus
- **Reports** — 6-month summary with collected vs outstanding breakdown
- **Offline-First** — 100% local SQLite storage, no internet required

## Tech Stack

| Package | Version | Purpose |
|---------|---------|---------|
| flutter_riverpod | ^2.5.1 | State management |
| drift | ^2.18.0 | SQLite ORM |
| go_router | ^14.2.7 | Navigation |
| share_plus | ^9.0.0 | Bill sharing |
| shared_preferences | ^2.3.2 | Settings |
| uuid | ^4.4.2 | Primary keys |
| intl | ^0.19.0 | Date/number formatting |

## Project Structure

```
lib/
├── main.dart
├── app/
│   ├── database.dart        # drift schema + all DAOs
│   ├── router.dart          # go_router config
│   └── theme.dart           # Material 3 theme
├── features/
│   ├── customers/
│   │   ├── data/            # CustomerRepository
│   │   ├── domain/          # CustomerProvider, state
│   │   └── presentation/    # CustomerListScreen, AddEditCustomerScreen
│   ├── deliveries/
│   │   ├── data/            # DeliveryRepository
│   │   ├── domain/          # DailyEntryProvider, state
│   │   └── presentation/    # DailyEntryScreen, DeliveryRow
│   ├── billing/
│   │   ├── data/            # BillingRepository
│   │   ├── domain/          # BillingService, BillingProvider
│   │   └── presentation/    # MonthlyBillScreen, BillDetailScreen
│   ├── dashboard/
│   │   └── presentation/    # DashboardScreen
│   ├── reports/
│   │   └── presentation/    # ReportsScreen
│   └── settings/
│       ├── domain/          # SettingsProvider, DatabaseProvider
│       └── presentation/    # SettingsScreen
└── shared/
    ├── widgets/             # SummaryCard, EmptyState, ConfirmDialog, StatusBadge
    ├── services/            # ShareService
    └── utils/               # Formatters, Validators
```

## Setup Instructions

### Prerequisites
- Flutter SDK (>=3.0.0)
- Android Studio / VS Code
- Git

### 1. Clone the repo
```bash
git clone https://github.com/hamzaaltaf05/milk-delivery-management-app.git
cd milk-delivery-management-app
```

### 2. Install dependencies
```bash
flutter pub get
```

### 3. Generate drift code
```bash
dart run build_runner build --delete-conflicting-outputs
```

> **Important:** This step is required. drift uses code generation for type-safe SQL queries. The generated `database.g.dart` file is not committed to the repo.

### 4. Run the app
```bash
flutter run
```

## First Launch

On first launch, the app automatically:
1. Creates a default vendor "My Dairy" with rate Rs. 80/L
2. Stores the vendor ID in `shared_preferences`

Go to **Settings** to update your business name, phone, and rates.

## Database Schema

5 SQLite tables managed by drift:

- **vendors** — Business/vendor info (single row for MVP)
- **customers** — Customer list with rate and balance
- **deliveries** — Daily delivery records (unique per customer per date)
- **bills** — Monthly bills with balance carry-forward
- **payments** — Payment records with method tracking

## Bill Calculation Logic

```
total_qty   = SUM(delivered quantities for month)
amount      = total_qty × customer.rate
balance_bf  = previous_month.balance_cf (or customer.starting_balance)
grand_total = amount + balance_bf
balance_cf  = grand_total - paid_amount
```

## Building for Android

```bash
flutter build apk --release
```

The APK will be at `build/app/outputs/flutter-apk/app-release.apk`

## Contributing

1. Fork the repo
2. Create feature branch: `git checkout -b feature/my-feature`
3. Commit: `git commit -m 'Add my feature'`
4. Push: `git push origin feature/my-feature`
5. Open a Pull Request

## License

MIT License — free to use and modify.
