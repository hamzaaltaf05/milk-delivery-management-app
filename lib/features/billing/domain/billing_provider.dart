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

class MonthlyBillState {
  final String selectedMonth;
  final List<Bill> bills;
  final bool isGenerating;
  final bool isLoading;

  const MonthlyBillState({
    required this.selectedMonth,
    this.bills = const [],
    this.isGenerating = false,
    this.isLoading = false,
  });

  double get totalQty =>
      bills.fold(0.0, (s, b) => s + b.totalQty);
  double get totalBilled =>
      bills.fold(0.0, (s, b) => s + b.amount);
  double get totalCollected =>
      bills.fold(0.0, (s, b) => s + b.paidAmount);
  double get totalOutstanding =>
      bills.fold(0.0, (s, b) => s + (b.balanceCf > 0 ? b.balanceCf : 0));

  MonthlyBillState copyWith({
    String? selectedMonth,
    List<Bill>? bills,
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
    state = state.copyWith(bills: bills, isLoading: false);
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
  final List<Delivery> deliveries;
  final double totalPaid;
  final bool isLoading;

  const BillDetailState({
    this.bill,
    this.deliveries = const [],
    this.totalPaid = 0,
    this.isLoading = false,
  });

  BillDetailState copyWith({
    Bill? bill,
    List<Delivery>? deliveries,
    double? totalPaid,
    bool? isLoading,
  }) =>
      BillDetailState(
        bill: bill ?? this.bill,
        deliveries: deliveries ?? this.deliveries,
        totalPaid: totalPaid ?? this.totalPaid,
        isLoading: isLoading ?? this.isLoading,
      );
}

final billDetailProvider = FutureProvider.autoDispose
    .family<BillDetailState, ({String customerId, String month})>(
        (ref, params) async {
  final repo = ref.watch(billingRepositoryProvider);
  final bill =
      await repo.getBillForCustomerMonth(params.customerId, params.month);
  final deliveries =
      await repo.getDeliveriesForCustomerMonth(params.customerId, params.month);
  final paid =
      await repo.getTotalPaidForMonth(params.customerId, params.month);
  return BillDetailState(
      bill: bill, deliveries: deliveries, totalPaid: paid);
});
