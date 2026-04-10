import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../app/database.dart';
import '../../settings/domain/database_provider.dart';
import '../../settings/domain/settings_provider.dart';
import '../../customers/data/customer_repository.dart';
import '../../customers/domain/customer_provider.dart';
import '../data/billing_repository.dart';
import '../domain/billing_service.dart';
import '../../../shared/utils/formatters.dart';

// ─────────────────────────────────────────────────────────────
// Providers
// ─────────────────────────────────────────────────────────────

final billingRepositoryProvider = Provider<BillingRepository>((ref) {
  final db = ref.watch(appDatabaseProvider);
  return BillingRepository(db);
});

final billingServiceProvider = Provider<BillingService>((ref) {
  final repo = ref.watch(billingRepositoryProvider);
  return BillingService(repo);
});

// ─────────────────────────────────────────────────────────────
// Monthly Bill State
// ─────────────────────────────────────────────────────────────

class BillWithCustomer {
  final Bill bill;
  final String customerName;
  BillWithCustomer({required this.bill, required this.customerName});
}

class MonthlyBillState {
  final String selectedMonth;
  final List<BillWithCustomer> bills;
  final bool isGenerating;
  final bool isLoading;

  const MonthlyBillState({
    required this.selectedMonth,
    this.bills = const [],
    this.isGenerating = false,
    this.isLoading = false,
  });

  double get totalQty =>
      bills.fold(0.0, (s, b) => s + b.bill.totalQty);
  double get totalBilled =>
      bills.fold(0.0, (s, b) => s + b.bill.amount);
  double get totalCollected =>
      bills.fold(0.0, (s, b) => s + b.bill.paidAmount);
  double get totalOutstanding =>
      bills.fold(0.0, (s, b) => s + (b.bill.balanceCf > 0 ? b.bill.balanceCf : 0));

  MonthlyBillState copyWith({
    String? selectedMonth,
    List<BillWithCustomer>? bills,
    bool? isGenerating,
    bool? isLoading,
  }) =>
      MonthlyBillState(
        selectedMonth: selectedMonth ?? this.selectedMonth,
        bills: bills ?? this.bills,
        isGenerating: isGenerating ?? this.isGenerating,
        isLoading: isLoading ?? this.isLoading,
      );
}

// ─────────────────────────────────────────────────────────────
// Notifier
// ─────────────────────────────────────────────────────────────

class MonthlyBillNotifier
    extends StateNotifier<MonthlyBillState> {
  final BillingRepository _billingRepo;
  final BillingService _billingService;
  final CustomerRepository _customerRepo;
  final String _vendorId;

  MonthlyBillNotifier(this._billingRepo, this._billingService,
      this._customerRepo, this._vendorId)
      : super(MonthlyBillState(
            selectedMonth: AppFormatters.currentDbMonth())) {
    _loadBills();
  }

  Future<void> _loadBills() async {
    state = state.copyWith(isLoading: true);
    final bills = await _billingRepo.getBillsForMonth(
        _vendorId, state.selectedMonth);
    
    // Fetch customers to get names
    final customers = await _customerRepo.getAllCustomers(_vendorId);
    final nameMap = {for (var c in customers) c.id: c.name};

    final billsWithCustomers = bills.map((b) => BillWithCustomer(
      bill: b,
      customerName: nameMap[b.customerId] ?? 'Unknown',
    )).toList();

    state = state.copyWith(bills: billsWithCustomers, isLoading: false);
  }

  void changeMonth(String month) {
    state = state.copyWith(selectedMonth: month);
    _loadBills();
  }

  Future<void> generateAllBills() async {
    state = state.copyWith(isGenerating: true);
    final customers = await _customerRepo.getAllCustomers(_vendorId);
    final active = customers.where((c) => c.isActive == 1).toList();
    await _billingService.generateBillsForMonth(
      customers: active,
      vendorId: _vendorId,
      month: state.selectedMonth,
    );
    await _loadBills();
    state = state.copyWith(isGenerating: false);
  }

  Future<Bill?> getBillForCustomer(String customerId) =>
      _billingRepo.getBillForCustomerMonth(customerId, state.selectedMonth);
}

final monthlyBillProvider = StateNotifierProvider.autoDispose<
    MonthlyBillNotifier, MonthlyBillState>((ref) {
  final billingRepo = ref.watch(billingRepositoryProvider);
  final billingService = ref.watch(billingServiceProvider);
  final customerRepo = ref.watch(customerRepositoryProvider);
  final vendor = ref.watch(currentVendorProvider);
  return MonthlyBillNotifier(
      billingRepo, billingService, customerRepo, vendor?.id ?? '');
});

// ─────────────────────────────────────────────────────────────
// Bill Detail State (for a single customer's bill)
// ─────────────────────────────────────────────────────────────

class BillDetailState {
  final Bill? bill;
  final String? customerName;
  final List<Delivery> deliveries;
  final double totalPaid;
  final bool isLoading;

  const BillDetailState({
    this.bill,
    this.customerName,
    this.deliveries = const [],
    this.totalPaid = 0,
    this.isLoading = false,
  });

  BillDetailState copyWith({
    Bill? bill,
    String? customerName,
    List<Delivery>? deliveries,
    double? totalPaid,
    bool? isLoading,
  }) =>
      BillDetailState(
        bill: bill ?? this.bill,
        customerName: customerName ?? this.customerName,
        deliveries: deliveries ?? this.deliveries,
        totalPaid: totalPaid ?? this.totalPaid,
        isLoading: isLoading ?? this.isLoading,
      );
}

final billDetailProvider = FutureProvider.autoDispose
    .family<BillDetailState, ({String customerId, String month})>(
        (ref, params) async {
  final repo = ref.watch(billingRepositoryProvider);
  final customerRepo = ref.watch(customerRepositoryProvider);
  
  final bill =
      await repo.getBillForCustomerMonth(params.customerId, params.month);
  final deliveries =
      await repo.getDeliveriesForCustomerMonth(params.customerId, params.month);
  final paid =
      await repo.getTotalPaidForMonth(params.customerId, params.month);
  
  final customer = await customerRepo.getById(params.customerId);

  return BillDetailState(
    bill: bill,
    customerName: customer?.name,
    deliveries: deliveries,
    totalPaid: paid,
  );
});
