import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';
import '../../../app/database.dart';

const _uuid = Uuid();

class DeliveryRepository {
  final AppDatabase _db;
  DeliveryRepository(this._db);

  Future<List<Delivery>> getDeliveriesForDate(
          String vendorId, String date) =>
      _db.deliveryDao.getDeliveriesForDate(vendorId, date);

  Stream<List<Delivery>> watchDeliveriesForDate(
          String vendorId, String date) =>
      _db.deliveryDao.watchDeliveriesForDate(vendorId, date);

  Future<List<Delivery>> getDeliveriesForCustomerMonth(
          String customerId, String month) =>
      _db.deliveryDao.getDeliveriesForCustomerMonth(customerId, month);

  Future<void> saveDeliveries(
      List<DeliveriesCompanion> entries) async {
    for (final entry in entries) {
      await _db.deliveryDao.upsertDelivery(entry);
    }
  }

  Future<int> getTodayDeliveryCount(String vendorId, String date) =>
      _db.deliveryDao.getTodayDeliveryCount(vendorId, date);

  Future<double> getMonthTotalQty(String vendorId, String month) =>
      _db.deliveryDao.getMonthTotalQty(vendorId, month);

  Future<List<String>> getRecentDates(String vendorId, int limit) =>
      _db.deliveryDao.getRecentDates(vendorId, limit);

  DeliveriesCompanion makeEntry({
    String? existingId,
    required String customerId,
    required String vendorId,
    required String deliveryDate,
    required double quantity,
    required String status,
    required double rateAtDelivery,
    String? notes,
  }) {
    final now = DateTime.now().toIso8601String();
    return DeliveriesCompanion.insert(
      id: existingId ?? _uuid.v4(),
      customerId: customerId,
      vendorId: vendorId,
      deliveryDate: deliveryDate,
      quantity: Value(quantity),
      status: Value(status),
      rateAtDelivery: rateAtDelivery,
      notes: Value(notes),
      createdAt: now,
      updatedAt: now,
    );
  }
}
