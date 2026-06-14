import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../providers/auth_provider.dart';
import '../../providers/product_provider.dart';
import '../../models/product.dart';
import '../../utils/app_theme.dart';
import '../../utils/app_routes.dart';

class ProductListScreen extends StatefulWidget {
  const ProductListScreen({super.key});
  @override
  State<ProductListScreen> createState() => _ProductListScreenState();
}

class _ProductListScreenState extends State<ProductListScreen> {
  final _currency = NumberFormat.currency(locale: 'en_IN', symbol: '₹');

  @override
  void initState() {
    super.initState();
    final uid = context.read<AuthProvider>().userId ?? '';
    context.read<ProductProvider>().loadProducts(uid);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Products')),
      body: Consumer<ProductProvider>(
        builder: (context, provider, _) {
          if (provider.isLoading) return const Center(child: CircularProgressIndicator());
          final products = provider.products;
          if (products.isEmpty) {
            return Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              const Icon(Icons.inventory_2_outlined, size: 60, color: Colors.grey),
              const SizedBox(height: 12),
              const Text('No products yet'),
              const SizedBox(height: 12),
              ElevatedButton.icon(
                  onPressed: () => Navigator.pushNamed(context, AppRoutes.productForm, arguments: null),
                  icon: const Icon(Icons.add), label: const Text('Add Product')),
            ]));
          }
          return ListView.builder(
            padding: const EdgeInsets.all(12), itemCount: products.length,
            itemBuilder: (_, i) => _buildProductCard(context, products[i], provider),
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.pushNamed(context, AppRoutes.productForm, arguments: null),
        icon: const Icon(Icons.add), label: const Text('Add Product'),
      ),
    );
  }

  Widget _buildProductCard(BuildContext context, Product p, ProductProvider provider) {
    final isLow = p.isLowStock;
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(children: [
          Row(children: [
            Container(width: 48, height: 48,
                decoration: BoxDecoration(color: (isLow ? AppTheme.overdueRed : AppTheme.primaryGreen).withOpacity(0.1), borderRadius: BorderRadius.circular(12)),
                child: Icon(Icons.inventory_2, color: isLow ? AppTheme.overdueRed : AppTheme.primaryGreen)),
            const SizedBox(width: 12),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(p.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
              Text('Unit: ${p.unitType}', style: TextStyle(color: Colors.grey[600], fontSize: 12)),
            ])),
            Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
              Text(_currency.format(p.sellingPrice), style: const TextStyle(fontWeight: FontWeight.bold, color: AppTheme.primaryGreen, fontSize: 16)),
              Text('Buy: ${_currency.format(p.purchasePrice)}', style: TextStyle(fontSize: 11, color: Colors.grey[500])),
            ]),
          ]),
          const SizedBox(height: 10),
          Row(children: [
            _stockBadge(p), const Spacer(),
            IconButton(icon: const Icon(Icons.edit, size: 18),
                onPressed: () => Navigator.pushNamed(context, AppRoutes.productForm, arguments: p)),
            IconButton(
              icon: const Icon(Icons.delete_outline, size: 18, color: AppTheme.overdueRed),
              onPressed: () {
                final uid = context.read<AuthProvider>().userId ?? '';
                _confirmDelete(context, p, provider, uid);
              },
            ),
          ]),
        ]),
      ),
    );
  }

  Widget _stockBadge(Product p) {
    final isLow = p.isLowStock;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
          color: (isLow ? AppTheme.overdueRed : AppTheme.paidGreen).withOpacity(0.12),
          borderRadius: BorderRadius.circular(20)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(isLow ? Icons.warning_amber : Icons.check_circle, size: 14, color: isLow ? AppTheme.overdueRed : AppTheme.paidGreen),
        const SizedBox(width: 4),
        Text('Stock: ${p.stockQuantity} ${p.unitType}',
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: isLow ? AppTheme.overdueRed : AppTheme.paidGreen)),
      ]),
    );
  }

  void _confirmDelete(BuildContext context, Product p, ProductProvider provider, String uid) {
    showDialog(context: context, builder: (_) => AlertDialog(
      title: const Text('Delete Product?'),
      content: Text('Remove "${p.name}" from product list?'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        TextButton(
          onPressed: () async {
            Navigator.pop(context);
            await provider.deleteProduct(uid, p.id); // FIX: pass uid
            if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Product removed'), backgroundColor: AppTheme.overdueRed));
          },
          child: const Text('Delete', style: TextStyle(color: AppTheme.overdueRed)),
        ),
      ],
    ));
  }
}
