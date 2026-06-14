import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../providers/auth_provider.dart';
import '../../providers/customer_provider.dart';
import '../../models/customer.dart';
import '../../utils/app_theme.dart';
import '../../utils/app_routes.dart';

class CustomerListScreen extends StatefulWidget {
  const CustomerListScreen({super.key});
  @override
  State<CustomerListScreen> createState() => _CustomerListScreenState();
}

class _CustomerListScreenState extends State<CustomerListScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tab;
  final _searchCtrl = TextEditingController();
  final _currency = NumberFormat.currency(locale: 'en_IN', symbol: '₹');

  @override
  void initState() {
    super.initState();
    _tab = TabController(length: 3, vsync: this);
    // FIX: pass uid so data is scoped to this user
    final uid = context.read<AuthProvider>().userId ?? '';
    context.read<CustomerProvider>().loadCustomers(uid);
  }

  @override
  void dispose() { _tab.dispose(); _searchCtrl.dispose(); super.dispose(); }

  Color _statusColor(BalanceStatus s) {
    switch (s) {
      case BalanceStatus.paid: return AppTheme.paidGreen;
      case BalanceStatus.partial: return AppTheme.partialOrange;
      case BalanceStatus.overdue: return AppTheme.overdueRed;
    }
  }

  String _statusLabel(BalanceStatus s) {
    switch (s) {
      case BalanceStatus.paid: return 'Paid';
      case BalanceStatus.partial: return 'Partial';
      case BalanceStatus.overdue: return 'Overdue';
    }
  }

  Widget _buildCustomerCard(Customer c) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: CircleAvatar(
          backgroundColor: _statusColor(c.balanceStatus).withOpacity(0.15),
          child: Text(c.shopName.isNotEmpty ? c.shopName[0].toUpperCase() : '?',
              style: TextStyle(color: _statusColor(c.balanceStatus), fontWeight: FontWeight.bold)),
        ),
        title: Text(c.shopName, style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(c.ownerName, style: const TextStyle(fontSize: 12)),
          Text('📍 ${c.area} • 📱 ${c.mobile}', style: const TextStyle(fontSize: 11, color: Colors.grey)),
        ]),
        trailing: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.end, children: [
          Text(_currency.format(c.outstandingBalance),
              style: TextStyle(fontWeight: FontWeight.bold,
                  color: c.outstandingBalance > 0 ? AppTheme.overdueRed : AppTheme.paidGreen)),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: _statusColor(c.balanceStatus).withOpacity(0.12),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(_statusLabel(c.balanceStatus),
                style: TextStyle(fontSize: 11, color: _statusColor(c.balanceStatus), fontWeight: FontWeight.w600)),
          ),
        ]),
        onTap: () => Navigator.pushNamed(context, AppRoutes.customerDetail, arguments: c.id),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Customers'),
        bottom: TabBar(
          controller: _tab,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white60,
          indicatorColor: Colors.white,
          tabs: const [Tab(text: 'All'), Tab(text: 'Pending'), Tab(text: 'Paid')],
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              controller: _searchCtrl,
              decoration: const InputDecoration(hintText: 'Search by name, mobile, area...', prefixIcon: Icon(Icons.search)),
              onChanged: (v) => context.read<CustomerProvider>().setSearch(v),
            ),
          ),
          Expanded(
            child: Consumer<CustomerProvider>(
              builder: (context, provider, _) {
                if (provider.isLoading) return const Center(child: CircularProgressIndicator());
                final all = provider.customers;
                final pending = provider.getCustomersByStatus(BalanceStatus.partial) +
                    provider.getCustomersByStatus(BalanceStatus.overdue);
                final paid = provider.getCustomersByStatus(BalanceStatus.paid);
                return TabBarView(
                  controller: _tab,
                  children: [all, pending, paid].map((list) =>
                    list.isEmpty
                        ? const Center(child: Text('No customers found'))
                        : ListView.builder(itemCount: list.length, itemBuilder: (_, i) => _buildCustomerCard(list[i]))
                  ).toList(),
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.pushNamed(context, AppRoutes.customerForm, arguments: null),
        icon: const Icon(Icons.add),
        label: const Text('Add Customer'),
      ),
    );
  }
}
