import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../app/database.dart';
import '../../../../shared/widgets/empty_state.dart';
import '../../../../shared/widgets/confirm_dialog.dart';
import '../../domain/customer_provider.dart';
import '../widgets/customer_card.dart';

class CustomerListScreen extends ConsumerWidget {
  const CustomerListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(customerListProvider);
    final notifier = ref.read(customerListProvider.notifier);
    final filtered = state.filtered;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Customers'),
        actions: [
          IconButton(
            icon: const Icon(Icons.search),
            onPressed: () => _showSearch(context, ref),
          ),
        ],
      ),
      body: Column(
        children: [
          // Filter chips
          Padding(
            padding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Row(
              children: [
                _FilterChip(
                  label: 'All',
                  selected: state.filter == CustomerFilter.all,
                  onSelected: (_) =>
                      notifier.setFilter(CustomerFilter.all),
                ),
                const SizedBox(width: 8),
                _FilterChip(
                  label: 'Active',
                  selected: state.filter == CustomerFilter.active,
                  onSelected: (_) =>
                      notifier.setFilter(CustomerFilter.active),
                ),
                const SizedBox(width: 8),
                _FilterChip(
                  label: 'Inactive',
                  selected: state.filter == CustomerFilter.inactive,
                  onSelected: (_) =>
                      notifier.setFilter(CustomerFilter.inactive),
                ),
                const Spacer(),
                Text(
                  '${filtered.length} customers',
                  style: TextStyle(color: Colors.grey[600], fontSize: 12),
                ),
              ],
            ),
          ),
          // Search bar if query active
          if (state.searchQuery.isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  const Icon(Icons.search, size: 16, color: Colors.grey),
                  const SizedBox(width: 6),
                  Text('"${state.searchQuery}"',
                      style: const TextStyle(fontStyle: FontStyle.italic)),
                  const Spacer(),
                  TextButton(
                    onPressed: () => notifier.search(''),
                    child: const Text('Clear'),
                  ),
                ],
              ),
            ),
          // List
          Expanded(
            child: filtered.isEmpty
                ? EmptyState(
                    icon: Icons.people_outline,
                    title: state.searchQuery.isNotEmpty
                        ? 'No results found'
                        : 'No customers yet',
                    subtitle: state.searchQuery.isNotEmpty
                        ? 'Try a different name or phone'
                        : 'Add your first customer using the + button',
                    ctaText: state.searchQuery.isEmpty ? 'Add Customer' : null,
                    onCtaTap: state.searchQuery.isEmpty
                        ? () => context.push('/customers/add')
                        : null,
                  )
                : ListView.builder(
                    itemCount: filtered.length,
                    padding: const EdgeInsets.only(bottom: 100),
                    itemBuilder: (ctx, i) {
                      final customer = filtered[i];
                      return CustomerCard(
                        customer: customer,
                        onTap: () => context.push(
                            '/customers/${customer.id}/edit',
                            extra: customer),
                        onLongPress: () =>
                            _showContextMenu(context, ref, customer),
                      );
                    },
                  ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/customers/add'),
        icon: const Icon(Icons.person_add),
        label: const Text('Add Customer'),
      ),
    );
  }

  void _showSearch(BuildContext context, WidgetRef ref) {
    showDialog(
      context: context,
      builder: (ctx) => _SearchDialog(
        initial: ref.read(customerListProvider).searchQuery,
        onSearch: (q) =>
            ref.read(customerListProvider.notifier).search(q),
      ),
    );
  }

  void _showContextMenu(
      BuildContext context, WidgetRef ref, Customer customer) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(16))),
      builder: (_) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 8),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.edit, color: Color(0xFF1565C0)),
              title: const Text('Edit Customer'),
              onTap: () {
                Navigator.pop(context);
                context.push('/customers/${customer.id}/edit',
                    extra: customer);
              },
            ),
            ListTile(
              leading: Icon(
                customer.isActive == 1
                    ? Icons.person_off
                    : Icons.person,
                color: customer.isActive == 1
                    ? Colors.orange
                    : Colors.green,
              ),
              title: Text(
                  customer.isActive == 1 ? 'Deactivate' : 'Reactivate'),
              onTap: () {
                Navigator.pop(context);
                ConfirmDialog.show(
                  context,
                  title: customer.isActive == 1
                      ? 'Deactivate Customer'
                      : 'Reactivate Customer',
                  message: customer.isActive == 1
                      ? 'Are you sure you want to deactivate ${customer.name}? They won\'t appear in daily deliveries.'
                      : 'Reactivate ${customer.name}?',
                  confirmText:
                      customer.isActive == 1 ? 'Deactivate' : 'Reactivate',
                  confirmColor: customer.isActive == 1
                      ? Colors.orange
                      : Colors.green,
                  onConfirm: () => ref
                      .read(customerListProvider.notifier)
                      .toggleActive(customer),
                );
              },
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final bool selected;
  final ValueChanged<bool> onSelected;

  const _FilterChip(
      {required this.label,
      required this.selected,
      required this.onSelected});

  @override
  Widget build(BuildContext context) {
    return FilterChip(
      label: Text(label),
      selected: selected,
      onSelected: onSelected,
      selectedColor: const Color(0xFF1565C0).withOpacity(0.15),
      checkmarkColor: const Color(0xFF1565C0),
      labelStyle: TextStyle(
        color: selected ? const Color(0xFF1565C0) : Colors.grey[700],
        fontWeight: selected ? FontWeight.bold : FontWeight.normal,
        fontSize: 13,
      ),
    );
  }
}

class _SearchDialog extends StatefulWidget {
  final String initial;
  final ValueChanged<String> onSearch;

  const _SearchDialog({required this.initial, required this.onSearch});

  @override
  State<_SearchDialog> createState() => _SearchDialogState();
}

class _SearchDialogState extends State<_SearchDialog> {
  late final TextEditingController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = TextEditingController(text: widget.initial);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Search Customers'),
      content: TextField(
        controller: _ctrl,
        autofocus: true,
        decoration: const InputDecoration(
          hintText: 'Name or phone number',
          prefixIcon: Icon(Icons.search),
        ),
        onSubmitted: (v) {
          widget.onSearch(v.trim());
          Navigator.pop(context);
        },
      ),
      actions: [
        TextButton(
            onPressed: () {
              widget.onSearch('');
              Navigator.pop(context);
            },
            child: const Text('Clear')),
        ElevatedButton(
          onPressed: () {
            widget.onSearch(_ctrl.text.trim());
            Navigator.pop(context);
          },
          style: ElevatedButton.styleFrom(minimumSize: const Size(80, 40)),
          child: const Text('Search'),
        ),
      ],
    );
  }
}
