import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../shared/utils/formatters.dart';
import '../../../billing/data/billing_repository.dart';
import '../../../billing/domain/billing_provider.dart';
import '../../../settings/domain/settings_provider.dart';

class PaymentFormSheet extends ConsumerStatefulWidget {
  final String customerId;
  final String month;
  final double outstanding;
  final VoidCallback onSaved;

  const PaymentFormSheet({
    super.key,
    required this.customerId,
    required this.month,
    required this.outstanding,
    required this.onSaved,
  });

  @override
  ConsumerState<PaymentFormSheet> createState() =>
      _PaymentFormSheetState();
}

class _PaymentFormSheetState extends ConsumerState<PaymentFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _amountCtrl;
  late final TextEditingController _refCtrl;
  late final TextEditingController _notesCtrl;
  String _method = 'cash';
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _amountCtrl = TextEditingController(
        text: widget.outstanding > 0
            ? widget.outstanding.toStringAsFixed(2)
            : '');
    _refCtrl = TextEditingController();
    _notesCtrl = TextEditingController();
  }

  @override
  void dispose() {
    _amountCtrl.dispose();
    _refCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);
    try {
      final vendor = ref.read(currentVendorProvider);
      final repo = ref.read(billingRepositoryProvider);
      await repo.recordPayment(
        customerId: widget.customerId,
        vendorId: vendor?.id ?? '',
        amount: double.parse(_amountCtrl.text),
        paymentDate: AppFormatters.currentDbDate(),
        method: _method,
        referenceNo: _refCtrl.text.trim().isEmpty ? null : _refCtrl.text.trim(),
        notes: _notesCtrl.text.trim().isEmpty ? null : _notesCtrl.text.trim(),
        monthApplied: widget.month,
      );
      widget.onSaved();
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red));
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Record Payment',
                    style: TextStyle(
                        fontSize: 18, fontWeight: FontWeight.bold)),
                IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(context)),
              ],
            ),
            if (widget.outstanding > 0) ...[
              Container(
                padding: const EdgeInsets.all(12),
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: const Color(0xFFC62828).withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.receipt_long,
                        color: Color(0xFFC62828), size: 18),
                    const SizedBox(width: 8),
                    Text(
                      'Outstanding: ${AppFormatters.formatCurrency(widget.outstanding)}',
                      style: const TextStyle(
                          color: Color(0xFFC62828),
                          fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ),
            ],
            TextFormField(
              controller: _amountCtrl,
              autofocus: true,
              decoration: const InputDecoration(
                labelText: 'Amount (Rs) *',
                prefixIcon: Icon(Icons.payments_outlined),
              ),
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              validator: (v) {
                if (v == null || v.trim().isEmpty) return 'Amount required';
                final n = double.tryParse(v);
                if (n == null || n <= 0) return 'Enter a valid amount';
                return null;
              },
            ),
            const SizedBox(height: 14),
            DropdownButtonFormField<String>(
              value: _method,
              decoration: const InputDecoration(
                labelText: 'Payment Method',
                prefixIcon: Icon(Icons.payment),
              ),
              items: const [
                DropdownMenuItem(value: 'cash', child: Text('Cash')),
                DropdownMenuItem(value: 'bank', child: Text('Bank Transfer')),
                DropdownMenuItem(value: 'easypaisa', child: Text('EasyPaisa')),
                DropdownMenuItem(value: 'jazzcash', child: Text('JazzCash')),
                DropdownMenuItem(value: 'other', child: Text('Other')),
              ],
              onChanged: (v) => setState(() => _method = v ?? 'cash'),
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _refCtrl,
              decoration: const InputDecoration(
                labelText: 'Reference No. (optional)',
                prefixIcon: Icon(Icons.tag),
              ),
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _notesCtrl,
              decoration: const InputDecoration(
                labelText: 'Notes (optional)',
                prefixIcon: Icon(Icons.notes),
              ),
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: _isSaving ? null : _save,
              child: _isSaving
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.white))
                  : const Text('Save Payment'),
            ),
          ],
        ),
      ),
    );
  }
}
