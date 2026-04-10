import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../shared/utils/formatters.dart';
import '../../domain/delivery_provider.dart';
import '../widgets/delivery_row.dart';

class DailyEntryScreen extends ConsumerWidget {
  final String? initialDate;
  const DailyEntryScreen({super.key, this.initialDate});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(dailyEntryProvider(initialDate));
    final notifier = ref.read(dailyEntryProvider(initialDate).notifier);

    return Scaffold(
      backgroundColor: const Color(0xFFFFFDFB),
      appBar: AppBar(
        title: const Text('Daily Entry'),
        actions: [
          TextButton.icon(
            onPressed: state.isLoading ? null : notifier.markAllDelivered,
            icon: const Icon(Icons.done_all, color: Colors.white, size: 18),
            label: const Text('Mark All',
                style: TextStyle(color: Colors.white, fontSize: 12)),
          ),
        ],
      ),
      body: Column(
        children: [
          // Past date warning banner
          if (state.isPastDate)
            Container(
              width: double.infinity,
              padding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              color: Colors.amber[100],
              child: Row(
                children: [
                  const Icon(Icons.history, size: 16, color: Colors.orange),
                  const SizedBox(width: 8),
                  Text(
                    'Editing past date — changes will update billing.',
                    style:
                        TextStyle(color: Colors.orange[900], fontSize: 12),
                  ),
                ],
              ),
            ),

          // Date selector + stats
          _DateSelector(state: state, notifier: notifier),

          // Progress indicator
          Padding(
            padding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: [
                Expanded(
                  child: LinearProgressIndicator(
                    value: state.rows.isEmpty
                        ? 0
                        : state.enteredCount / state.rows.length,
                    backgroundColor: const Color(0xFF7F121B).withOpacity(0.2),
                    valueColor: const AlwaysStoppedAnimation(
                        Color(0xFF7F121B)),
                    minHeight: 6,
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  '${state.enteredCount} / ${state.rows.length}',
                  style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF1565C0),
                      fontSize: 13),
                ),
              ],
            ),
          ),

          // List
          Expanded(
            child: state.isLoading
                ? const Center(child: CircularProgressIndicator())
                : state.rows.isEmpty
                    ? const _NoCustomersState()
                    : ListView.builder(
                        itemCount: state.rows.length,
                        physics: const BouncingScrollPhysics(),
                        padding:
                            const EdgeInsets.only(bottom: 100, top: 4),
                        itemBuilder: (ctx, i) {
                          final row = state.rows[i];
                          return DeliveryRow(
                            customer: row.customer,
                            quantity: row.quantity,
                            isNoMilk: row.isNoMilk,
                            onQuantityChanged: (qty) =>
                                notifier.updateQuantity(i, qty),
                            onNoMilkToggle: () =>
                                notifier.toggleNoMilk(i),
                          );
                        },
                      ),
          ),
        ],
      ),
      bottomNavigationBar: _SaveBar(state: state, notifier: notifier),
    );
  }
}

// ─── Date Selector ─────────────────────────────────────────

class _DateSelector extends StatelessWidget {
  final DailyEntryState state;
  final DailyEntryNotifier notifier;

  const _DateSelector(
      {required this.state, required this.notifier});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xFF7F121B),
      padding: const EdgeInsets.fromLTRB(8, 8, 8, 16),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              IconButton(
                onPressed: notifier.prevDay,
                icon: const Icon(Icons.chevron_left,
                    color: Colors.white, size: 30),
              ),
              GestureDetector(
                onTap: () async {
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: state.selectedDate,
                    firstDate: DateTime(2020),
                    lastDate: DateTime.now(),
                  );
                  if (picked != null) notifier.changeDate(picked);
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 20, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    AppFormatters.formatDisplayDate(state.selectedDate),
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold),
                  ),
                ),
              ),
              IconButton(
                onPressed: state.selectedDate
                        .isAfter(DateTime.now()
                            .subtract(const Duration(days: 1)))
                    ? null
                    : notifier.nextDay,
                icon: Icon(Icons.chevron_right,
                    color: state.selectedDate.isAfter(DateTime.now()
                            .subtract(const Duration(days: 1)))
                        ? Colors.white30
                        : Colors.white,
                    size: 30),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _StatChip(
                icon: Icons.people,
                label: '${state.rows.length} customers',
              ),
              const SizedBox(width: 12),
              _StatChip(
                icon: Icons.water_drop,
                label:
                    'Total: ${state.totalQty.toStringAsFixed(1)}L',
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StatChip extends StatelessWidget {
  final IconData icon;
  final String label;
  const _StatChip({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding:
          const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.2),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: Colors.white, size: 14),
          const SizedBox(width: 6),
          Text(label,
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }
}

// ─── Save Bar ──────────────────────────────────────────────

class _SaveBar extends StatelessWidget {
  final DailyEntryState state;
  final DailyEntryNotifier notifier;

  const _SaveBar({required this.state, required this.notifier});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.08),
              blurRadius: 8,
              offset: const Offset(0, -2),
            ),
          ],
        ),
        child: ElevatedButton(
          onPressed: state.isSaving
              ? null
              : () async {
                  final success = await notifier.saveAll();
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(success
                            ? '✓ Deliveries saved for ${AppFormatters.formatDisplayDate(state.selectedDate)}'
                            : 'Failed to save. Please try again.'),
                        backgroundColor:
                            success ? Colors.green : Colors.red,
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                  }
                },
          style: ElevatedButton.styleFrom(minimumSize: const Size(double.infinity, 52)),
          child: state.isSaving
              ? const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: Colors.white)),
                    SizedBox(width: 12),
                    Text('Saving...'),
                  ],
                )
              : Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.save),
                    const SizedBox(width: 8),
                    Text(
                        'Save All Deliveries  (${state.totalQty.toStringAsFixed(1)}L)'),
                  ],
                ),
        ),
      ),
    );
  }
}

class _NoCustomersState extends StatelessWidget {
  const _NoCustomersState();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.people_outline, size: 64, color: Colors.grey[300]),
          const SizedBox(height: 16),
          Text('No active customers',
              style: TextStyle(color: Colors.grey[500], fontSize: 16)),
          const SizedBox(height: 8),
          Text('Add customers first from the Customers tab',
              style: TextStyle(color: Colors.grey[400], fontSize: 13)),
        ],
      ),
    );
  }
}
