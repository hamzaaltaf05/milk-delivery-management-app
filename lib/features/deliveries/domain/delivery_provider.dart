import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../app/database.dart';
import '../../settings/domain/database_provider.dart';
import '../../settings/domain/settings_provider.dart';
import '../../customers/data/customer_repository.dart';
import '../../customers/domain/customer_provider.dart';
import '../data/delivery_repository.dart';
import '../../../shared/utils/formatters.dart';

// ─────────────────────────────────────────────────────────────
// Repository Provider
// ─────────────────────────────────────────────────────────────

final deliveryRepositoryProvider = Provider<DeliveryRepository>((ref) {
  final db = ref.watch(appDatabaseProvider);
  return DeliveryRepository(db);
});

// ─────────────────────────────────────────────────────────────
// Row state per customer for daily entry
// ─────────────────────────────────────────────────────────────

class DeliveryRowState {
  final Customer customer;
  final double quantity;
  final bool isNoMilk;
  final String? existingId;

  const DeliveryRowState({
    required this.customer,
    required this.quantity,
    this.isNoMilk = false,
    this.existingId,
  });

  DeliveryRowState copyWith({
    double? quantity,
    bool? isNoMilk,
    String? existingId,
  }) =>
      DeliveryRowState(
        customer: customer,
        quantity: quantity ?? this.quantity,
        isNoMilk: isNoMilk ?? this.isNoMilk,
        existingId: existingId ?? this.existingId,
      );
}

// ─────────────────────────────────────────────────────────────
// Daily Entry State
// ─────────────────────────────────────────────────────────────

class DailyEntryState {
  final DateTime selectedDate;
  final List<DeliveryRowState> rows;
  final bool isLoading;
  final bool isSaving;
  final String? error;

  const DailyEntryState({
    required this.selectedDate,
    this.rows = const [],
    this.isLoading = false,
    this.isSaving = false,
    this.error,
  });

  double get totalQty =>
      rows.fold(0.0, (sum, r) => sum + (r.isNoMilk ? 0 : r.quantity));

  int get enteredCount =>
      rows.where((r) => r.isNoMilk || r.quantity > 0).length;

  bool get isPastDate {
    final today = DateTime.now();
    return selectedDate.isBefore(
        DateTime(today.year, today.month, today.day));
  }

  DailyEntryState copyWith({
    DateTime? selectedDate,
    List<DeliveryRowState>? rows,
    bool? isLoading,
    bool? isSaving,
    String? error,
  }) =>
      DailyEntryState(
        selectedDate: selectedDate ?? this.selectedDate,
        rows: rows ?? this.rows,
        isLoading: isLoading ?? this.isLoading,
        isSaving: isSaving ?? this.isSaving,
        error: error ?? this.error,
      );
}

// ─────────────────────────────────────────────────────────────
// Daily Entry Notifier
// ─────────────────────────────────────────────────────────────

class DailyEntryNotifier extends StateNotifier<DailyEntryState> {
  final DeliveryRepository _deliveryRepo;
  final CustomerRepository _customerRepo;
  final String _vendorId;

  DailyEntryNotifier(
      this._deliveryRepo, this._customerRepo, this._vendorId,
      {String? initialDate})
      : super(DailyEntryState(
            selectedDate: initialDate != null
                ? AppFormatters.parseDbDate(initialDate)
                : DateTime.now())) {
    _loadForDate(state.selectedDate);
  }

  Future<void> _loadForDate(DateTime date) async {
    state = state.copyWith(isLoading: true);
    final dateStr = AppFormatters.toDbDate(date);
    final customers =
        await _customerRepo.getAllCustomers(_vendorId);
    final activeCustomers = customers.where((c) => c.isActive == 1).toList();
    final existingDeliveries =
        await _deliveryRepo.getDeliveriesForDate(_vendorId, dateStr);

    final existingMap = {
      for (final d in existingDeliveries) d.customerId: d
    };

    final rows = activeCustomers.map((c) {
      final existing = existingMap[c.id];
      if (existing != null) {
        return DeliveryRowState(
          customer: c,
          quantity: existing.quantity,
          isNoMilk: existing.status == 'no_milk',
          existingId: existing.id,
        );
      }
      return DeliveryRowState(
        customer: c,
        quantity: c.defaultQty,
      );
    }).toList();

    state = state.copyWith(
        selectedDate: date, rows: rows, isLoading: false);
  }

  void changeDate(DateTime date) => _loadForDate(date);

  void nextDay() =>
      _loadForDate(state.selectedDate.add(const Duration(days: 1)));

  void prevDay() =>
      _loadForDate(state.selectedDate.subtract(const Duration(days: 1)));

  void updateQuantity(int index, double qty) {
    final rows = [...state.rows];
    rows[index] = rows[index].copyWith(quantity: qty, isNoMilk: false);
    state = state.copyWith(rows: rows);
  }

  void toggleNoMilk(int index) {
    final rows = [...state.rows];
    final current = rows[index];
    rows[index] = current.copyWith(isNoMilk: !current.isNoMilk);
    state = state.copyWith(rows: rows);
  }

  void markAllDelivered() {
    final rows = state.rows.map((r) {
      if (!r.isNoMilk && r.quantity == 0) {
        return r.copyWith(quantity: r.customer.defaultQty);
      }
      return r.copyWith(isNoMilk: false);
    }).toList();
    state = state.copyWith(rows: rows);
  }

  Future<bool> saveAll() async {
    state = state.copyWith(isSaving: true);
    try {
      final dateStr = AppFormatters.toDbDate(state.selectedDate);
      final entries = state.rows.map((r) {
        final isNoMilk = r.isNoMilk;
        return _deliveryRepo.makeEntry(
          existingId: r.existingId,
          customerId: r.customer.id,
          vendorId: _vendorId,
          deliveryDate: dateStr,
          quantity: isNoMilk ? 0 : r.quantity,
          status: isNoMilk ? 'no_milk' : 'delivered',
          rateAtDelivery: r.customer.rate,
        );
      }).toList();
      await _deliveryRepo.saveDeliveries(entries);
      state = state.copyWith(isSaving: false);
      return true;
    } catch (e) {
      state = state.copyWith(isSaving: false, error: e.toString());
      return false;
    }
  }
}

final dailyEntryProvider = StateNotifierProvider.autoDispose
    .family<DailyEntryNotifier, DailyEntryState, String?>((ref, initialDate) {
  final deliveryRepo = ref.watch(deliveryRepositoryProvider);
  final customerRepo = ref.watch(customerRepositoryProvider);
  final vendor = ref.watch(currentVendorProvider);
  return DailyEntryNotifier(deliveryRepo, customerRepo, vendor?.id ?? '',
      initialDate: initialDate);
});
