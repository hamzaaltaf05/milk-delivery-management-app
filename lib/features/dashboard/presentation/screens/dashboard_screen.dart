import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../shared/utils/formatters.dart';
import '../../../../shared/widgets/summary_card.dart';
import '../../../../shared/widgets/empty_state.dart';
import '../../../settings/domain/settings_provider.dart';
import '../../../deliveries/domain/delivery_provider.dart';
import '../../../billing/domain/billing_provider.dart';
import '../../../customers/domain/customer_provider.dart';

final _dashboardStatsProvider =
    FutureProvider.autoDispose<_DashboardStats>((ref) async {
  final vendor = ref.watch(currentVendorProvider);
  if (vendor == null) return _DashboardStats();

  final deliveryRepo = ref.read(deliveryRepositoryProvider);
  final billingRepo = ref.read(billingRepositoryProvider);
  final customerRepo = ref.read(customerRepositoryProvider);

  final today = AppFormatters.currentDbDate();
  final month = AppFormatters.currentDbMonth();

  final todayCount =
      await deliveryRepo.getTodayDeliveryCount(vendor.id, today);
  final monthQty =
      await deliveryRepo.getMonthTotalQty(vendor.id, month);
  final outstanding =
      await billingRepo.getTotalOutstanding(vendor.id);
  final recentDates =
      await deliveryRepo.getRecentDates(vendor.id, 5);
  final customers = await customerRepo.getAllCustomers(vendor.id);

  return _DashboardStats(
    todayCount: todayCount,
    monthQty: monthQty,
    outstanding: outstanding,
    recentDates: recentDates,
    totalCustomers: customers.where((c) => c.isActive == 1).length,
  );
});

class _DashboardStats {
  final int todayCount;
  final double monthQty;
  final double outstanding;
  final List<String> recentDates;
  final int totalCustomers;

  _DashboardStats({
    this.todayCount = 0,
    this.monthQty = 0,
    this.outstanding = 0,
    this.recentDates = const [],
    this.totalCustomers = 0,
  });
}

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final statsAsync = ref.watch(_dashboardStatsProvider);
    final vendor = settings.vendor;

    if (settings.isLoading) {
      return const Scaffold(
          body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      backgroundColor: const Color(0xFFFFFDFB),
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(vendor?.name ?? 'Milk Delivery',
                style: const TextStyle(fontSize: 18)),
            Text(
              'Today: ${AppFormatters.formatDisplayDate(DateTime.now())}',
              style:
                  const TextStyle(fontSize: 11, color: Colors.white70),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => ref.invalidate(_dashboardStatsProvider),
          ),
        ],
      ),
      body: statsAsync.when(
        loading: () =>
            const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (stats) {
          if (stats.totalCustomers == 0) {
            return EmptyState(
              icon: Icons.people_alt_outlined,
              title: 'Welcome to Milk Manager!',
              subtitle:
                  'Start by adding your first customer to begin tracking deliveries.',
              ctaText: 'Add First Customer',
              onCtaTap: () => context.go('/customers'),
            );
          }

          return RefreshIndicator(
            onRefresh: () async =>
                ref.invalidate(_dashboardStatsProvider),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                // Stats grid
                GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  childAspectRatio: 1.4,
                  children: [
                    SummaryCard(
                      label: "Today's Deliveries",
                      value: '${stats.todayCount}',
                      color: const Color(0xFF7F121B),
                      icon: Icons.local_shipping,
                      onTap: () => context.push('/deliveries/daily'),
                    ),
                    SummaryCard(
                      label: 'Month Total',
                      value: AppFormatters.formatQty(stats.monthQty),
                      color: const Color(0xFFB08B57),
                      icon: Icons.water_drop,
                      onTap: () => context.go('/reports'),
                    ),
                    SummaryCard(
                      label: 'Outstanding',
                      value:
                          AppFormatters.formatCurrency(stats.outstanding),
                      color: stats.outstanding > 0
                          ? const Color(0xFF8C3332)
                          : const Color(0xFF38523D),
                      icon: Icons.account_balance_wallet,
                      onTap: () => context.go('/billing'),
                    ),
                    SummaryCard(
                      label: 'Active Customers',
                      value: '${stats.totalCustomers}',
                      color: const Color(0xFF8B4513),
                      icon: Icons.people,
                      onTap: () => context.go('/customers'),
                    ),
                  ],
                ),
                const SizedBox(height: 24),

                // CTA Button
                Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(14),
                    gradient: const LinearGradient(
                      colors: [Color(0xFF7F121B), Color(0xFF91141E)],
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF7F121B).withOpacity(0.4),
                        blurRadius: 12,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: () => context.push('/deliveries/daily'),
                      child: const Padding(
                        padding: EdgeInsets.symmetric(
                            vertical: 20, horizontal: 24),
                        child: Row(
                          mainAxisAlignment:
                              MainAxisAlignment.spaceBetween,
                          children: [
                            Column(
                              crossAxisAlignment:
                                  CrossAxisAlignment.start,
                              children: [
                                Text(
                                  "Enter Today's Deliveries",
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                SizedBox(height: 4),
                                Text(
                                  'Quick entry for all customers',
                                  style: TextStyle(
                                      color: Colors.white70,
                                      fontSize: 12),
                                ),
                              ],
                            ),
                            Icon(Icons.arrow_forward_ios,
                                color: Colors.white, size: 20),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 24),

                // Recent sessions
                if (stats.recentDates.isNotEmpty) ...[
                  const Text('Recent Sessions',
                      style: TextStyle(
                          fontSize: 15, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 12),
                  ...stats.recentDates.map((date) => Card(
                        margin: const EdgeInsets.only(bottom: 8),
                        child: ListTile(
                          leading: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: const Color(0xFF7F121B)
                                  .withOpacity(0.1),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Icon(Icons.calendar_today,
                                color: Color(0xFF7F121B), size: 20),
                          ),
                          title: Text(
                            AppFormatters.formatDisplayDate2(date),
                            style: const TextStyle(
                                fontWeight: FontWeight.w500),
                          ),
                          subtitle: const Text('Delivery session'),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () {
                            context.push('/deliveries/daily?date=$date');
                          },
                        ),
                      )),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}
