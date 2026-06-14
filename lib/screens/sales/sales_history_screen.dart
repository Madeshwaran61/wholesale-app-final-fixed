import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../models/sale.dart';
import '../../providers/sale_provider.dart';
import '../../utils/app_theme.dart';

class SalesHistoryScreen extends StatefulWidget {
  const SalesHistoryScreen({super.key});
  @override
  State<SalesHistoryScreen> createState() => _SalesHistoryScreenState();
}

class _SalesHistoryScreenState extends State<SalesHistoryScreen> {
  final _currency = NumberFormat.currency(locale: 'en_IN', symbol: '₹');
  String _searchQuery = '';
  DateTimeRange? _dateRange;

  // No initState load needed — real-time stream keeps data live

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Sales History'),
        actions: [
          IconButton(
            icon: const Icon(Icons.date_range),
            onPressed: _pickDateRange,
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              decoration: const InputDecoration(
                hintText: 'Search by customer or product...',
                prefixIcon: Icon(Icons.search),
              ),
              onChanged: (v) => setState(() => _searchQuery = v.toLowerCase()),
            ),
          ),
          if (_dateRange != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              child: Row(
                children: [
                  Chip(
                    label: Text(
                      '${DateFormat('d MMM').format(_dateRange!.start)} – ${DateFormat('d MMM yyyy').format(_dateRange!.end)}',
                      style: const TextStyle(fontSize: 12),
                    ),
                    deleteIcon: const Icon(Icons.close, size: 16),
                    onDeleted: () => setState(() => _dateRange = null),
                  ),
                ],
              ),
            ),
          Expanded(
            child: Consumer<SaleProvider>(
              builder: (context, provider, _) {
                var sales = provider.sales;
                if (_searchQuery.isNotEmpty) {
                  sales = sales
                      .where((s) =>
                          s.customerName
                              .toLowerCase()
                              .contains(_searchQuery) ||
                          s.items.any((i) => i.productName
                              .toLowerCase()
                              .contains(_searchQuery)))
                      .toList();
                }
                if (_dateRange != null) {
                  sales = sales
                      .where((s) =>
                          s.saleDate.isAfter(_dateRange!.start
                              .subtract(const Duration(days: 1))) &&
                          s.saleDate.isBefore(
                              _dateRange!.end.add(const Duration(days: 1))))
                      .toList();
                }

                if (provider.isLoading) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (sales.isEmpty) {
                  return const Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.receipt_long_outlined,
                            size: 64, color: Colors.grey),
                        SizedBox(height: 16),
                        Text('No sales found',
                            style:
                                TextStyle(color: Colors.grey, fontSize: 16)),
                      ],
                    ),
                  );
                }

                final total =
                    sales.fold(0.0, (sum, s) => sum + s.netAmount);
                return Column(
                  children: [
                    Container(
                      margin: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 4),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 10),
                      decoration: BoxDecoration(
                        color: AppTheme.primaryGreen.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('${sales.length} Transactions',
                              style: const TextStyle(
                                  fontWeight: FontWeight.w600)),
                          Text(_currency.format(total),
                              style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: AppTheme.primaryGreen,
                                  fontSize: 16)),
                        ],
                      ),
                    ),
                    Expanded(
                      child: ListView.builder(
                        padding:
                            const EdgeInsets.symmetric(horizontal: 12),
                        itemCount: sales.length,
                        itemBuilder: (_, i) =>
                            _SaleTile(sale: sales[i], currency: _currency),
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

  void _pickDateRange() async {
    final range = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      initialDateRange: _dateRange,
    );
    if (range != null) setState(() => _dateRange = range);
  }
}

class _SaleTile extends StatelessWidget {
  final Sale sale;
  final NumberFormat currency;
  const _SaleTile({required this.sale, required this.currency});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ExpansionTile(
        leading: CircleAvatar(
          backgroundColor: AppTheme.primaryGreen.withOpacity(0.1),
          child: const Icon(Icons.receipt_long,
              color: AppTheme.primaryGreen, size: 20),
        ),
        title: Text(sale.customerName,
            style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Text(DateFormat('dd MMM yyyy').format(sale.saleDate)),
        trailing: Text(
          currency.format(sale.netAmount),
          style: const TextStyle(
              fontWeight: FontWeight.bold,
              color: AppTheme.primaryGreen,
              fontSize: 15),
        ),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: Column(
              children: [
                ...sale.items.map((item) => Padding(
                      padding: const EdgeInsets.symmetric(vertical: 3),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                              '${item.productName} × ${item.quantity} ${item.unitType}',
                              style: const TextStyle(fontSize: 13)),
                          Text(currency.format(item.total),
                              style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600)),
                        ],
                      ),
                    )),
                if (sale.discountAmount > 0) ...[
                  const Divider(),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Discount',
                          style: TextStyle(color: Colors.orange)),
                      Text('- ${currency.format(sale.discountAmount)}',
                          style:
                              const TextStyle(color: Colors.orange)),
                    ],
                  ),
                ],
                const Divider(),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Net Total',
                        style: TextStyle(fontWeight: FontWeight.bold)),
                    Text(currency.format(sale.netAmount),
                        style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            color: AppTheme.primaryGreen)),
                  ],
                ),
                if (sale.remarks != null && sale.remarks!.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Row(
                      children: [
                        const Icon(Icons.note_outlined,
                            size: 14, color: Colors.grey),
                        const SizedBox(width: 4),
                        Expanded(
                            child: Text(sale.remarks!,
                                style: const TextStyle(
                                    fontSize: 12,
                                    color: Colors.grey))),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
