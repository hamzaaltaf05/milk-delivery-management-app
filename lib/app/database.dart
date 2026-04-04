import 'dart:io';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;

part 'database.g.dart';

// ─────────────────────────────────────────────────────────────
// TABLES
// ─────────────────────────────────────────────────────────────

class Vendors extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get phone => text().nullable()();
  RealColumn get defaultRate => real().withDefault(const Constant(0.0))();
  RealColumn get defaultQty => real().withDefault(const Constant(1.0))();
  TextColumn get billFooter => text().nullable()();
  TextColumn get createdAt => text()();
  TextColumn get updatedAt => text()();

  @override
  Set<Column> get primaryKey => {id};
}

class Customers extends Table {
  TextColumn get id => text()();
  TextColumn get vendorId => text().references(Vendors, #id)();
  TextColumn get name => text()();
  TextColumn get phone => text()();
  TextColumn get address => text().nullable()();
  RealColumn get rate => real()();
  RealColumn get defaultQty => real().withDefault(const Constant(1.0))();
  RealColumn get balance => real().withDefault(const Constant(0.0))();
  TextColumn get notes => text().nullable()();
  IntColumn get isActive => integer().withDefault(const Constant(1))();
  TextColumn get createdAt => text()();
  TextColumn get updatedAt => text()();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('Delivery')
class Deliveries extends Table {
  TextColumn get id => text()();
  TextColumn get customerId => text().references(Customers, #id)();
  TextColumn get vendorId => text().references(Vendors, #id)();
  TextColumn get deliveryDate => text()();
  RealColumn get quantity => real().withDefault(const Constant(0.0))();
  TextColumn get status => text().withDefault(const Constant('delivered'))();
  RealColumn get rateAtDelivery => real()();
  TextColumn get notes => text().nullable()();
  TextColumn get createdAt => text()();
  TextColumn get updatedAt => text()();

  @override
  Set<Column> get primaryKey => {id};

  @override
  List<Set<Column>> get uniqueKeys => [
    {customerId, deliveryDate},
  ];
}

class Bills extends Table {
  TextColumn get id => text()();
  TextColumn get customerId => text().references(Customers, #id)();
  TextColumn get vendorId => text().references(Vendors, #id)();
  TextColumn get month => text()(); // YYYY-MM
  RealColumn get totalQty => real()();
  RealColumn get amount => real()();
  RealColumn get balanceBf => real().withDefault(const Constant(0.0))();
  RealColumn get grandTotal => real()();
  RealColumn get paidAmount => real().withDefault(const Constant(0.0))();
  RealColumn get balanceCf => real()();
  IntColumn get isShared => integer().withDefault(const Constant(0))();
  TextColumn get sharedAt => text().nullable()();
  TextColumn get createdAt => text()();

  @override
  Set<Column> get primaryKey => {id};

  @override
  List<Set<Column>> get uniqueKeys => [
    {customerId, month},
  ];
}

class Payments extends Table {
  TextColumn get id => text()();
  TextColumn get customerId => text().references(Customers, #id)();
  TextColumn get vendorId => text().references(Vendors, #id)();
  RealColumn get amount => real()();
  TextColumn get paymentDate => text()();
  TextColumn get method => text().withDefault(const Constant('cash'))();
  TextColumn get referenceNo => text().nullable()();
  TextColumn get notes => text().nullable()();
  TextColumn get monthApplied => text()();
  TextColumn get createdAt => text()();

  @override
  Set<Column> get primaryKey => {id};
}

// ─────────────────────────────────────────────────────────────
// DAOS
// ─────────────────────────────────────────────────────────────

@DriftAccessor(tables: [Customers, Vendors])
class CustomerDao extends DatabaseAccessor<AppDatabase>
    with _$CustomerDaoMixin {
  CustomerDao(super.db);

  Future<List<Customer>> getAllCustomers(String vendorId) =>
      (select(customers)
            ..where((c) => c.vendorId.equals(vendorId))
            ..orderBy([(c) => OrderingTerm(expression: c.name)]))
          .get();

  Stream<List<Customer>> watchAllCustomers(String vendorId) =>
      (select(customers)
            ..where((c) => c.vendorId.equals(vendorId))
            ..orderBy([(c) => OrderingTerm(expression: c.name)]))
          .watch();

  Stream<List<Customer>> watchActiveCustomers(String vendorId) =>
      (select(customers)
            ..where(
                (c) => c.vendorId.equals(vendorId) & c.isActive.equals(1))
            ..orderBy([(c) => OrderingTerm(expression: c.name)]))
          .watch();

  Future<Customer?> getCustomerById(String id) =>
      (select(customers)..where((c) => c.id.equals(id))).getSingleOrNull();

  Future<void> insertCustomer(CustomersCompanion customer) =>
      into(customers).insert(customer);

  Future<bool> updateCustomer(CustomersCompanion customer) =>
      update(customers).replace(customer);

  Future<void> updateBalance(String customerId, double newBalance) =>
      (update(customers)..where((c) => c.id.equals(customerId))).write(
        CustomersCompanion(balance: Value(newBalance)),
      );
}

@DriftAccessor(tables: [Deliveries])
class DeliveryDao extends DatabaseAccessor<AppDatabase>
    with _$DeliveryDaoMixin {
  DeliveryDao(super.db);

  Future<List<Delivery>> getDeliveriesForDate(
          String vendorId, String date) =>
      (select(deliveries)
            ..where((d) =>
                d.vendorId.equals(vendorId) & d.deliveryDate.equals(date)))
          .get();

  Stream<List<Delivery>> watchDeliveriesForDate(
          String vendorId, String date) =>
      (select(deliveries)
            ..where((d) =>
                d.vendorId.equals(vendorId) & d.deliveryDate.equals(date)))
          .watch();

  Future<List<Delivery>> getDeliveriesForCustomerMonth(
          String customerId, String month) =>
      (select(deliveries)
            ..where((d) =>
                d.customerId.equals(customerId) &
                d.deliveryDate.like('$month%'))
            ..orderBy(
                [(d) => OrderingTerm(expression: d.deliveryDate)]))
          .get();

  Future<Delivery?> getDeliveryForCustomerDate(
          String customerId, String date) =>
      (select(deliveries)
            ..where((d) =>
                d.customerId.equals(customerId) &
                d.deliveryDate.equals(date)))
          .getSingleOrNull();

  Future<void> upsertDelivery(DeliveriesCompanion delivery) =>
      into(deliveries).insertOnConflictUpdate(delivery);

  Future<int> getTodayDeliveryCount(String vendorId, String date) async {
    final rows = await (select(deliveries)
          ..where((d) =>
              d.vendorId.equals(vendorId) &
              d.deliveryDate.equals(date) &
              d.status.equals('delivered')))
        .get();
    return rows.length;
  }

  Future<double> getMonthTotalQty(String vendorId, String month) async {
    final rows = await (select(deliveries)
          ..where((d) =>
              d.vendorId.equals(vendorId) &
              d.deliveryDate.like('$month%') &
              d.status.equals('delivered')))
        .get();
    return rows.fold<double>(0.0, (sum, d) => sum + d.quantity);
  }

  Future<List<String>> getRecentDates(String vendorId, int limit) async {
    final rows = await (select(deliveries)
          ..where((d) => d.vendorId.equals(vendorId))
          ..orderBy([(d) => OrderingTerm(
                expression: d.deliveryDate,
                mode: OrderingMode.desc,
              )])
          ..limit(limit * 100))
        .get();
    final seen = <String>{};
    final result = <String>[];
    for (final r in rows) {
      if (seen.add(r.deliveryDate)) {
        result.add(r.deliveryDate);
        if (result.length >= limit) break;
      }
    }
    return result;
  }
}

@DriftAccessor(tables: [Bills])
class BillDao extends DatabaseAccessor<AppDatabase> with _$BillDaoMixin {
  BillDao(super.db);

  Future<Bill?> getBillForCustomerMonth(String customerId, String month) =>
      (select(bills)
            ..where((b) =>
                b.customerId.equals(customerId) & b.month.equals(month)))
          .getSingleOrNull();

  Future<List<Bill>> getBillsForMonth(String vendorId, String month) =>
      (select(bills)
            ..where(
                (b) => b.vendorId.equals(vendorId) & b.month.equals(month)))
          .get();

  Stream<List<Bill>> watchBillsForMonth(String vendorId, String month) =>
      (select(bills)
            ..where(
                (b) => b.vendorId.equals(vendorId) & b.month.equals(month)))
          .watch();

  Future<List<Bill>> getCustomerBills(String customerId) =>
      (select(bills)
            ..where((b) => b.customerId.equals(customerId))
            ..orderBy([(b) => OrderingTerm(
                  expression: b.month,
                  mode: OrderingMode.desc,
                )]))
          .get();

  Future<void> upsertBill(BillsCompanion bill) =>
      into(bills).insertOnConflictUpdate(bill);

  Future<double> getTotalOutstanding(String vendorId) async {
    final rows = await (select(bills)
          ..where((b) => b.vendorId.equals(vendorId)))
        .get();
    return rows.fold<double>(0.0, (sum, b) => sum + b.balanceCf);
  }
}

@DriftAccessor(tables: [Payments])
class PaymentDao extends DatabaseAccessor<AppDatabase>
    with _$PaymentDaoMixin {
  PaymentDao(super.db);

  Future<List<Payment>> getPaymentsForCustomerMonth(
          String customerId, String month) =>
      (select(payments)
            ..where((p) =>
                p.customerId.equals(customerId) &
                p.monthApplied.equals(month)))
          .get();

  Future<double> getTotalPaidForMonth(
      String customerId, String month) async {
    final rows = await (select(payments)
          ..where((p) =>
              p.customerId.equals(customerId) &
              p.monthApplied.equals(month)))
        .get();
    return rows.fold<double>(0.0, (sum, p) => sum + p.amount);
  }

  Future<void> insertPayment(PaymentsCompanion payment) =>
      into(payments).insert(payment);
}

// ─────────────────────────────────────────────────────────────
// APP DATABASE
// ─────────────────────────────────────────────────────────────

@DriftDatabase(
  tables: [Vendors, Customers, Deliveries, Bills, Payments],
  daos: [CustomerDao, DeliveryDao, BillDao, PaymentDao],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(_openConnection());
  AppDatabase.forTesting(QueryExecutor executor) : super(executor);

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (m) async => await m.createAll(),
      );

  // Vendor helpers (no separate DAO needed for single-vendor setup)
  Future<Vendor?> getFirstVendor() =>
      (select(vendors)..limit(1)).getSingleOrNull();

  Future<Vendor?> getVendorById(String id) =>
      (select(vendors)..where((v) => v.id.equals(id))).getSingleOrNull();

  Future<void> insertVendor(VendorsCompanion vendor) =>
      into(vendors).insert(vendor);

  Future<bool> updateVendor(VendorsCompanion vendor) =>
      update(vendors).replace(vendor);
}

LazyDatabase _openConnection() {
  return LazyDatabase(() async {
    final dbFolder = await getApplicationDocumentsDirectory();
    final file = File(p.join(dbFolder.path, 'milk_delivery.db'));
    return NativeDatabase.createInBackground(file);
  });
}
