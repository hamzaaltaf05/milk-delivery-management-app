import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../features/dashboard/presentation/screens/dashboard_screen.dart';
import '../features/customers/presentation/screens/customer_list_screen.dart';
import '../features/customers/presentation/screens/add_edit_customer_screen.dart';
import '../features/deliveries/presentation/screens/daily_entry_screen.dart';
import '../features/billing/presentation/screens/monthly_bill_screen.dart';
import '../features/billing/presentation/screens/bill_detail_screen.dart';
import '../features/reports/presentation/screens/reports_screen.dart';
import '../features/settings/presentation/screens/settings_screen.dart';
import '../app/database.dart';

final appRouter = GoRouter(
  initialLocation: '/',
  routes: [
    ShellRoute(
      builder: (context, state, child) =>
          _MainShell(child: child),
      routes: [
        GoRoute(
          path: '/',
          name: 'home',
          builder: (context, state) => const DashboardScreen(),
        ),
        GoRoute(
          path: '/customers',
          name: 'customers',
          builder: (context, state) => const CustomerListScreen(),
        ),
        GoRoute(
          path: '/billing',
          name: 'billing',
          builder: (context, state) => const MonthlyBillScreen(),
        ),
        GoRoute(
          path: '/reports',
          name: 'reports',
          builder: (context, state) => const ReportsScreen(),
        ),
        GoRoute(
          path: '/settings',
          name: 'settings',
          builder: (context, state) => const SettingsScreen(),
        ),
      ],
    ),

    // Outside shell (full screen)
    GoRoute(
      path: '/customers/add',
      name: 'add-customer',
      builder: (context, state) => const AddEditCustomerScreen(),
    ),
    GoRoute(
      path: '/customers/:id/edit',
      name: 'edit-customer',
      builder: (context, state) {
        final customer = state.extra as Customer?;
        return AddEditCustomerScreen(customer: customer);
      },
    ),
    GoRoute(
      path: '/deliveries/daily',
      name: 'daily-entry',
      builder: (context, state) {
        final date = state.uri.queryParameters['date'];
        return DailyEntryScreen(initialDate: date);
      },
    ),
    GoRoute(
      path: '/billing/:customerId',
      name: 'bill-detail',
      builder: (context, state) {
        final customerId = state.pathParameters['customerId']!;
        final extra = state.extra as Map<String, dynamic>?;
        final month = extra?['month'] as String? ??
            '${DateTime.now().year}-${DateTime.now().month.toString().padLeft(2, '0')}';
        return BillDetailScreen(
            customerId: customerId, month: month);
      },
    ),
  ],
);

class _MainShell extends StatefulWidget {
  final Widget child;
  const _MainShell({required this.child});

  @override
  State<_MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<_MainShell> {
  int _currentIndex = 0;

  static const _tabs = [
    ('/', 'Home'),
    ('/customers', 'Customers'),
    ('/billing', 'Billing'),
    ('/reports', 'Reports'),
    ('/settings', 'Settings'),
  ];

  void _onTap(int index) {
    setState(() => _currentIndex = index);
    context.go(_tabs[index].$1);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: widget.child,
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: _onTap,
        items: const [
          BottomNavigationBarItem(
              icon: Icon(Icons.home_outlined),
              activeIcon: Icon(Icons.home),
              label: 'Home'),
          BottomNavigationBarItem(
              icon: Icon(Icons.people_outline),
              activeIcon: Icon(Icons.people),
              label: 'Customers'),
          BottomNavigationBarItem(
              icon: Icon(Icons.receipt_long_outlined),
              activeIcon: Icon(Icons.receipt_long),
              label: 'Billing'),
          BottomNavigationBarItem(
              icon: Icon(Icons.bar_chart_outlined),
              activeIcon: Icon(Icons.bar_chart),
              label: 'Reports'),
          BottomNavigationBarItem(
              icon: Icon(Icons.settings_outlined),
              activeIcon: Icon(Icons.settings),
              label: 'Settings'),
        ],
      ),
    );
  }
}
