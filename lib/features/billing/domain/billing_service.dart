import 'package:drift/drift.dart';
import '../../../app/database.dart';
import '../data/billing_repository.dart';

class BillingService {
  final BillingRepository _repo;
  BillingService(this._repo);

  /// Generates or updates a bill for a customer for the given month (YYYY-MM).
  Future<Bill> generateBill({
    required Customer customer,
    required String vendorId,
    required String month,
  }) async {
    // Step 1: Get all delivered quantities for the month
    final deliveries =
        await _repo.getDeliveriesForCustomerMonth(customer.id, month);
    final deliveredQty = deliveries
        .where((d) => d.status == 'delivered')
        .fold<double>(0.0, (sum, d) => sum + d.quantity);

    // Step 2: Calculate amount
    final amount = deliveredQty * customer.rate;

    // Step 3: Carry forward balance from previous month
    final prevBill =
        await _repo.getPreviousMonthBill(customer.id, month);
    final balanceBf = prevBill?.balanceCf ?? customer.balance;

    // Step 4: Grand total
    final grandTotal = amount + balanceBf;

    // Step 5: Total paid this month
    final paidAmount =
        await _repo.getTotalPaidForMonth(customer.id, month);

    // Step 6: Balance carried forward
    final balanceCf = grandTotal - paidAmount;

    // Check if bill exists
    final existing =
        await _repo.getBillForCustomerMonth(customer.id, month);
    final now = DateTime.now().toIso8601String();

    final bill = BillsCompanion.insert(
      id: existing?.id ?? _generateId(),
      customerId: customer.id,
      vendorId: vendorId,
      month: month,
      totalQty: deliveredQty,
      amount: amount,
      balanceBf: Value(balanceBf),
      grandTotal: grandTotal,
      paidAmount: Value(paidAmount),
      balanceCf: balanceCf,
      createdAt: existing?.createdAt ?? now,
    );

    await _repo.upsertBill(bill);

    return (await _repo.getBillForCustomerMonth(customer.id, month))!;
  }

  /// Regenerates bills for all customers for a given month.
  Future<void> generateBillsForMonth({
    required List<Customer> customers,
    required String vendorId,
    required String month,
  }) async {
    for (final customer in customers) {
      await generateBill(
          customer: customer, vendorId: vendorId, month: month);
    }
  }

  String _generateId() {
    return DateTime.now().millisecondsSinceEpoch.toString() +
        (1000 + (DateTime.now().microsecond % 9000)).toString();
  }

  String getBillStatus(Bill bill) {
    if (bill.balanceCf <= 0) return 'paid';
    if (bill.paidAmount > 0) return 'partial';
    return 'due';
  }
}
