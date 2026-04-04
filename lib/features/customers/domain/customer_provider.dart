import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../app/database.dart';
import '../../settings/domain/database_provider.dart';
import '../../settings/domain/settings_provider.dart';
import '../data/customer_repository.dart';

// ─────────────────────────────────────────────────────────────
// Repository Provider
// ─────────────────────────────────────────────────────────────

final customerRepositoryProvider = Provider<CustomerRepository>((ref) {
  final db = ref.watch(appDatabaseProvider);
  return CustomerRepository(db);
});

// ─────────────────────────────────────────────────────────────
// Customer List State
// ─────────────────────────────────────────────────────────────

enum CustomerFilter { all, active, inactive }

class CustomerListState {
  final List<Customer> customers;
  final String searchQuery;
  final CustomerFilter filter;
  final bool isLoading;
  final String? error;

  const CustomerListState({
    this.customers = const [],
    this.searchQuery = '',
    this.filter = CustomerFilter.active,
    this.isLoading = false,
    this.error,
  });

  List<Customer> get filtered {
    var list = customers;
    if (filter == CustomerFilter.active) {
      list = list.where((c) => c.isActive == 1).toList();
    } else if (filter == CustomerFilter.inactive) {
      list = list.where((c) => c.isActive == 0).toList();
    }
    if (searchQuery.isNotEmpty) {
      final q = searchQuery.toLowerCase();
      list = list
          .where((c) =>
              c.name.toLowerCase().contains(q) || c.phone.contains(q))
          .toList();
    }
    return list;
  }

  CustomerListState copyWith({
    List<Customer>? customers,
    String? searchQuery,
    CustomerFilter? filter,
    bool? isLoading,
    String? error,
  }) =>
      CustomerListState(
        customers: customers ?? this.customers,
        searchQuery: searchQuery ?? this.searchQuery,
        filter: filter ?? this.filter,
        isLoading: isLoading ?? this.isLoading,
        error: error ?? this.error,
      );
}

class CustomerListNotifier extends StateNotifier<CustomerListState> {
  final CustomerRepository _repository;
  final String _vendorId;

  CustomerListNotifier(this._repository, this._vendorId)
      : super(const CustomerListState()) {
    _listenToCustomers();
  }

  void _listenToCustomers() {
    _repository.watchAllCustomers(_vendorId).listen((customers) {
      state = state.copyWith(customers: customers);
    });
  }

  void setFilter(CustomerFilter filter) =>
      state = state.copyWith(filter: filter);

  void search(String query) => state = state.copyWith(searchQuery: query);

  Future<void> addCustomer({
    required String name,
    required String phone,
    String? address,
    required double rate,
    double defaultQty = 1.0,
    double startingBalance = 0.0,
    String? notes,
  }) async {
    await _repository.addCustomer(
      vendorId: _vendorId,
      name: name,
      phone: phone,
      address: address,
      rate: rate,
      defaultQty: defaultQty,
      startingBalance: startingBalance,
      notes: notes,
    );
  }

  Future<void> updateCustomer(Customer c, {
    required String name,
    required String phone,
    String? address,
    required double rate,
    double defaultQty = 1.0,
    String? notes,
  }) async {
    await _repository.updateCustomer(
      id: c.id,
      vendorId: c.vendorId,
      name: name,
      phone: phone,
      address: address,
      rate: rate,
      defaultQty: defaultQty,
      notes: notes,
      createdAt: c.createdAt,
    );
  }

  Future<void> toggleActive(Customer c) async {
    await _repository.setActive(c.id, c.isActive == 0, c.createdAt);
  }
}

final customerListProvider = StateNotifierProvider.autoDispose<
    CustomerListNotifier, CustomerListState>((ref) {
  final repo = ref.watch(customerRepositoryProvider);
  final vendor = ref.watch(currentVendorProvider);
  return CustomerListNotifier(repo, vendor?.id ?? '');
});
