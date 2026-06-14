import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import 'package:intl/intl.dart';
import '../../models/payment.dart';
import '../../models/customer.dart';
import '../../providers/auth_provider.dart';
import '../../providers/payment_provider.dart';
import '../../providers/customer_provider.dart';
import '../../utils/app_theme.dart';

class PaymentEntryScreen extends StatefulWidget {
  final String? customerId;
  const PaymentEntryScreen({super.key, this.customerId});
  @override
  State<PaymentEntryScreen> createState() => _PaymentEntryScreenState();
}

class _PaymentEntryScreenState extends State<PaymentEntryScreen> {
  Customer? _selectedCustomer;
  PaymentMethod _method = PaymentMethod.cash;
  DateTime _paymentDate = DateTime.now();
  final _amountCtrl = TextEditingController();
  final _refCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();
  bool _isSaving = false;
  final _currency = NumberFormat.currency(locale: 'en_IN', symbol: '₹');

  @override
  void initState() {
    super.initState();
    // FIX: pass uid so customers are scoped to this user
    final uid = context.read<AuthProvider>().userId ?? '';
    context.read<CustomerProvider>().loadCustomers(uid);
    if (widget.customerId != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final cp = context.read<CustomerProvider>();
        if (cp.customers.isEmpty) return;
        final found = cp.customers.firstWhere(
          (c) => c.id == widget.customerId,
          orElse: () => cp.customers.first,
        );
        setState(() => _selectedCustomer = found);
      });
    }
  }

  @override
  void dispose() { _amountCtrl.dispose(); _refCtrl.dispose(); _notesCtrl.dispose(); super.dispose(); }

  Future<void> _savePayment() async {
    if (_selectedCustomer == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please select a customer')));
      return;
    }
    final amount = double.tryParse(_amountCtrl.text);
    if (amount == null || amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Enter a valid amount')));
      return;
    }
    setState(() => _isSaving = true);
    final uid = context.read<AuthProvider>().userId ?? '';

    final payment = Payment(
      id: const Uuid().v4(),
      customerId: _selectedCustomer!.id,
      customerName: _selectedCustomer!.shopName,
      amount: amount,
      method: _method,
      referenceNumber: _refCtrl.text.trim().isEmpty ? null : _refCtrl.text.trim(),
      notes: _notesCtrl.text.trim().isEmpty ? null : _notesCtrl.text.trim(),
      paymentDate: _paymentDate,
      createdAt: DateTime.now(),
    );

    final pp = context.read<PaymentProvider>();
    final cp = context.read<CustomerProvider>();
    final success = await pp.addPayment(uid, payment); // FIX: pass uid
    if (success) {
      await cp.updateBalance(uid, _selectedCustomer!.id, 0, amount); // FIX: pass uid
    }

    setState(() => _isSaving = false);
    if (mounted) {
      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text('Payment of ${_currency.format(amount)} recorded!'),
            backgroundColor: AppTheme.primaryGreen));
        Navigator.pop(context);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Error saving payment'), backgroundColor: Colors.red));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Record Payment')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Consumer<CustomerProvider>(
            builder: (context, provider, _) => Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text('Customer', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppTheme.mediumGray)),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<Customer>(
                    value: _selectedCustomer,
                    hint: const Text('Select Customer'),
                    isExpanded: true,
                    decoration: const InputDecoration(prefixIcon: Icon(Icons.store_outlined)),
                    items: provider.customers.map((c) => DropdownMenuItem(
                      value: c,
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                        Text(c.shopName),
                        if (c.outstandingBalance > 0)
                          Text('Due: ${_currency.format(c.outstandingBalance)}',
                              style: const TextStyle(fontSize: 11, color: AppTheme.overdueRed)),
                      ]),
                    )).toList(),
                    onChanged: (v) => setState(() => _selectedCustomer = v),
                  ),
                  if (_selectedCustomer != null && _selectedCustomer!.outstandingBalance > 0)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(color: AppTheme.overdueRed.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
                        child: Row(children: [
                          const Icon(Icons.info_outline, size: 16, color: AppTheme.overdueRed), const SizedBox(width: 8),
                          Text('Outstanding: ${_currency.format(_selectedCustomer!.outstandingBalance)}',
                              style: const TextStyle(color: AppTheme.overdueRed, fontWeight: FontWeight.w600)),
                        ]),
                      ),
                    ),
                ]),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('Amount', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppTheme.mediumGray)),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _amountCtrl,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: AppTheme.primaryGreen),
                  decoration: const InputDecoration(
                    prefixText: '₹ ',
                    prefixStyle: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: AppTheme.primaryGreen),
                    hintText: '0.00',
                  ),
                ),
                if (_selectedCustomer != null && _selectedCustomer!.outstandingBalance > 0)
                  TextButton(
                    onPressed: () => _amountCtrl.text = _selectedCustomer!.outstandingBalance.toStringAsFixed(2),
                    child: Text('Pay full due: ${_currency.format(_selectedCustomer!.outstandingBalance)}'),
                  ),
              ]),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('Payment Method', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppTheme.mediumGray)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: PaymentMethod.values.map((m) => ChoiceChip(
                    label: Text('${m.icon} ${m.displayName}'),
                    selected: _method == m,
                    selectedColor: AppTheme.primaryGreen.withOpacity(0.2),
                    onSelected: (_) => setState(() => _method = m),
                  )).toList(),
                ),
                if (_method != PaymentMethod.cash) ...[
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _refCtrl,
                    decoration: const InputDecoration(labelText: 'Reference / UTR Number', prefixIcon: Icon(Icons.tag_outlined)),
                  ),
                ],
              ]),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: ListTile(
              leading: const Icon(Icons.calendar_today, color: AppTheme.primaryGreen),
              title: const Text('Payment Date'),
              subtitle: Text(DateFormat('EEEE, d MMMM yyyy').format(_paymentDate)),
              trailing: const Icon(Icons.chevron_right),
              onTap: () async {
                final picked = await showDatePicker(context: context, initialDate: _paymentDate,
                    firstDate: DateTime(2020), lastDate: DateTime.now());
                if (picked != null) setState(() => _paymentDate = picked);
              },
            ),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _notesCtrl,
            decoration: const InputDecoration(labelText: 'Notes (Optional)', prefixIcon: Icon(Icons.note_outlined)),
            maxLines: 2,
          ),
          const SizedBox(height: 24),
          ElevatedButton(
            onPressed: _isSaving ? null : _savePayment,
            child: _isSaving
                ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                : const Text('Save Payment'),
          ),
          const SizedBox(height: 40),
        ],
      ),
    );
  }
}
