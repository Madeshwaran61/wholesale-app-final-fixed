import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/customer.dart';

class CommunicationService {
  static const String _defaultSmsTemplate =
      'Dear {shopName},\n\nYou have an outstanding balance of ₹{amount}.\n\nKindly make the payment at the earliest.\n\nThank you.';

  static const String _defaultWhatsAppTemplate =
      'Hello {shopName},\n\nYour pending balance is ₹{amount}.\n\nPlease make the payment at the earliest.\n\nThank you for your business! 🙏';

  /// Send SMS using native SMS app
  static Future<bool> sendSMS({
    required String phone,
    required String message,
  }) async {
    final uri = Uri(scheme: 'sms', path: phone, queryParameters: {'body': message});
    try {
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri);
        return true;
      }
    } catch (e) {
      debugPrint('SMS Error: $e');
    }
    return false;
  }

  /// Open WhatsApp with pre-filled message
  static Future<bool> sendWhatsApp({
    required String phone,
    required String message,
  }) async {
    final cleanPhone = phone.replaceAll(RegExp(r'[^0-9]'), '');
    final internationalPhone = cleanPhone.startsWith('91') ? cleanPhone : '91$cleanPhone';
    final encoded = Uri.encodeComponent(message);

    // Try WhatsApp business first, then regular
    final uris = [
      Uri.parse('whatsapp://send?phone=$internationalPhone&text=$encoded'),
      Uri.parse('https://wa.me/$internationalPhone?text=$encoded'),
    ];

    for (final uri in uris) {
      try {
        if (await canLaunchUrl(uri)) {
          await launchUrl(uri, mode: LaunchMode.externalApplication);
          return true;
        }
      } catch (e) {
        debugPrint('WhatsApp attempt failed: $e');
      }
    }
    return false;
  }

  /// Build payment reminder SMS message
  static String buildSmsMessage(Customer customer, {String? template}) {
    final msg = template ?? _defaultSmsTemplate;
    return msg
        .replaceAll('{shopName}', customer.shopName)
        .replaceAll('{ownerName}', customer.ownerName)
        .replaceAll('{amount}', customer.outstandingBalance.toStringAsFixed(2))
        .replaceAll('{mobile}', customer.mobile);
  }

  /// Build payment reminder WhatsApp message
  static String buildWhatsAppMessage(Customer customer, {String? template}) {
    final msg = template ?? _defaultWhatsAppTemplate;
    return msg
        .replaceAll('{shopName}', customer.shopName)
        .replaceAll('{ownerName}', customer.ownerName)
        .replaceAll('{amount}', customer.outstandingBalance.toStringAsFixed(2))
        .replaceAll('{mobile}', customer.mobile);
  }

  /// Call a customer
  static Future<bool> callCustomer(String phone) async {
    final uri = Uri(scheme: 'tel', path: phone);
    try {
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri);
        return true;
      }
    } catch (e) {
      debugPrint('Call Error: $e');
    }
    return false;
  }

  /// Show reminder options bottom sheet
  static void showReminderOptions(BuildContext context, Customer customer) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Send Reminder to ${customer.shopName}',
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            const SizedBox(height: 6),
            Text('Outstanding: ₹${customer.outstandingBalance.toStringAsFixed(2)}',
                style: const TextStyle(color: Colors.grey)),
            const SizedBox(height: 20),
            ListTile(
              leading: const CircleAvatar(
                backgroundColor: Color(0xFF25D366),
                child: Icon(Icons.chat, color: Colors.white, size: 20),
              ),
              title: const Text('Send via WhatsApp', style: TextStyle(fontWeight: FontWeight.w600)),
              subtitle: const Text('Open WhatsApp with reminder message'),
              onTap: () async {
                Navigator.pop(ctx);
                final msg = buildWhatsAppMessage(customer);
                final success = await sendWhatsApp(phone: customer.mobile, message: msg);
                if (!success) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('WhatsApp not installed or failed to open')),
                  );
                }
              },
            ),
            const Divider(),
            ListTile(
              leading: const CircleAvatar(
                backgroundColor: Colors.blue,
                child: Icon(Icons.sms, color: Colors.white, size: 20),
              ),
              title: const Text('Send via SMS', style: TextStyle(fontWeight: FontWeight.w600)),
              subtitle: const Text('Open SMS app with reminder message'),
              onTap: () async {
                Navigator.pop(ctx);
                final msg = buildSmsMessage(customer);
                final success = await sendSMS(phone: customer.mobile, message: msg);
                if (!success) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('SMS app failed to open')),
                  );
                }
              },
            ),
            const Divider(),
            ListTile(
              leading: const CircleAvatar(
                backgroundColor: Colors.orange,
                child: Icon(Icons.call, color: Colors.white, size: 20),
              ),
              title: const Text('Call Customer', style: TextStyle(fontWeight: FontWeight.w600)),
              subtitle: Text(customer.mobile),
              onTap: () async {
                Navigator.pop(ctx);
                await callCustomer(customer.mobile);
              },
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}
