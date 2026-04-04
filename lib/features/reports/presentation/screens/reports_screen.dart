import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../shared/utils/formatters.dart';
import '../../../../shared/widgets/empty_state.dart';
import '../../../settings/domain/settings_provider.dart';
import '../../../deliveries/domain/delivery_provider.dart';
import '../../../customers/domain/customer_provider.dart';
import '../../../billing/domain/billing_provider.dart';

final _reportsProvider =
    FutureProvider.autoDispose<_ReportData>((ref) async {
  final vendor = ref.watch(currentVendorProvider);
  if (vendor == null) return _ReportData();

  final deliveryRepo = ref.read(deliveryRepositoryProvider);
  final billingRepo = ref.read(billingRepositoryProvider);
  final customerRepo = ref.read(customerRepositoryProvider);

  final now = DateTime.now();
  final months = List.generate(6, (i) {
    final m = DateTime(now.year, now.month - i);
    return AppFormatters.toDbMonth(m);
  });

  final customers = await customerRepo.getAllCustomers(vendor.id);
  final activeCount = customers.where((c) => c.isActive == 1).length;

  final monthData = <_MonthReport>[];
  for (final month in months) {
    final qty = await deliveryRepo.getMonthTotalQty(vendor.id, month);
    final bills = await billingRepo.getBillsForMonth(vendor.id, month);
    final billed = bills.fold<double>(0, (s, b) => s + b.amount);
    final collected =
        bills.fold<double>(0, (s, b) => s + b.paidAmount);
    monthData.add(_MonthReport(
        month: month, qty: qty, billed: billed, collected: collected));
  }

  final outstanding = await billingRepo.getTotalOutstanding(vendor.id);

  return _ReportData(
    monthReports: monthData,
    totalCustomers: customers.length,
    activeCustomers: activeCount,
    outstanding: outstanding,
  );
});

class _ReportData {
  final List<_MonthReport> monthReports;
  final int totalCustomers;
  final int activeCustomers;
  final double outstanding;

  _ReportData({
    this.monthReports = const [],
    this.totalCustomers = 0,
    this.activeCustomers = 0,
    this.outstanding = 0,
  });
}

class _MonthReport {
  final String month;
  final double qty;
  final double billed;
  final double collected;

  _MonthReport(
      {required this.month,
      required this.qty,
      required this.billed,
      required this.collected});

  double get outstanding => billed - collected;
}

class ReportsScreen extends ConsumerWidget {
  const ReportsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reportsAsync = ref.watch(_reportsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Reports'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => ref.invalidate(_reportsProvider),
          ),
        ],
      ),
      body: reportsAsync.when(
        loading: () =>
            const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (data) {
          if (data.totalCustomers == 0) {
            return const EmptyState(
              icon: Icons.bar_chart_outlined,
              title: 'No data yet',
              subtitle:
                  'Add customers and record deliveries to see reports.',
            );
          }

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // Overview cards
              Row(
                children: [
                  Expanded(
                    child: _StatBox(
                      label: 'Total Customers',
                      value: '${data.totalCustomers}',
                      icon: Icons.people,
                      color: const Color(0xFF1565C0),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _StatBox(
                      label: 'Active',
                      value: '${data.activeCustomers}',
                      icon: Icons.person,
                      color: const Color(0xFF2E7D32),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _StatBox(
                      label: 'Outstanding',
                      value: AppFormatters.formatCurrency(data.outstanding),
                      icon: Icons.warning,
                      color: const Color(0xFFC62828),
                      small: true,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),

              const Text('6-Month Summary',
                  style: TextStyle(
                      fontSize: 16, fontWeight: FontWeight.bold)),
              const SizedBox(height: 12),

              // Month-by-month table
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      // Header
                      Padding(
                        padding:
                            const EdgeInsets.only(bottom: 10),
                        child: Row(
                          children: [
                            const Expanded(
                              flex: 3,
                              child: Text('Month',
                                  style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: Colors.grey,
                                      fontSize: 12)),
                            ),
                            const Expanded(
                              flex: 2,
                              child: Text('Qty (L)',
                                  textAlign: TextAlign.right,
                                  style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: Colors.grey,
                                      fontSize: 12)),
                            ),
                            const Expanded(
                              flex: 2,
                              child: Text('Billed',
                                  textAlign: TextAlign.right,
                                  style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: Colors.grey,
                                      fontSize: 12)),
                            ),
                            const Expanded(
                              flex: 2,
                              child: Text('Collected',
                                  textAlign: TextAlign.right,
                                  style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: Colors.grey,
                                      fontSize: 12)),
                            ),
                          ],
                        ),
                      ),
                      const Divider(height: 1),
                      ...data.monthReports.map((r) => Padding(
                            padding:
                                const EdgeInsets.symmetric(vertical: 8),
                            child: Row(
                              children: [
                                Expanded(
                                  flex: 3,
                                  child: Text(
                                    AppFormatters.formatDisplayMonth2(
                                        r.month),
                                    style: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w500),
                                  ),
                                ),
                                Expanded(
                                  flex: 2,
                                  child: Text(
                                    r.qty.toStringAsFixed(1),
                                    textAlign: TextAlign.right,
                                    style: const TextStyle(fontSize: 12),
                                  ),
                                ),
                                Expanded(
                                  flex: 2,
                                  child: Text(
                                    'Rs.${r.billed.toStringAsFixed(0)}',
                                    textAlign: TextAlign.right,
                                    style: const TextStyle(fontSize: 12),
                                  ),
                                ),
                                Expanded(
                                  flex: 2,
                                  child: Text(
                                    'Rs.${r.collected.toStringAsFixed(0)}',
                                    textAlign: TextAlign.right,
                                    style: TextStyle(
                                        fontSize: 12,
                                        color: r.collected >= r.billed
                                            ? const Color(0xFF2E7D32)
                                            : const Color(0xFFC62828),
                                        fontWeight: FontWeight.w600),
                                  ),
                                ),
                              ],
                            ),
                          )),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _StatBox extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;
  final bool small;

  const _StatBox({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
    this.small = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.06),
              blurRadius: 6,
              offset: const Offset(0, 3))
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 22),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
                fontSize: small ? 12 : 18,
                fontWeight: FontWeight.bold,
                color: color),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          Text(label,
              style:
                  TextStyle(fontSize: 10, color: Colors.grey[600])),
        ],
      ),
    );
  }
}
