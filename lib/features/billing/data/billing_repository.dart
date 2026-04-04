import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';
import '../../../app/database.dart';

const _uuid = Uuid();

class BillingRepository {
  final AppDatabase _db;
  BillingRepository(this._db);

  Future<Bill?> getBillForCustomerMonth(
          String customerId, String month) =>
      _db.billDao.getBillForCustomerMonth(customerId, month);

  Future<List<Bill>> getBillsForMonth(String vendorId, String month) =>
      _db.billDao.getBillsForMonth(vendorId, month);

  Stream<List<Bill>> watchBillsForMonth(String vendorId, String month) =>
      _db.billDao.watchBillsForMonth(vendorId, month);

  Future<List<Bill>> getCustomerBills(String customerId) =>
      _db.billDao.getCustomerBills(customerId);

  Future<double> getTotalOutstanding(String vendorId) =>
      _db.billDao.getTotalOutstanding(vendorId);

  Future<List<Delivery>> getDeliveriesForCustomerMonth(
          String customerId, String month) =>
      _db.deliveryDao.getDeliveriesForCustomerMonth(customerId, month);

  Future<List<Payment>> getPaymentsForCustomerMonth(
          String customerId, String month) =>
      _db.paymentDao.getPaymentsForCustomerMonth(customerId, month);

  Future<double> getTotalPaidForMonth(
          String customerId, String month) =>
      _db.paymentDao.getTotalPaidForMonth(customerId, month);

  Future<void> upsertBill(BillsCompanion bill) =>
      _db.billDao.upsertBill(bill);

  Future<void> recordPayment({
    required String customerId,
    required String vendorId,
    required double amount,
    required String paymentDate,
    required String method,
    String? referenceNo,
    String? notes,
    required String monthApplied,
  }) async {
    final now = DateTime.now().toIso8601String();
    await _db.paymentDao.insertPayment(PaymentsCompanion.insert(
      id: _uuid.v4(),
      customerId: customerId,
      vendorId: vendorId,
      amount: amount,
      paymentDate: paymentDate,
      method: Value(method),
      referenceNo: Value(referenceNo),
      notes: Value(notes),
      monthApplied: monthApplied,
      createdAt: now,
    ));
  }

  Future<Bill?> getPreviousMonthBill(
      String customerId, String currentMonth) async {
    final bills = await _db.billDao.getCustomerBills(customerId);
    final sorted = bills
        .where((b) => b.month.compareTo(currentMonth) < 0)
        .toList()
      ..sort((a, b) => b.month.compareTo(a.month));
    return sorted.isEmpty ? null : sorted.first;
  }
}
