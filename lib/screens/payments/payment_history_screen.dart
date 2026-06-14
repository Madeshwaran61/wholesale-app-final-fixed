import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../models/payment.dart';
import '../../providers/payment_provider.dart';
import '../../utils/app_theme.dart';

class PaymentHistoryScreen extends StatefulWidget {
  const PaymentHistoryScreen({super.key});
  @override
  State<PaymentHistoryScreen> createState() => _PaymentHistoryScreenState();
}

class _PaymentHistoryScreenState extends State<PaymentHistoryScreen> {
  final _currency = NumberFormat.currency(locale: 'en_IN', symbol: '₹');
  String _searchQuery = '';
  PaymentMethod? _filterMethod;

  // No initState load needed — real-time stream keeps data live

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Payment History')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              decoration: const InputDecoration(
                hintText: 'Search by customer...',
                prefixIcon: Icon(Icons.search),
              ),
              onChanged: (v) =>
                  setState(() => _searchQuery = v.toLowerCase()),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  FilterChip(
                    label: const Text('All'),
                    selected: _filterMethod == null,
                    onSelected: (_) =>
                        setState(() => _filterMethod = null),
                  ),
                  const SizedBox(width: 8),
                  ...PaymentMethod.values.map((m) => Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: FilterChip(
                          label: Text('${m.icon} ${m.displayName}'),
                          selected: _filterMethod == m,
                          onSelected: (_) => setState(() =>
                              _filterMethod =
                                  _filterMethod == m ? null : m),
                        ),
                      )),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: Consumer<PaymentProvider>(
              builder: (context, provider, _) {
                if (provider.isLoading) {
                  return const Center(child: CircularProgressIndicator());
                }
                var payments = provider.payments;
                if (_searchQuery.isNotEmpty) {
                  payments = payments
                      .where((p) => p.customerName
                          .toLowerCase()
                          .contains(_searchQuery))
                      .toList();
                }
                if (_filterMethod != null) {
                  payments = payments
                      .where((p) => p.method == _filterMethod)
                      .toList();
                }

                if (payments.isEmpty) {
                  return const Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.payment_outlined,
                            size: 64, color: Colors.grey),
                        SizedBox(height: 16),
                        Text('No payments found',
                            style: TextStyle(
                                color: Colors.grey, fontSize: 16)),
                      ],
                    ),
                  );
                }

                final total =
                    payments.fold(0.0, (sum, p) => sum + p.amount);
                return Column(
                  children: [
                    Container(
                      margin: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 4),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 10),
                      decoration: BoxDecoration(
                        color: AppTheme.paidGreen.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('${payments.length} Payments',
                              style: const TextStyle(
                                  fontWeight: FontWeight.w600)),
                          Text(_currency.format(total),
                              style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: AppTheme.paidGreen,
                                  fontSize: 16)),
                        ],
                      ),
                    ),
                    Expanded(
                      child: ListView.builder(
                        padding:
                            const EdgeInsets.symmetric(horizontal: 12),
                        itemCount: payments.length,
                        itemBuilder: (_, i) {
                          final p = payments[i];
                          return Card(
                            margin: const EdgeInsets.only(bottom: 8),
                            child: ListTile(
                              leading: CircleAvatar(
                                backgroundColor:
                                    AppTheme.paidGreen.withOpacity(0.1),
                                child: Text(p.method.icon,
                                    style:
                                        const TextStyle(fontSize: 18)),
                              ),
                              title: Text(p.customerName,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w600)),
                              subtitle: Column(
                                crossAxisAlignment:
                                    CrossAxisAlignment.start,
                                children: [
                                  Text(
                                      '${p.method.displayName} • ${DateFormat('dd MMM yyyy').format(p.paymentDate)}'),
                                  if (p.referenceNumber != null)
                                    Text('Ref: ${p.referenceNumber}',
                                        style: const TextStyle(
                                            fontSize: 11)),
                                  if (p.notes != null &&
                                      p.notes!.isNotEmpty)
                                    Text(p.notes!,
                                        style: const TextStyle(
                                            fontSize: 11,
                                            color: Colors.grey)),
                                ],
                              ),
                              trailing: Text(
                                _currency.format(p.amount),
                                style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: AppTheme.paidGreen,
                                    fontSize: 15),
                              ),
                              isThreeLine: p.referenceNumber != null ||
                                  (p.notes != null &&
                                      p.notes!.isNotEmpty),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
