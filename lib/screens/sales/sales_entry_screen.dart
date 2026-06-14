import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import 'package:intl/intl.dart';
import '../../models/sale.dart';
import '../../models/payment.dart';
import '../../models/product.dart';
import '../../models/customer.dart';
import '../../providers/auth_provider.dart';
import '../../providers/sale_provider.dart';
import '../../providers/payment_provider.dart';
import '../../providers/product_provider.dart';
import '../../providers/customer_provider.dart';
import '../../utils/app_theme.dart';

class SalesEntryScreen extends StatefulWidget {
  final String? customerId;
  const SalesEntryScreen({super.key, this.customerId});
  @override
  State<SalesEntryScreen> createState() => _SalesEntryScreenState();
}

class _SalesEntryScreenState extends State<SalesEntryScreen> {
  Customer? _selectedCustomer;
  DateTime _saleDate = DateTime.now();
  DateTime _paymentDate = DateTime.now();
  final _remarksCtrl = TextEditingController();
  final _discountCtrl = TextEditingController(text: '0');
  final _paidAmountCtrl = TextEditingController(text: '0');
  final List<_CartItem> _cartItems = [];
  bool _isSaving = false;
  bool _recordPayment = false; // toggle for payment section
  PaymentMethod _paymentMethod = PaymentMethod.cash;
  final _refCtrl = TextEditingController();
  final _currency = NumberFormat.currency(locale: 'en_IN', symbol: '₹');

  @override
  void initState() {
    super.initState();
    // FIX: pass uid so products/customers are scoped to this user
    final uid = context.read<AuthProvider>().userId ?? '';
    context.read<ProductProvider>().loadProducts(uid);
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
  void dispose() {
    _remarksCtrl.dispose(); _discountCtrl.dispose();
    _paidAmountCtrl.dispose(); _refCtrl.dispose();
    super.dispose();
  }

  double get _subtotal => _cartItems.fold(0, (sum, i) => sum + i.total);
  double get _discount => double.tryParse(_discountCtrl.text) ?? 0;
  double get _grandTotal => (_subtotal - _discount).clamp(0, double.infinity);
  double get _paidAmount => _recordPayment
      ? (double.tryParse(_paidAmountCtrl.text) ?? 0).clamp(0, _grandTotal)
      : 0;
  double get _dueAmount => (_grandTotal - _paidAmount).clamp(0, double.infinity);

  void _addProduct(Product product) {
    final idx = _cartItems.indexWhere((i) => i.product.id == product.id);
    if (idx != -1) {
      setState(() => _cartItems[idx].quantity += 1);
    } else {
      setState(() => _cartItems.add(_CartItem(product: product, quantity: 1, rate: product.sellingPrice)));
    }
  }

  Future<void> _saveSale() async {
    if (_selectedCustomer == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please select a customer')));
      return;
    }
    if (_cartItems.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Add at least one product')));
      return;
    }
    setState(() => _isSaving = true);

    final uid = context.read<AuthProvider>().userId ?? '';
    final saleId = const Uuid().v4();
    final now = DateTime.now();

    final sale = Sale(
      id: saleId,
      customerId: _selectedCustomer!.id,
      customerName: _selectedCustomer!.shopName,
      items: _cartItems.map((item) => SaleItem(
        productId: item.product.id,
        productName: item.product.name,
        unitType: item.product.unitType,
        quantity: item.quantity,
        rate: item.rate,
        total: item.total,
      )).toList(),
      totalAmount: _subtotal,
      discountAmount: _discount,
      netAmount: _grandTotal,
      remarks: _remarksCtrl.text.trim().isEmpty ? null : _remarksCtrl.text.trim(),
      saleDate: _saleDate,
      createdAt: now,
    );

    final saleProvider = context.read<SaleProvider>();
    final customerProvider = context.read<CustomerProvider>();
    final productProvider = context.read<ProductProvider>();
    final paymentProvider = context.read<PaymentProvider>();

    final success = await saleProvider.addSale(uid, sale);
    if (success) {
      // Update customer balance: add sale amount, credit paid amount immediately
      await customerProvider.updateBalance(uid, _selectedCustomer!.id, _grandTotal, _paidAmount);

      // Reduce stock for each product sold
      for (final item in _cartItems) {
        await productProvider.reduceStock(uid, item.product.id, item.quantity);
      }

      // If payment was recorded at time of sale, save it as a Payment record
      if (_recordPayment && _paidAmount > 0) {
        final payment = Payment(
          id: const Uuid().v4(),
          customerId: _selectedCustomer!.id,
          customerName: _selectedCustomer!.shopName,
          amount: _paidAmount,
          method: _paymentMethod,
          referenceNumber: _refCtrl.text.trim().isEmpty ? null : _refCtrl.text.trim(),
          notes: 'Paid at time of sale',
          paymentDate: _paymentDate,
          createdAt: now,
        );
        await paymentProvider.addPayment(uid, payment);
      }
    }

    setState(() => _isSaving = false);

    if (mounted) {
      if (success) {
        final msg = _paidAmount > 0
            ? 'Sale saved! Paid: ${_currency.format(_paidAmount)}  Due: ${_currency.format(_dueAmount)}'
            : 'Sale saved! Total due: ${_currency.format(_grandTotal)}';
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(msg), backgroundColor: AppTheme.primaryGreen));
        Navigator.pop(context);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Error saving sale'), backgroundColor: Colors.red));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('New Sale'),
        actions: [
          TextButton(
            onPressed: _isSaving ? null : _saveSale,
            child: const Text('SAVE SALE', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15)),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                _buildCustomerSelector(),
                const SizedBox(height: 16),
                _buildDateSelector(),
                const SizedBox(height: 16),
                _buildProductPicker(),
                const SizedBox(height: 16),
                if (_cartItems.isNotEmpty) ...[
                  _buildCart(),
                  const SizedBox(height: 16),
                  _buildSummary(),
                  const SizedBox(height: 16),
                  _buildPaymentSection(),
                  const SizedBox(height: 16),
                ],
                TextFormField(
                  controller: _remarksCtrl,
                  decoration: const InputDecoration(labelText: 'Remarks (Optional)', prefixIcon: Icon(Icons.note_outlined)),
                  maxLines: 2,
                ),
                const SizedBox(height: 80),
              ],
            ),
          ),
          if (_cartItems.isNotEmpty)
            Container(
              padding: const EdgeInsets.all(16),
              decoration: const BoxDecoration(
                color: AppTheme.primaryGreen,
                boxShadow: [BoxShadow(color: Colors.black26, blurRadius: 8, offset: Offset(0, -2))],
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(
                        _recordPayment && _paidAmount > 0
                            ? 'Due: ${_currency.format(_dueAmount)}'
                            : 'Total Amount',
                        style: const TextStyle(color: Colors.white70, fontSize: 12),
                      ),
                      Text(_currency.format(_grandTotal),
                          style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold)),
                    ]),
                  ),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.white, foregroundColor: AppTheme.primaryGreen,
                        minimumSize: const Size(130, 48)),
                    onPressed: _isSaving ? null : _saveSale,
                    icon: _isSaving
                        ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2))
                        : const Icon(Icons.save),
                    label: const Text('Save Sale', style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildCustomerSelector() {
    return Consumer<CustomerProvider>(
      builder: (context, provider, _) {
        return Card(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Customer', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppTheme.mediumGray)),
              const SizedBox(height: 8),
              DropdownButtonFormField<Customer>(
                value: _selectedCustomer,
                hint: const Text('Select Customer'),
                isExpanded: true,
                decoration: const InputDecoration(prefixIcon: Icon(Icons.store_outlined), contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8)),
                items: provider.customers.map((c) => DropdownMenuItem(
                  value: c,
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                    Text('${c.shopName} (${c.area})', overflow: TextOverflow.ellipsis),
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
                  child: Row(children: [
                    const Icon(Icons.info_outline, size: 16, color: AppTheme.overdueRed),
                    const SizedBox(width: 6),
                    Text('Outstanding: ${_currency.format(_selectedCustomer!.outstandingBalance)}',
                        style: const TextStyle(color: AppTheme.overdueRed, fontWeight: FontWeight.w600, fontSize: 13)),
                  ]),
                ),
            ]),
          ),
        );
      },
    );
  }

  Widget _buildDateSelector() {
    return Card(
      child: ListTile(
        leading: const Icon(Icons.calendar_today, color: AppTheme.primaryGreen),
        title: const Text('Sale Date'),
        subtitle: Text(DateFormat('EEEE, d MMMM yyyy').format(_saleDate)),
        trailing: const Icon(Icons.chevron_right),
        onTap: () async {
          final picked = await showDatePicker(context: context, initialDate: _saleDate,
              firstDate: DateTime.now().subtract(const Duration(days: 365)), lastDate: DateTime.now());
          if (picked != null) setState(() => _saleDate = picked);
        },
      ),
    );
  }

  Widget _buildProductPicker() {
    return Consumer<ProductProvider>(
      builder: (context, provider, _) {
        final products = provider.products;
        return Card(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Add Products', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppTheme.mediumGray)),
              const SizedBox(height: 8),
              if (products.isEmpty)
                const Text('No products added yet. Go to Products to add.', style: TextStyle(color: Colors.grey))
              else
                Wrap(
                  spacing: 8, runSpacing: 8,
                  children: products.map((p) => ActionChip(
                    avatar: const Icon(Icons.add, size: 16),
                    label: Text('${p.name} (${_currency.format(p.sellingPrice)})'),
                    onPressed: () => _addProduct(p),
                  )).toList(),
                ),
            ]),
          ),
        );
      },
    );
  }

  Widget _buildCart() {
    return Card(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Padding(padding: EdgeInsets.all(12),
            child: Text('Items', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppTheme.mediumGray))),
        ...List.generate(_cartItems.length, (i) {
          final item = _cartItems[i];
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            child: Row(children: [
              Expanded(flex: 3, child: Text(item.product.name, style: const TextStyle(fontWeight: FontWeight.w600))),
              Row(children: [
                IconButton(icon: const Icon(Icons.remove_circle_outline, size: 22, color: AppTheme.overdueRed),
                    onPressed: () => setState(() { if (item.quantity > 1) item.quantity -= 1; else _cartItems.removeAt(i); }),
                    padding: EdgeInsets.zero, constraints: const BoxConstraints()),
                Padding(padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: Text('${item.quantity}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16))),
                IconButton(icon: const Icon(Icons.add_circle_outline, size: 22, color: AppTheme.primaryGreen),
                    onPressed: () => setState(() => item.quantity += 1),
                    padding: EdgeInsets.zero, constraints: const BoxConstraints()),
              ]),
              const SizedBox(width: 8),
              SizedBox(width: 80, child: Text(_currency.format(item.total),
                  textAlign: TextAlign.end,
                  style: const TextStyle(fontWeight: FontWeight.bold, color: AppTheme.primaryGreen))),
            ]),
          );
        }),
      ]),
    );
  }

  Widget _buildSummary() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(children: [
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            const Text('Subtotal', style: TextStyle(color: AppTheme.mediumGray)),
            Text(_currency.format(_subtotal), style: const TextStyle(fontWeight: FontWeight.w600)),
          ]),
          const SizedBox(height: 8),
          Row(children: [
            const Text('Discount (₹)', style: TextStyle(color: AppTheme.mediumGray)),
            const SizedBox(width: 8),
            SizedBox(width: 80, child: TextFormField(
              controller: _discountCtrl,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              textAlign: TextAlign.end,
              decoration: const InputDecoration(contentPadding: EdgeInsets.symmetric(horizontal: 8, vertical: 4)),
              onChanged: (_) => setState(() {
                // Keep the suggested paid amount in sync with the new total
                // unless the user has typed a custom amount already.
              }),
            )),
          ]),
          const Divider(),
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            const Text('Total Amount', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            Text(_currency.format(_grandTotal),
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: AppTheme.primaryGreen)),
          ]),
        ]),
      ),
    );
  }

  /// Payment (Record Now) section — lets the wholesaler record full or
  /// partial payment at the time of sale, matching the in-app design.
  Widget _buildPaymentSection() {
    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: _recordPayment ? AppTheme.primaryGreen : Colors.transparent,
          width: 2,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          // Toggle header
          Row(children: [
            const Icon(Icons.credit_card_outlined, color: AppTheme.primaryGreen),
            const SizedBox(width: 8),
            const Text('Payment (Record Now)',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
            const Spacer(),
            Switch(
              value: _recordPayment,
              activeColor: AppTheme.primaryGreen,
              onChanged: (v) => setState(() {
                _recordPayment = v;
                if (v) {
                  _paidAmountCtrl.text = _grandTotal.toStringAsFixed(2);
                } else {
                  _paidAmountCtrl.text = '0';
                }
              }),
            ),
          ]),

          if (_recordPayment) ...[
            const SizedBox(height: 12),
            // Amount + Payment Method in a row
            Row(children: [
              Expanded(
                child: TextFormField(
                  controller: _paidAmountCtrl,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    labelText: 'Amount Paid (₹)',
                    prefixIcon: Icon(Icons.currency_rupee),
                    border: OutlineInputBorder(),
                  ),
                  onChanged: (_) => setState(() {}),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: DropdownButtonFormField<PaymentMethod>(
                  value: _paymentMethod,
                  decoration: const InputDecoration(labelText: 'Payment Method', border: OutlineInputBorder()),
                  items: PaymentMethod.values.map((m) => DropdownMenuItem(
                    value: m,
                    child: Row(children: [Text(m.icon), const SizedBox(width: 6), Text(m.displayName)]),
                  )).toList(),
                  onChanged: (v) => setState(() => _paymentMethod = v!),
                ),
              ),
            ]),
            const SizedBox(height: 12),
            // Payment date
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.calendar_today, color: AppTheme.primaryGreen),
              title: const Text('Payment Date', style: TextStyle(fontSize: 13)),
              subtitle: Text(DateFormat('EEEE, d MMMM yyyy').format(_paymentDate),
                  style: const TextStyle(color: AppTheme.primaryGreen, fontWeight: FontWeight.w600)),
              trailing: const Icon(Icons.chevron_right),
              onTap: () async {
                final picked = await showDatePicker(context: context, initialDate: _paymentDate,
                    firstDate: DateTime(2020), lastDate: DateTime.now());
                if (picked != null) setState(() => _paymentDate = picked);
              },
            ),
            if (_paymentMethod != PaymentMethod.cash) ...[
              const SizedBox(height: 8),
              TextFormField(
                controller: _refCtrl,
                decoration: const InputDecoration(
                    labelText: 'Reference / UTR Number', prefixIcon: Icon(Icons.tag_outlined),
                    border: OutlineInputBorder()),
              ),
            ],
            const Divider(height: 24),
            // Summary row: Total | Paid | Due
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              _summaryCol('Total Amount', _currency.format(_grandTotal), AppTheme.primaryGreen),
              _summaryCol('Paid Amount', _currency.format(_paidAmount), AppTheme.paidGreen),
              _summaryCol('Due Amount', _currency.format(_dueAmount),
                  _dueAmount > 0 ? AppTheme.overdueRed : AppTheme.paidGreen),
            ]),
          ],
        ]),
      ),
    );
  }

  Widget _summaryCol(String label, String value, Color color) {
    return Column(children: [
      Text(label, style: const TextStyle(fontSize: 11, color: Colors.grey)),
      const SizedBox(height: 4),
      Text(value, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: color)),
    ]);
  }
}

class _CartItem {
  final Product product;
  double quantity;
  double rate;
  _CartItem({required this.product, required this.quantity, required this.rate});
  double get total => quantity * rate;
}
