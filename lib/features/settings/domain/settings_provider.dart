import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';
import 'package:drift/drift.dart';
import '../../../app/database.dart';
import 'database_provider.dart';

const _kVendorIdKey = 'vendor_id';
const _uuid = Uuid();

class SettingsState {
  final Vendor? vendor;
  final bool isLoading;

  const SettingsState({this.vendor, this.isLoading = false});

  SettingsState copyWith({Vendor? vendor, bool? isLoading}) => SettingsState(
        vendor: vendor ?? this.vendor,
        isLoading: isLoading ?? this.isLoading,
      );
}

class SettingsNotifier extends StateNotifier<SettingsState> {
  final AppDatabase _db;

  SettingsNotifier(this._db) : super(const SettingsState(isLoading: true)) {
    _init();
  }

  Future<void> _init() async {
    final prefs = await SharedPreferences.getInstance();
    String? vendorId = prefs.getString(_kVendorIdKey);

    if (vendorId == null) {
      // First launch — create a default vendor
      vendorId = _uuid.v4();
      final now = DateTime.now().toIso8601String();
      await _db.insertVendor(VendorsCompanion.insert(
        id: vendorId,
        name: 'My Dairy',
        defaultRate: const Value(80.0),
        defaultQty: const Value(1.0),
        createdAt: now,
        updatedAt: now,
      ));
      await prefs.setString(_kVendorIdKey, vendorId);
    }

    final vendor = await _db.getVendorById(vendorId);
    state = SettingsState(vendor: vendor, isLoading: false);
  }

  Future<void> updateVendor({
    required String name,
    String? phone,
    required double defaultRate,
    required double defaultQty,
    String? billFooter,
  }) async {
    final vendor = state.vendor;
    if (vendor == null) return;
    final now = DateTime.now().toIso8601String();
    await _db.updateVendor(VendorsCompanion(
      id: Value(vendor.id),
      name: Value(name),
      phone: Value(phone),
      defaultRate: Value(defaultRate),
      defaultQty: Value(defaultQty),
      billFooter: Value(billFooter),
      updatedAt: Value(now),
      createdAt: Value(vendor.createdAt),
    ));
    final updated = await _db.getVendorById(vendor.id);
    state = state.copyWith(vendor: updated);
  }
}

final settingsProvider =
    StateNotifierProvider<SettingsNotifier, SettingsState>((ref) {
  final db = ref.watch(appDatabaseProvider);
  return SettingsNotifier(db);
});

/// Convenience provider to get just the current vendor (nullable)
final currentVendorProvider = Provider<Vendor?>((ref) {
  return ref.watch(settingsProvider).vendor;
});
