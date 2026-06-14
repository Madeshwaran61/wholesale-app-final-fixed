import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/sale.dart';
import '../utils/app_theme.dart';

class RecentTransactionTile extends StatelessWidget {
  final Sale sale;

  const RecentTransactionTile({super.key, required this.sale});

  @override
  Widget build(BuildContext context) {
    final currency = NumberFormat.currency(locale: 'en_IN', symbol: '₹');
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: AppTheme.primaryGreen.withOpacity(0.1),
          child: const Icon(Icons.receipt_long, color: AppTheme.primaryGreen, size: 20),
        ),
        title: Text(sale.customerName, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
        subtitle: Text(
          DateFormat('dd MMM yyyy').format(sale.saleDate),
          style: const TextStyle(fontSize: 12),
        ),
        trailing: Text(
          currency.format(sale.netAmount),
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            color: AppTheme.primaryGreen,
            fontSize: 14,
          ),
        ),
      ),
    );
  }
}
