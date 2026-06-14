import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/product.dart';

class StockProvider extends ChangeNotifier {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  List<Product> _products = [];
  bool _isLoading = false;

  List<Product> get products => _products;
  bool get isLoading => _isLoading;

  /// FIX (data isolation): scoped under /users/{userId}/products.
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
      debugPrint('Error loading stock: $e');
    }
    _isLoading = false;
    notifyListeners();
  }

  void clear() {
    _products = [];
    notifyListeners();
  }

  List<Product> getLowStockProducts() =>
      _products.where((p) => p.isActive && p.isLowStock).toList();

  /// FIX: pass uid so the update is scoped to /users/{userId}/products
  Future<void> updateStock(String userId, String productId, int newQty) async {
    try {
      await _db
          .collection('users')
          .doc(userId)
          .collection('products')
          .doc(productId)
          .update({'stockQuantity': newQty, 'updatedAt': Timestamp.now()});
      final idx = _products.indexWhere((p) => p.id == productId);
      if (idx != -1) {
        _products[idx] = _products[idx].copyWith(stockQuantity: newQty);
        notifyListeners();
      }
    } catch (e) {
      debugPrint('Error updating stock: $e');
    }
  }
}
