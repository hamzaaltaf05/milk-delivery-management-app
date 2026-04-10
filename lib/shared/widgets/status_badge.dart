import 'package:flutter/material.dart';

enum BadgeStatus { paid, partial, due, noMilk, delivered }

class StatusBadge extends StatelessWidget {
  final String status;
  final String? value;

  const StatusBadge({super.key, required this.status, this.value});

  @override
  Widget build(BuildContext context) {
    final config = _getConfig(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: config.$1.withOpacity(0.15),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: config.$1.withOpacity(0.4)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(config.$3, size: 12, color: config.$1),
          const SizedBox(width: 4),
          Text(
            value != null ? '${config.$2} · $value' : config.$2,
            style: TextStyle(
              color: config.$1,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  (Color, String, IconData) _getConfig(String status) {
    switch (status.toLowerCase()) {
      case 'paid':
        return (const Color(0xFF38523D), 'Paid', Icons.check_circle);
      case 'partial':
        return (const Color(0xFFF57F17), 'Partial', Icons.remove_circle);
      case 'due':
        return (const Color(0xFFC62828), 'Due', Icons.error);
      case 'no_milk':
        return (Colors.grey, 'No Milk', Icons.block);
      case 'delivered':
        return (const Color(0xFF7F121B), 'Delivered', Icons.local_shipping);
      default:
        return (Colors.grey, status, Icons.circle);
    }
  }
}
