import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../app/database.dart';
import '../../../../shared/utils/formatters.dart';
import '../../../../shared/widgets/empty_state.dart';
import '../../../../shared/widgets/status_badge.dart';
import '../../domain/billing_provider.dart';
import '../../domain/billing_service.dart';

class MonthlyBillScreen extends ConsumerWidget {
  const MonthlyBillScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(monthlyBillProvider);
    final notifier = ref.read(monthlyBillProvider.notifier);
    final billingService = ref.read(billingServiceProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Monthly Bills'),
        actions: [
          IconButton(
            icon: const Icon(Icons.calculate_outlined),
            tooltip: 'Generate Bills',
            onPressed: state.isGenerating
                ? null
                : () async {
                    await notifier.generateAllBills();
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Bills generated for all customers'),
                          backgroundColor: Colors.green,
                        ),
                      );
                    }
                  },
          ),
        ],
      ),
      body: Column(
        children: [
          // Month Picker
          _MonthPicker(
            selectedMonth: state.selectedMonth,
            onChanged: notifier.changeMonth,
          ),
          // Summary Cards
          if (state.bills.isNotEmpty)
            Padding(
              padding: const EdgeInsets.all(12),
              child: GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
                childAspectRatio: 2.2,
                children: [
                  _MiniStat(
                    label: 'Total Qty',
                    value: AppFormatters.formatQty(state.totalQty),
                    color: const Color(0xFF7F121B),
                    icon: Icons.water_drop,
                  ),
                  _MiniStat(
                    label: 'Total Billed',
                    value: AppFormatters.formatCurrency(state.totalBilled),
                    color: const Color(0xFFB08B57),
                    icon: Icons.receipt,
                  ),
                  _MiniStat(
                    label: 'Collected',
                    value: AppFormatters.formatCurrency(state.totalCollected),
                    color: const Color(0xFF38523D),
                    icon: Icons.check_circle,
                  ),
                  _MiniStat(
                    label: 'Outstanding',
                    value: AppFormatters.formatCurrency(state.totalOutstanding),
                    color: const Color(0xFF8C3332),
                    icon: Icons.warning,
                  ),
                ],
              ),
            ),
          // Bills List
          Expanded(
            child: state.isLoading
                ? const Center(child: CircularProgressIndicator())
                : state.bills.isEmpty
                    ? EmptyState(
                        icon: Icons.receipt_long_outlined,
                        title: 'No bills generated',
                        subtitle:
                            'Tap the calculate icon above to generate bills for ${AppFormatters.formatDisplayMonth2(state.selectedMonth)}',
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        itemCount: state.bills.length,
                        itemBuilder: (ctx, i) {
                          final bill = state.bills[i];
                          final status = billingService.getBillStatus(bill.bill);
                          return _BillTile(
                            billWithCustomer: bill,
                            status: status,
                            onTap: () => context.push(
                              '/billing/${bill.bill.customerId}',
                              extra: {
                                'month': state.selectedMonth,
                                'bill': bill.bill,
                              },
                            ),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }
}

class _MonthPicker extends StatelessWidget {
  final String selectedMonth;
  final ValueChanged<String> onChanged;
  const _MonthPicker({required this.selectedMonth, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final date = AppFormatters.parseDbMonth(selectedMonth);
    return Container(
      color: const Color(0xFF7F121B),
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          IconButton(
            icon: const Icon(Icons.chevron_left, color: Colors.white, size: 28),
            onPressed: () {
              final prev =
                  DateTime(date.year, date.month - 1);
              onChanged(AppFormatters.toDbMonth(prev));
            },
          ),
          Text(
            AppFormatters.formatDisplayMonth(date),
            style: const TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.bold),
          ),
          IconButton(
            icon: const Icon(Icons.chevron_right, color: Colors.white, size: 28),
            onPressed: () {
              final next = DateTime(date.year, date.month + 1);
              if (next.isBefore(DateTime.now())) {
                onChanged(AppFormatters.toDbMonth(next));
              }
            },
          ),
        ],
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  final IconData icon;
  const _MiniStat(
      {required this.label,
      required this.value,
      required this.color,
      required this.icon});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [color, color.withOpacity(0.75)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(icon, color: Colors.white70, size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(value,
                    style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 13),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis),
                Text(label,
                    style: TextStyle(
                        color: Colors.white.withOpacity(0.8),
                        fontSize: 10)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _BillTile extends StatelessWidget {
  final BillWithCustomer billWithCustomer;
  final String status;
  final VoidCallback onTap;
  const _BillTile(
      {required this.billWithCustomer, required this.status, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final bill = billWithCustomer.bill;
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        onTap: onTap,
        title: Text(
          billWithCustomer.customerName,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: Text(
          '${AppFormatters.formatQty(bill.totalQty)} · ${AppFormatters.formatCurrency(bill.amount)}',
          style: TextStyle(color: Colors.grey[600], fontSize: 12),
        ),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            StatusBadge(status: status),
            if (bill.balanceCf > 0) ...[
              const SizedBox(height: 4),
              Text(
                AppFormatters.formatCurrency(bill.balanceCf),
                style: const TextStyle(
                    color: Color(0xFFC62828),
                    fontWeight: FontWeight.bold,
                    fontSize: 12),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
