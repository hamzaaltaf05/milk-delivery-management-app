import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';
import '../../../app/database.dart';

const _uuid = Uuid();

class CustomerRepository {
  final AppDatabase _db;
  CustomerRepository(this._db);

  Stream<List<Customer>> watchAllCustomers(String vendorId) =>
      _db.customerDao.watchAllCustomers(vendorId);

  Stream<List<Customer>> watchActiveCustomers(String vendorId) =>
      _db.customerDao.watchActiveCustomers(vendorId);

  Future<List<Customer>> getAllCustomers(String vendorId) =>
      _db.customerDao.getAllCustomers(vendorId);

  Future<Customer?> getById(String id) =>
      _db.customerDao.getCustomerById(id);

  Future<void> addCustomer({
    required String vendorId,
    required String name,
    required String phone,
    String? address,
    required double rate,
    double defaultQty = 1.0,
    double startingBalance = 0.0,
    String? notes,
  }) async {
    final now = DateTime.now().toIso8601String();
    await _db.customerDao.insertCustomer(CustomersCompanion.insert(
      id: _uuid.v4(),
      vendorId: vendorId,
      name: name,
      phone: phone,
      address: Value(address),
      rate: rate,
      defaultQty: Value(defaultQty),
      balance: Value(startingBalance),
      notes: Value(notes),
      createdAt: now,
      updatedAt: now,
    ));
  }

  Future<void> updateCustomer({
    required String id,
    required String vendorId,
    required String name,
    required String phone,
    String? address,
    required double rate,
    double defaultQty = 1.0,
    String? notes,
    required String createdAt,
  }) async {
    final now = DateTime.now().toIso8601String();
    await _db.customerDao.updateCustomer(CustomersCompanion(
      id: Value(id),
      vendorId: Value(vendorId),
      name: Value(name),
      phone: Value(phone),
      address: Value(address),
      rate: Value(rate),
      defaultQty: Value(defaultQty),
      notes: Value(notes),
      updatedAt: Value(now),
      createdAt: Value(createdAt),
    ));
  }

  Future<void> setActive(String id, bool active, String createdAt) async {
    final now = DateTime.now().toIso8601String();
    await _db.customerDao.updateCustomer(CustomersCompanion(
      id: Value(id),
      isActive: Value(active ? 1 : 0),
      updatedAt: Value(now),
      createdAt: Value(createdAt),
    ));
  }
}
