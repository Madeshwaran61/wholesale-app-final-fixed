import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import '../../models/product.dart';
import '../../providers/auth_provider.dart';
import '../../providers/product_provider.dart';
import '../../utils/app_theme.dart';

class ProductFormScreen extends StatefulWidget {
  final Product? product;
  const ProductFormScreen({super.key, this.product});
  @override
  State<ProductFormScreen> createState() => _ProductFormScreenState();
}

class _ProductFormScreenState extends State<ProductFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _purchasePriceCtrl = TextEditingController();
  final _sellingPriceCtrl = TextEditingController();
  final _stockCtrl = TextEditingController();
  final _lowStockCtrl = TextEditingController();
  String _unitType = 'Piece';
  bool _isSaving = false;
  final List<String> _unitTypes = ['Piece','Tray','Packet','Box','Kg','Dozen','Litre','Bundle'];
  bool get _isEditing => widget.product != null;

  @override
  void initState() {
    super.initState();
    if (_isEditing) {
      final p = widget.product!;
      _nameCtrl.text = p.name; _unitType = p.unitType;
      _purchasePriceCtrl.text = p.purchasePrice.toString();
      _sellingPriceCtrl.text = p.sellingPrice.toString();
      _stockCtrl.text = p.stockQuantity.toString();
      _lowStockCtrl.text = p.lowStockThreshold.toString();
    } else {
      _stockCtrl.text = '0'; _lowStockCtrl.text = '10';
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose(); _purchasePriceCtrl.dispose(); _sellingPriceCtrl.dispose();
    _stockCtrl.dispose(); _lowStockCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);
    final uid = context.read<AuthProvider>().userId ?? '';
    final provider = context.read<ProductProvider>();
    final now = DateTime.now();
    final product = Product(
      id: _isEditing ? widget.product!.id : const Uuid().v4(),
      name: _nameCtrl.text.trim(), unitType: _unitType,
      purchasePrice: double.tryParse(_purchasePriceCtrl.text) ?? 0.0,
      sellingPrice: double.tryParse(_sellingPriceCtrl.text) ?? 0.0,
      stockQuantity: int.tryParse(_stockCtrl.text) ?? 0,
      lowStockThreshold: int.tryParse(_lowStockCtrl.text) ?? 10,
      createdAt: _isEditing ? widget.product!.createdAt : now,
      updatedAt: now,
    );
    // FIX: pass uid
    bool success = _isEditing
        ? await provider.updateProduct(uid, product)
        : await provider.addProduct(uid, product);
    setState(() => _isSaving = false);
    if (mounted) {
      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(_isEditing ? 'Product updated!' : 'Product added!'),
            backgroundColor: AppTheme.primaryGreen));
        Navigator.pop(context);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Error saving product. Try again.'), backgroundColor: Colors.red));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_isEditing ? 'Edit Product' : 'Add Product')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(controller: _nameCtrl,
                decoration: const InputDecoration(labelText: 'Product Name *', prefixIcon: Icon(Icons.inventory_2_outlined)),
                validator: (v) => v == null || v.trim().isEmpty ? 'Product name required' : null),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              value: _unitType,
              decoration: const InputDecoration(labelText: 'Unit Type', prefixIcon: Icon(Icons.scale_outlined)),
              items: _unitTypes.map((u) => DropdownMenuItem(value: u, child: Text(u))).toList(),
              onChanged: (v) => setState(() => _unitType = v!),
            ),
            const SizedBox(height: 16),
            Row(children: [
              Expanded(child: TextFormField(controller: _purchasePriceCtrl,
                  decoration: const InputDecoration(labelText: 'Purchase Price (₹)', prefixIcon: Icon(Icons.arrow_downward)),
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  validator: (v) => v == null || v.isEmpty ? 'Required' : null)),
              const SizedBox(width: 12),
              Expanded(child: TextFormField(controller: _sellingPriceCtrl,
                  decoration: const InputDecoration(labelText: 'Selling Price (₹) *', prefixIcon: Icon(Icons.arrow_upward)),
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  validator: (v) => v == null || v.isEmpty ? 'Required' : null)),
            ]),
            const SizedBox(height: 16),
            Row(children: [
              Expanded(child: TextFormField(controller: _stockCtrl,
                  decoration: const InputDecoration(labelText: 'Current Stock', prefixIcon: Icon(Icons.inventory)),
                  keyboardType: TextInputType.number)),
              const SizedBox(width: 12),
              Expanded(child: TextFormField(controller: _lowStockCtrl,
                  decoration: const InputDecoration(labelText: 'Low Stock Alert', prefixIcon: Icon(Icons.warning_outlined)),
                  keyboardType: TextInputType.number)),
            ]),
            const SizedBox(height: 32),
            ElevatedButton(
              onPressed: _isSaving ? null : _save,
              child: _isSaving
                  ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                  : Text(_isEditing ? 'Update Product' : 'Add Product'),
            ),
          ],
        ),
      ),
    );
  }
}
