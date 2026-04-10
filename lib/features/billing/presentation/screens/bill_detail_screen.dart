import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../app/database.dart';
import '../../../../shared/utils/formatters.dart';
import '../../../../shared/widgets/confirm_dialog.dart';
import '../../../../shared/widgets/status_badge.dart';
import '../../../../shared/services/share_service.dart';
import '../../../settings/domain/settings_provider.dart';
import '../../domain/billing_provider.dart';
import '../../domain/billing_service.dart';
import '../widgets/payment_form_sheet.dart';

class BillDetailScreen extends ConsumerWidget {
  final String customerId;
  final String month;

  const BillDetailScreen(
      {super.key, required this.customerId, required this.month});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final params = (customerId: customerId, month: month);
    final detailAsync = ref.watch(billDetailProvider(params));
    final vendor = ref.watch(currentVendorProvider);
    final billingService = ref.read(billingServiceProvider);

    return Scaffold(
      appBar: AppBar(
        title: detailAsync.when(
          data: (d) => Text(d.customerName ?? 'Bill Details'),
          loading: () => const Text('Bill Details'),
          error: (_, __) => const Text('Error'),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => ref.invalidate(billDetailProvider(params)),
            tooltip: 'Refresh',
          ),
        ],
      ),
      body: detailAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (detail) {
          if (detail.bill == null) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.receipt_long_outlined,
                      size: 64, color: Colors.grey),
                  const SizedBox(height: 16),
                  const Text('No bill generated yet'),
                  const SizedBox(height: 8),
                  ElevatedButton(
                    onPressed: () async {
                      final notifier =
                          ref.read(monthlyBillProvider.notifier);
                      await notifier.generateAllBills();
                      ref.invalidate(billDetailProvider(params));
                    },
                    child: const Text('Generate Bill'),
                  ),
                ],
              ),
            );
          }

          final bill = detail.bill!;
          final status = billingService.getBillStatus(bill);

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // Header
              _HeaderCard(bill: bill, month: month, status: status),
              const SizedBox(height: 16),

              // Delivery breakdown
              _DeliveryBreakdown(deliveries: detail.deliveries),
              const SizedBox(height: 16),

              // Bill calculation box
              _BillCalculationBox(bill: bill),
              const SizedBox(height: 24),

              // Action buttons
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: vendor == null
                          ? null
                          : () async {
                              // We need a Customer object – fetch from context
                              // For now build a minimal one from stored values
                                await ShareService.shareBill(
                                  bill: bill,
                                  customer: Customer(
                                    id: customerId,
                                    vendorId: vendor.id,
                                    name: detail.customerName ?? 'Customer',
                                    phone: '',
                                    address: null,
                                    rate: bill.amount /
                                        (bill.totalQty == 0 ? 1 : bill.totalQty),
                                    defaultQty: 1,
                                    balance: 0,
                                    notes: null,
                                    isActive: 1,
                                    createdAt: '',
                                    updatedAt: '',
                                  ),
                                  vendor: vendor,
                                );
                            },
                      icon: const Icon(Icons.share),
                      label: const Text('Share Bill'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () {
                        showModalBottomSheet(
                          context: context,
                          isScrollControlled: true,
                          shape: const RoundedRectangleBorder(
                            borderRadius: BorderRadius.vertical(
                                top: Radius.circular(20)),
                          ),
                          builder: (_) => PaymentFormSheet(
                            customerId: customerId,
                            month: month,
                            outstanding: bill.balanceCf,
                            onSaved: () {
                              ref.invalidate(billDetailProvider(params));
                              ref.invalidate(monthlyBillProvider);
                            },
                          ),
                        );
                      },
                      icon: const Icon(Icons.payment),
                      label: const Text('Record Payment'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
            ],
          );
        },
      ),
    );
  }
}

class _HeaderCard extends StatelessWidget {
  final Bill bill;
  final String month;
  final String status;
  const _HeaderCard(
      {required this.bill, required this.month, required this.status});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  AppFormatters.formatDisplayMonth2(month),
                  style: const TextStyle(
                      fontSize: 18, fontWeight: FontWeight.bold),
                ),
                StatusBadge(status: status),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              'Bill generated for this month',
              style: TextStyle(color: Colors.grey[600], fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }
}

class _DeliveryBreakdown extends StatelessWidget {
  final List<Delivery> deliveries;
  const _DeliveryBreakdown({required this.deliveries});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Daily Deliveries',
                style:
                    TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
            const SizedBox(height: 12),
            if (deliveries.isEmpty)
              const Text('No deliveries recorded for this month.',
                  style: TextStyle(color: Colors.grey)),
            ...deliveries.map((d) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 90,
                        child: Text(
                          AppFormatters.formatDisplayDate2(d.deliveryDate),
                          style: TextStyle(
                              fontSize: 12, color: Colors.grey[700]),
                        ),
                      ),
                      Expanded(
                        child: Text(
                          d.status == 'no_milk'
                              ? '—'
                              : '${d.quantity.toStringAsFixed(1)} L',
                          style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w500),
                        ),
                      ),
                      StatusBadge(status: d.status),
                    ],
                  ),
                )),
          ],
        ),
      ),
    );
  }
}

class _BillCalculationBox extends StatelessWidget {
  final Bill bill;
  const _BillCalculationBox({required this.bill});

  @override
  Widget build(BuildContext context) {
    final rate = bill.totalQty == 0
        ? 0.0
        : bill.amount / bill.totalQty;
    return Card(
      color: const Color(0xFFFFF9EE),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Bill Summary',
                style:
                    TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
            const Divider(height: 20),
            _BillRow('Total Quantity',
                AppFormatters.formatQty(bill.totalQty)),
            _BillRow('Rate', 'Rs ${rate.toStringAsFixed(2)}/L'),
            _BillRow(
                'Amount', AppFormatters.formatCurrency(bill.amount)),
            _BillRow('Previous Balance',
                AppFormatters.formatCurrency(bill.balanceBf)),
            _BillRow('Payments Received',
                '- ${AppFormatters.formatCurrency(bill.paidAmount)}'),
            const Divider(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Grand Total Due',
                    style: TextStyle(
                        fontWeight: FontWeight.bold, fontSize: 15)),
                Text(
                  AppFormatters.formatCurrency(bill.balanceCf),
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 17,
                    color: bill.balanceCf > 0
                        ? const Color(0xFFC62828)
                        : const Color(0xFF2E7D32),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _BillRow extends StatelessWidget {
  final String label;
  final String value;
  const _BillRow(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label,
              style: TextStyle(color: Colors.grey[700], fontSize: 13)),
          Text(value,
              style: const TextStyle(
                  fontSize: 13, fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }
}
