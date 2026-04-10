import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../shared/utils/validators.dart';
import '../../domain/settings_provider.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameCtrl;
  late final TextEditingController _phoneCtrl;
  late final TextEditingController _rateCtrl;
  late final TextEditingController _qtyCtrl;
  late final TextEditingController _footerCtrl;
  bool _isSaving = false;
  bool _initialized = false;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController();
    _phoneCtrl = TextEditingController();
    _rateCtrl = TextEditingController();
    _qtyCtrl = TextEditingController();
    _footerCtrl = TextEditingController();
  }

  void _initFromVendor() {
    if (_initialized) return;
    final vendor = ref.read(currentVendorProvider);
    if (vendor != null) {
      _nameCtrl.text = vendor.name;
      _phoneCtrl.text = vendor.phone ?? '';
      _rateCtrl.text = vendor.defaultRate.toString();
      _qtyCtrl.text = vendor.defaultQty.toString();
      _footerCtrl.text = vendor.billFooter ?? '';
      _initialized = true;
    }
  }

  @override
  void dispose() {
    for (final c in [_nameCtrl, _phoneCtrl, _rateCtrl, _qtyCtrl, _footerCtrl]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);
    try {
      await ref.read(settingsProvider.notifier).updateVendor(
            name: _nameCtrl.text.trim(),
            phone: _phoneCtrl.text.trim().isEmpty
                ? null
                : _phoneCtrl.text.trim(),
            defaultRate: double.parse(_rateCtrl.text),
            defaultQty: double.parse(_qtyCtrl.text),
            billFooter: _footerCtrl.text.trim().isEmpty
                ? null
                : _footerCtrl.text.trim(),
          );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Settings saved!'),
          backgroundColor: Colors.green,
        ));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text('Error: $e'), backgroundColor: Colors.red));
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    // Watch to trigger init
    ref.watch(settingsProvider);
    _initFromVendor();

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _SectionLabel('Vendor Information'),
            const SizedBox(height: 12),
            TextFormField(
              controller: _nameCtrl,
              decoration: const InputDecoration(
                labelText: 'Business Name *',
                prefixIcon: Icon(Icons.store),
              ),
              textCapitalization: TextCapitalization.words,
              validator: (v) => AppValidators.required(v, 'Business Name'),
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _phoneCtrl,
              decoration: const InputDecoration(
                labelText: 'Phone Number',
                prefixIcon: Icon(Icons.phone),
              ),
              keyboardType: TextInputType.phone,
            ),
            const SizedBox(height: 24),
            _SectionLabel('Default Delivery Settings'),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _rateCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Default Rate (Rs/L) *',
                      prefixIcon: Icon(Icons.payments_outlined),
                    ),
                    keyboardType: const TextInputType.numberWithOptions(
                        decimal: true),
                    validator: AppValidators.positiveNumber,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _qtyCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Default Qty (L) *',
                      prefixIcon: Icon(Icons.water_drop),
                    ),
                    keyboardType: const TextInputType.numberWithOptions(
                        decimal: true),
                    validator: AppValidators.positiveNumber,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            _SectionLabel('Bill Settings'),
            const SizedBox(height: 12),
            TextFormField(
              controller: _footerCtrl,
              decoration: const InputDecoration(
                labelText: 'Bill Footer (contact info, bank details)',
                prefixIcon: Icon(Icons.receipt),
                alignLabelWithHint: true,
              ),
              maxLines: 3,
            ),
            const SizedBox(height: 32),
            ElevatedButton.icon(
              onPressed: _isSaving ? null : _save,
              icon: const Icon(Icons.save),
              label: _isSaving
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.white))
                  : const Text('Save Settings'),
            ),
            const SizedBox(height: 24),
            const Divider(),
            const SizedBox(height: 12),
            // App version
            Center(
              child: Column(
                children: [
                  const Icon(Icons.water_drop,
                      color: Color(0xFF7F121B), size: 32),
                  const SizedBox(height: 8),
                  const Text('Milk Delivery Manager',
                      style: TextStyle(
                          fontWeight: FontWeight.bold, fontSize: 15)),
                  const SizedBox(height: 4),
                  Text('Version 1.0.0',
                      style: TextStyle(
                          color: Colors.grey[500], fontSize: 12)),
                  const SizedBox(height: 4),
                  Text('Offline-first · SQLite · MVP',
                      style: TextStyle(
                          color: Colors.grey[400], fontSize: 11)),
                ],
              ),
            ),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final String text;
  const _SectionLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w600,
        color: Theme.of(context).colorScheme.primary,
        letterSpacing: 0.4,
      ),
    );
  }
}
