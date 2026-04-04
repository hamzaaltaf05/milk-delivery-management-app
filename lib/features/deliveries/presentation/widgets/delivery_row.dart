import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../app/database.dart';
import '../../../../shared/utils/formatters.dart';

class DeliveryRow extends StatefulWidget {
  final Customer customer;
  final double quantity;
  final bool isNoMilk;
  final ValueChanged<double> onQuantityChanged;
  final VoidCallback onNoMilkToggle;

  const DeliveryRow({
    super.key,
    required this.customer,
    required this.quantity,
    required this.isNoMilk,
    required this.onQuantityChanged,
    required this.onNoMilkToggle,
  });

  @override
  State<DeliveryRow> createState() => _DeliveryRowState();
}

class _DeliveryRowState extends State<DeliveryRow> {
  late final TextEditingController _ctrl;
  late final FocusNode _focus;

  @override
  void initState() {
    super.initState();
    _ctrl = TextEditingController(
        text: widget.isNoMilk ? '' : widget.quantity.toString());
    _focus = FocusNode();
    _focus.addListener(() {
      if (_focus.hasFocus) {
        _ctrl.selection =
            TextSelection(baseOffset: 0, extentOffset: _ctrl.text.length);
      }
    });
  }

  @override
  void didUpdateWidget(DeliveryRow oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.quantity != widget.quantity ||
        oldWidget.isNoMilk != widget.isNoMilk) {
      final newText =
          widget.isNoMilk ? '' : widget.quantity.toString();
      if (_ctrl.text != newText) {
        _ctrl.text = newText;
      }
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isNoMilk = widget.isNoMilk;
    return AnimatedOpacity(
      opacity: isNoMilk ? 0.5 : 1.0,
      duration: const Duration(milliseconds: 200),
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        decoration: BoxDecoration(
          color: isNoMilk
              ? Colors.grey.withOpacity(0.05)
              : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isNoMilk
                ? Colors.grey.withOpacity(0.3)
                : Colors.blue.withOpacity(0.15),
          ),
          boxShadow: isNoMilk
              ? []
              : [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.04),
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  )
                ],
        ),
        child: Padding(
          padding:
              const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(
            children: [
              // Avatar
              CircleAvatar(
                radius: 20,
                backgroundColor: isNoMilk
                    ? Colors.grey
                    : const Color(0xFF1565C0),
                child: Text(
                  AppFormatters.getInitials(widget.customer.name),
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 13,
                      fontWeight: FontWeight.bold),
                ),
              ),
              const SizedBox(width: 12),
              // Name
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.customer.name,
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                        color: isNoMilk ? Colors.grey : Colors.black87,
                        decoration: isNoMilk
                            ? TextDecoration.lineThrough
                            : null,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      'Default: ${widget.customer.defaultQty}L',
                      style: TextStyle(
                          fontSize: 11, color: Colors.grey[500]),
                    ),
                  ],
                ),
              ),
              // Quantity field
              SizedBox(
                width: 70,
                child: TextField(
                  controller: _ctrl,
                  focusNode: _focus,
                  enabled: !isNoMilk,
                  keyboardType: const TextInputType.numberWithOptions(
                      decimal: true),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(
                        RegExp(r'^\d*\.?\d*')),
                  ],
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: isNoMilk ? Colors.grey : Colors.black87,
                  ),
                  decoration: InputDecoration(
                    hintText: '0',
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 8),
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8)),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: const BorderSide(
                          color: Color(0xFF1565C0), width: 2),
                    ),
                    filled: true,
                    fillColor: isNoMilk
                        ? Colors.grey[100]
                        : Colors.blue[50],
                    suffix: const Text('L',
                        style: TextStyle(
                            fontSize: 11, color: Colors.grey)),
                  ),
                  onChanged: (v) {
                    final qty = double.tryParse(v) ?? 0.0;
                    widget.onQuantityChanged(qty);
                  },
                ),
              ),
              const SizedBox(width: 8),
              // No Milk toggle
              GestureDetector(
                onTap: widget.onNoMilkToggle,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: isNoMilk
                        ? Colors.red.withOpacity(0.15)
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: isNoMilk
                          ? Colors.red.withOpacity(0.4)
                          : Colors.grey.withOpacity(0.3),
                    ),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        isNoMilk ? Icons.block : Icons.block_outlined,
                        size: 18,
                        color: isNoMilk ? Colors.red : Colors.grey,
                      ),
                      Text(
                        'No\nMilk',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 9,
                          color: isNoMilk ? Colors.red : Colors.grey,
                          fontWeight: isNoMilk
                              ? FontWeight.bold
                              : FontWeight.normal,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
