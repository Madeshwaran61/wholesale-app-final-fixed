import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../models/customer.dart';
import '../../models/sale.dart';
import '../../models/payment.dart';
import '../../providers/auth_provider.dart';
import '../../providers/customer_provider.dart';
import '../../providers/sale_provider.dart';
import '../../providers/payment_provider.dart';
import '../../utils/app_theme.dart';
import '../../utils/app_routes.dart';

class CustomerDetailScreen extends StatefulWidget {
  final String customerId;
  const CustomerDetailScreen({super.key, required this.customerId});
  @override
  State<CustomerDetailScreen> createState() => _CustomerDetailScreenState();
}

class _CustomerDetailScreenState extends State<CustomerDetailScreen>
    with SingleTickerProviderStateMixin {
  Customer? _customer;
  List<Sale> _sales = [];
  List<Payment> _payments = [];
  bool _isLoading = true;
  late TabController _tab;
  final _currency = NumberFormat.currency(locale: 'en_IN', symbol: '₹');

  @override
  void initState() {
    super.initState();
    _tab = TabController(length: 3, vsync: this);
    _load();
  }

  @override
  void dispose() { _tab.dispose(); super.dispose(); }

  Future<void> _load() async {
    setState(() => _isLoading = true);
    final uid = context.read<AuthProvider>().userId ?? '';
    // FIX: pass uid to all three provider calls
    _customer = await context.read<CustomerProvider>().getCustomer(uid, widget.customerId);
    _sales = await context.read<SaleProvider>().getSalesForCustomer(uid, widget.customerId);
    _payments = await context.read<PaymentProvider>().getPaymentsForCustomer(uid, widget.customerId);
    if (mounted) setState(() => _isLoading = false);
  }

  Color _statusColor(BalanceStatus s) {
    switch (s) {
      case BalanceStatus.paid: return AppTheme.paidGreen;
      case BalanceStatus.partial: return AppTheme.partialOrange;
      case BalanceStatus.overdue: return AppTheme.overdueRed;
    }
  }

  void _sendWhatsApp(Customer c) async {
    final msg = Uri.encodeComponent('Hello ${c.shopName},\n\nYour pending balance is ${_currency.format(c.outstandingBalance)}.\n\nPlease make the payment.\n\nThank you.');
    final url = Uri.parse('https://wa.me/91${c.mobile}?text=$msg');
    if (await canLaunchUrl(url)) launchUrl(url, mode: LaunchMode.externalApplication);
  }

  void _sendSMS(Customer c) async {
    final msg = Uri.encodeComponent('Dear ${c.shopName}, You have an outstanding balance of ${_currency.format(c.outstandingBalance)}. Kindly make the payment at the earliest. Thank you.');
    final url = Uri.parse('sms:${c.mobile}?body=$msg');
    if (await canLaunchUrl(url)) launchUrl(url);
  }

  void _callCustomer(Customer c) async {
    final url = Uri.parse('tel:${c.mobile}');
    if (await canLaunchUrl(url)) launchUrl(url);
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    if (_customer == null) return const Scaffold(body: Center(child: Text('Customer not found')));
    final c = _customer!;
    return Scaffold(
      appBar: AppBar(
        title: Text(c.shopName),
        actions: [
          IconButton(icon: const Icon(Icons.edit), onPressed: () async {
            await Navigator.pushNamed(context, AppRoutes.customerForm, arguments: c);
            _load();
          }),
        ],
      ),
      body: Column(
        children: [
          _buildHeader(c),
          _buildActionButtons(c),
          TabBar(
            controller: _tab,
            labelColor: AppTheme.primaryGreen,
            unselectedLabelColor: Colors.grey,
            indicatorColor: AppTheme.primaryGreen,
            tabs: const [Tab(text: 'Info'), Tab(text: 'Sales'), Tab(text: 'Payments')],
          ),
          Expanded(child: TabBarView(controller: _tab, children: [
            _buildInfoTab(c), _buildSalesTab(), _buildPaymentsTab(),
          ])),
        ],
      ),
      floatingActionButton: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          FloatingActionButton.small(
            heroTag: 'payment',
            onPressed: () async {
              await Navigator.pushNamed(context, AppRoutes.paymentEntry, arguments: c.id);
              _load();
            },
            backgroundColor: AppTheme.partialOrange,
            child: const Icon(Icons.payment),
          ),
          const SizedBox(height: 8),
          FloatingActionButton.extended(
            heroTag: 'sale',
            onPressed: () async {
              await Navigator.pushNamed(context, AppRoutes.salesEntry, arguments: c.id);
              _load();
            },
            icon: const Icon(Icons.add_shopping_cart),
            label: const Text('New Sale'),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader(Customer c) {
    final sc = _statusColor(c.balanceStatus);
    return Container(
      padding: const EdgeInsets.all(16),
      color: sc.withOpacity(0.05),
      child: Row(
        children: [
          CircleAvatar(radius: 30, backgroundColor: sc.withOpacity(0.15),
              child: Text(c.shopName.isNotEmpty ? c.shopName[0].toUpperCase() : '?', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: sc))),
          const SizedBox(width: 16),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(c.shopName, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            Text(c.ownerName, style: TextStyle(color: Colors.grey[600])),
            Text('📍 ${c.area}', style: const TextStyle(fontSize: 12)),
          ])),
          Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Text(_currency.format(c.outstandingBalance),
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: sc)),
            Text('Outstanding', style: TextStyle(fontSize: 11, color: Colors.grey[500])),
          ]),
        ],
      ),
    );
  }

  Widget _buildActionButtons(Customer c) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
      child: Row(children: [
        _actionBtn(Icons.phone, 'Call', Colors.blue, () => _callCustomer(c)),
        const SizedBox(width: 8),
        _actionBtn(Icons.message, 'SMS', Colors.orange, () => _sendSMS(c)),
        const SizedBox(width: 8),
        _actionBtn(Icons.chat, 'WhatsApp', const Color(0xFF25D366), () => _sendWhatsApp(c)),
      ]),
    );
  }

  Widget _actionBtn(IconData icon, String label, Color color, VoidCallback onTap) {
    return Expanded(child: OutlinedButton.icon(
      onPressed: onTap,
      icon: Icon(icon, size: 16, color: color),
      label: Text(label, style: TextStyle(fontSize: 12, color: color)),
      style: OutlinedButton.styleFrom(side: BorderSide(color: color.withOpacity(0.4)), padding: const EdgeInsets.symmetric(vertical: 8)),
    ));
  }

  Widget _buildInfoTab(Customer c) {
    return ListView(padding: const EdgeInsets.all(16), children: [
      _infoCard('Financial Summary', [
        _infoRow('Total Sales', _currency.format(c.totalSales), AppTheme.primaryGreen),
        _infoRow('Total Paid', _currency.format(c.totalPaid), AppTheme.paidGreen),
        _infoRow('Outstanding', _currency.format(c.outstandingBalance),
            c.outstandingBalance > 0 ? AppTheme.overdueRed : AppTheme.paidGreen),
      ]),
      const SizedBox(height: 12),
      _infoCard('Contact Details', [
        _infoRow('Mobile', c.mobile),
        if (c.alternateMobile != null) _infoRow('Alt. Mobile', c.alternateMobile!),
        _infoRow('Area', c.area),
        _infoRow('Address', c.address),
        if (c.gstNumber != null) _infoRow('GST', c.gstNumber!),
        if (c.notes != null) _infoRow('Notes', c.notes!),
      ]),
    ]);
  }

  Widget _infoCard(String title, List<Widget> children) => Card(
    child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
      const Divider(), ...children,
    ])),
  );

  Widget _infoRow(String label, String value, [Color? valueColor]) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
      Text(label, style: TextStyle(color: Colors.grey[600], fontSize: 13)),
      Flexible(child: Text(value, style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: valueColor), textAlign: TextAlign.right)),
    ]),
  );

  Widget _buildSalesTab() {
    if (_sales.isEmpty) return const Center(child: Text('No sales recorded'));
    return ListView.builder(
      padding: const EdgeInsets.all(12), itemCount: _sales.length,
      itemBuilder: (_, i) {
        final s = _sales[i];
        return Card(
          margin: const EdgeInsets.only(bottom: 8),
          child: ListTile(
            leading: const CircleAvatar(backgroundColor: Color(0xFFE8F5E9),
                child: Icon(Icons.receipt_long, color: AppTheme.primaryGreen, size: 20)),
            title: Text(DateFormat('dd MMM yyyy').format(s.saleDate), style: const TextStyle(fontWeight: FontWeight.w600)),
            subtitle: Text('${s.items.length} item(s)'),
            trailing: Text(_currency.format(s.netAmount),
                style: const TextStyle(fontWeight: FontWeight.bold, color: AppTheme.primaryGreen)),
          ),
        );
      },
    );
  }

  Widget _buildPaymentsTab() {
    if (_payments.isEmpty) return const Center(child: Text('No payments recorded'));
    return ListView.builder(
      padding: const EdgeInsets.all(12), itemCount: _payments.length,
      itemBuilder: (_, i) {
        final p = _payments[i];
        return Card(
          margin: const EdgeInsets.only(bottom: 8),
          child: ListTile(
            leading: CircleAvatar(backgroundColor: AppTheme.paidGreen.withOpacity(0.1),
                child: const Icon(Icons.payment, color: AppTheme.paidGreen, size: 20)),
            title: Text(DateFormat('dd MMM yyyy').format(p.paymentDate), style: const TextStyle(fontWeight: FontWeight.w600)),
            subtitle: Text('${p.method.icon} ${p.method.displayName}${p.referenceNumber != null ? ' • ${p.referenceNumber}' : ''}'),
            trailing: Text(_currency.format(p.amount),
                style: const TextStyle(fontWeight: FontWeight.bold, color: AppTheme.paidGreen)),
          ),
        );
      },
    );
  }
}
