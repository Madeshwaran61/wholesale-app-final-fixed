import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/product.dart';

class ProductProvider extends ChangeNotifier {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  List<Product> _products = [];
  bool _isLoading = false;

  List<Product> get products => _products.where((p) => p.isActive).toList();
  bool get isLoading => _isLoading;

  /// ✅ FIX #4 (data isolation): scoped under /users/{userId}/products.
  /// Sorting is done client-side to avoid any composite-index issues.
  Future<void> loadProducts(String userId) async {
    if (userId.isEmpty) return;
    _isLoading = true;
    notifyListeners();
    try {
      final snap = await _db
          .collection('users')
          .doc(userId)
          .collection('products')
          .get();
      _products = snap.docs.map((d) => Product.fromFirestore(d)).toList()
        ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    } catch (e) {
      debugPrint('Error loading products: $e');
    }
    _isLoading = false;
    notifyListeners();
  }

  void clear() {
    _products = [];
    notifyListeners();
  }

  Future<bool> addProduct(String userId, Product product) async {
    try {
      await _db
          .collection('users')
          .doc(userId)
          .collection('products')
          .doc(product.id)
          .set(product.toFirestore());
      _products.add(product);
      _products.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
      notifyListeners();
      return true;
    } catch (e) {
      debugPrint('Error adding product: $e');
      return false;
    }
  }

  Future<bool> updateProduct(String userId, Product product) async {
    try {
      await _db
          .collection('users')
          .doc(userId)
          .collection('products')
          .doc(product.id)
          .update(product.toFirestore());
      final idx = _products.indexWhere((p) => p.id == product.id);
      if (idx != -1) {
        _products[idx] = product;
        notifyListeners();
      }
      return true;
    } catch (e) {
      debugPrint('Error updating product: $e');
      return false;
    }
  }

  Future<bool> deleteProduct(String userId, String id) async {
    try {
      await _db
          .collection('users')
          .doc(userId)
          .collection('products')
          .doc(id)
          .update({'isActive': false});
      final idx = _products.indexWhere((p) => p.id == id);
      if (idx != -1) {
        _products[idx] = _products[idx].copyWith(isActive: false);
        notifyListeners();
      }
      return true;
    } catch (e) {
      return false;
    }
  }

  Future<void> reduceStock(String userId, String productId, double quantity) async {
    final idx = _products.indexWhere((p) => p.id == productId);
    if (idx == -1) return;
    final p = _products[idx];
    final newQty = (p.stockQuantity - quantity).round().clamp(0, 999999);
    final updated = p.copyWith(stockQuantity: newQty);
    await updateProduct(userId, updated);
  }

  Future<void> addStock(String userId, String productId, int quantity) async {
    final idx = _products.indexWhere((p) => p.id == productId);
    if (idx == -1) return;
    final p = _products[idx];
    final updated = p.copyWith(stockQuantity: p.stockQuantity + quantity);
    await updateProduct(userId, updated);
  }

  List<Product> getLowStockProducts() =>
      _products.where((p) => p.isActive && p.isLowStock).toList();
}
