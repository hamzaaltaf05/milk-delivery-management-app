import 'package:share_plus/share_plus.dart';
import '../../../app/database.dart';
import '../utils/formatters.dart';

class ShareService {
  static Future<void> shareBill({
    required Bill bill,
    required Customer customer,
    required Vendor vendor,
  }) async {
    final month = AppFormatters.formatDisplayMonth2(bill.month);
    final text = '''
*Milk Bill - $month*
Customer: ${customer.name}
─────────────────────────
Total Quantity:    ${AppFormatters.formatQty(bill.totalQty)}
Rate:              Rs. ${bill.amount / (bill.totalQty == 0 ? 1 : bill.totalQty)}/L
Amount:            ${AppFormatters.formatCurrency(bill.amount)}
Previous Balance:  ${AppFormatters.formatCurrency(bill.balanceBf)}
Payments Received: ${AppFormatters.formatCurrency(bill.paidAmount)}
*Grand Total Due:  ${AppFormatters.formatCurrency(bill.balanceCf)}*
─────────────────────────
${vendor.name}
${vendor.phone ?? ''}
${vendor.billFooter ?? ''}
''';
    await Share.share(text.trim(), subject: 'Milk Bill - $month');
  }

  static Future<void> shareText(String text, {String? subject}) async {
    await Share.share(text, subject: subject);
  }
}
