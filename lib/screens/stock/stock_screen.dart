import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../models/product.dart';
import '../../providers/auth_provider.dart';
import '../../providers/stock_provider.dart';
import '../../utils/app_theme.dart';
import '../../utils/app_routes.dart';

class StockScreen extends StatefulWidget {
  const StockScreen({super.key});
  @override
  State<StockScreen> createState() => _StockScreenState();
}

class _StockScreenState extends State<StockScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tab;
  String _search = '';
  final _currency = NumberFormat.currency(locale: 'en_IN', symbol: '₹');

  @override
  void initState() {
    super.initState();
    _tab = TabController(length: 2, vsync: this);
    // loadProducts() is now a no-op; stream started from splash/login
    // But call it anyway so screen always refreshes if needed
    final uid = context.read<AuthProvider>().userId ?? '';
    context.read<StockProvider>().loadProducts(uid);
  }

  @override
  void dispose() {
    _tab.dispose();
    super.dispose();
  }

  String get _uid => context.read<AuthProvider>().userId ?? '';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Stock Management'),
        bottom: TabBar(
          controller: _tab,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white60,
          indicatorColor: Colors.white,
          tabs: const [
            Tab(text: 'All Stock', icon: Icon(Icons.inventory_2_outlined, size: 18)),
            Tab(text: 'Low Stock', icon: Icon(Icons.warning_amber_outlined, size: 18)),
          ],
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              decoration: const InputDecoration(
                hintText: 'Search products...',
                prefixIcon: Icon(Icons.search),
              ),
              onChanged: (v) => setState(() => _search = v),
            ),
          ),
          Expanded(
            child: TabBarView(
              controller: _tab,
              children: [
                _buildStockList(showAll: true),
                _buildStockList(showAll: false),
              ],
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () =>
            Navigator.pushNamed(context, AppRoutes.productForm, arguments: null),
        icon: const Icon(Icons.add),
        label: const Text('Add Product'),
      ),
    );
  }

  Widget _buildStockList({required bool showAll}) {
    return Consumer<StockProvider>(
      builder: (context, provider, _) {
        if (provider.isLoading) {
          return const Center(child: CircularProgressIndicator());
        }
        var products = provider.products.where((p) => p.isActive).toList();
        if (!showAll) products = products.where((p) => p.isLowStock).toList();
        if (_search.isNotEmpty) {
          products = products
              .where((p) =>
                  p.name.toLowerCase().contains(_search.toLowerCase()))
              .toList();
        }
        if (products.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                    showAll
                        ? Icons.inventory_2_outlined
                        : Icons.check_circle_outline,
                    size: 64,
                    color: Colors.grey),
                const SizedBox(height: 16),
                Text(
                    showAll ? 'No products found' : '✅ No low stock items!',
                    style: const TextStyle(fontSize: 16, color: Colors.grey)),
              ],
            ),
          );
        }
        return RefreshIndicator(
          onRefresh: () async {
            final uid = context.read<AuthProvider>().userId ?? '';
            await context.read<StockProvider>().loadProducts(uid);
          },
          child: ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: products.length,
            itemBuilder: (context, i) => _StockCard(
              product: products[i],
              currency: _currency,
              onUpdate: (newQty) {
                final uid = context.read<AuthProvider>().userId ?? '';
                provider.updateStock(uid, products[i].id, newQty);
              },
              onAddStock: () =>
                  _showAddStockDialog(context, products[i], provider),
            ),
          ),
        );
      },
    );
  }

  void _showAddStockDialog(
      BuildContext context, Product product, StockProvider provider) {
    final ctrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Add Stock - ${product.name}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
                'Current Stock: ${product.stockQuantity} ${product.unitType}',
                style: const TextStyle(color: Colors.grey)),
            const SizedBox(height: 16),
            TextField(
              controller: ctrl,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: 'Quantity to Add (${product.unitType})',
                border: const OutlineInputBorder(),
              ),
              autofocus: true,
            ),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () {
              final qty = int.tryParse(ctrl.text);
              if (qty != null && qty > 0) {
                final uid = context.read<AuthProvider>().userId ?? '';
                provider.updateStock(
                    uid, product.id, product.stockQuantity + qty);
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                  content: Text(
                      'Added $qty ${product.unitType} to ${product.name}'),
                  backgroundColor: AppTheme.primaryGreen,
                ));
              }
            },
            child: const Text('Add Stock'),
          ),
        ],
      ),
    );
  }
}

class _StockCard extends StatelessWidget {
  final Product product;
  final NumberFormat currency;
  final Function(int) onUpdate;
  final VoidCallback onAddStock;

  const _StockCard({
    required this.product,
    required this.currency,
    required this.onUpdate,
    required this.onAddStock,
  });

  Color get _stockColor {
    if (product.stockQuantity <= 0) return AppTheme.overdueRed;
    if (product.isLowStock) return AppTheme.partialOrange;
    return AppTheme.primaryGreen;
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: _stockColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(Icons.inventory_2_outlined,
                      color: _stockColor, size: 24),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(product.name,
                          style: const TextStyle(
                              fontWeight: FontWeight.bold, fontSize: 16)),
                      Text(
                          'Unit: ${product.unitType} | '
                          'Buy: ${currency.format(product.purchasePrice)} | '
                          'Sell: ${currency.format(product.sellingPrice)}',
                          style: const TextStyle(
                              fontSize: 12, color: Colors.grey)),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      '${product.stockQuantity}',
                      style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 24,
                          color: _stockColor),
                    ),
                    Text(product.unitType,
                        style: TextStyle(fontSize: 11, color: _stockColor)),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (product.isLowStock)
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: AppTheme.partialOrange.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.warning_amber,
                        color: AppTheme.partialOrange, size: 16),
                    const SizedBox(width: 6),
                    Text(
                      product.stockQuantity <= 0
                          ? 'OUT OF STOCK'
                          : 'Low Stock! Min: ${product.lowStockThreshold}',
                      style: const TextStyle(
                          color: AppTheme.partialOrange,
                          fontWeight: FontWeight.w600,
                          fontSize: 13),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: onAddStock,
                    icon: const Icon(Icons.add, size: 18),
                    label: const Text('Add Stock'),
                    style: OutlinedButton.styleFrom(
                        foregroundColor: AppTheme.primaryGreen),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _showSetStockDialog(context),
                    icon: const Icon(Icons.edit, size: 18),
                    label: const Text('Set Qty'),
                    style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.blue),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _showSetStockDialog(BuildContext context) {
    final ctrl =
        TextEditingController(text: product.stockQuantity.toString());
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Set Stock - ${product.name}'),
        content: TextField(
          controller: ctrl,
          keyboardType: TextInputType.number,
          decoration: InputDecoration(
            labelText: 'New Quantity (${product.unitType})',
            border: const OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () {
              final qty = int.tryParse(ctrl.text);
              if (qty != null && qty >= 0) {
                onUpdate(qty);
                Navigator.pop(ctx);
              }
            },
            child: const Text('Update'),
          ),
        ],
      ),
    );
  }
}
