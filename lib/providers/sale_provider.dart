import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/sale.dart';

class SaleProvider extends ChangeNotifier {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  List<Sale> _sales = [];
  bool _isLoading = false;

  List<Sale> get sales => _sales;
  bool get isLoading => _isLoading;

  /// ✅ FIX #4 (data isolation): scoped under /users/{userId}/sales.
  /// `.orderBy('saleDate')` with NO `where` clause is a single-field
  /// index, which Firestore creates automatically — safe to keep.
  Future<void> loadSales(String userId) async {
    if (userId.isEmpty) return;
    _isLoading = true;
    notifyListeners();

    try {
      final snap = await _db
          .collection('users')
          .doc(userId)
          .collection('sales')
          .orderBy('saleDate', descending: true)
          .limit(200)
          .get();

      _sales = snap.docs.map((d) => Sale.fromFirestore(d)).toList();
    } catch (e) {
      debugPrint('Error loading sales: $e');
    }

    _isLoading = false;
    notifyListeners();
  }

  void clear() {
    _sales = [];
    notifyListeners();
  }

  /// ✅ FIX (data not showing for a customer's sale history):
  /// REMOVED `.orderBy('saleDate')` combined with
  /// `.where('customerId', isEqualTo: ...)`. That combination needs a
  /// composite index that doesn't exist, so this query was throwing
  /// and silently returning an empty list. Now we fetch with the
  /// equality filter only (auto-indexed) and sort client-side.
  Future<List<Sale>> getSalesForCustomer(String userId, String customerId) async {
    try {
      final snap = await _db
          .collection('users')
          .doc(userId)
          .collection('sales')
          .where('customerId', isEqualTo: customerId)
          .get();

      final list = snap.docs.map((d) => Sale.fromFirestore(d)).toList();
      list.sort((a, b) => b.saleDate.compareTo(a.saleDate));
      return list;
    } catch (e) {
      debugPrint('Error loading customer sales: $e');
      return [];
    }
  }

  Future<bool> addSale(String userId, Sale sale) async {
    try {
      await _db
          .collection('users')
          .doc(userId)
          .collection('sales')
          .doc(sale.id)
          .set(sale.toFirestore());

      _sales.insert(0, sale);
      notifyListeners();

      return true;
    } catch (e) {
      debugPrint('Error adding sale: $e');
      return false;
    }
  }

  double getTodaySales() {
    final today = DateTime.now();

    return _sales
        .where((s) =>
            s.saleDate.year == today.year &&
            s.saleDate.month == today.month &&
            s.saleDate.day == today.day)
        .fold(0.0, (sum, s) => sum + s.netAmount);
  }

  int getTodaySalesCount() {
    final today = DateTime.now();

    return _sales
        .where((s) =>
            s.saleDate.year == today.year &&
            s.saleDate.month == today.month &&
            s.saleDate.day == today.day)
        .length;
  }

  List<double> getMonthlyRevenue() {
    final now = DateTime.now();

    return List.generate(6, (i) {
      final monthOffset = 5 - i;
      final dt = DateTime(now.year, now.month - monthOffset);

      return _sales
          .where((s) =>
              s.saleDate.year == dt.year &&
              s.saleDate.month == dt.month)
          .fold(0.0, (sum, s) => sum + s.netAmount);
    });
  }

  List<double> getMonthlyRevenueData() => getMonthlyRevenue();

  List<Sale> getSalesForDateRange(DateTime start, DateTime end) {
    return _sales
        .where((s) =>
            !s.saleDate.isBefore(start) &&
            !s.saleDate.isAfter(end.add(const Duration(days: 1))))
        .toList();
  }

  Map<String, double> getProductWiseSales() {
    final Map<String, double> result = {};

    for (final sale in _sales) {
      for (final item in sale.items) {
        result[item.productName] =
            (result[item.productName] ?? 0) + item.total;
      }
    }

    return result;
  }

  List<MapEntry<String, double>> getTopProducts(int count) {
    final map = getProductWiseSales();

    final entries = map.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return entries.take(count).toList();
  }

  double getTotalRevenue() {
    return _sales.fold(0.0, (sum, s) => sum + s.netAmount);
  }

  double getMonthRevenue() {
    final now = DateTime.now();

    return _sales
        .where((s) =>
            s.saleDate.year == now.year &&
            s.saleDate.month == now.month)
        .fold(0.0, (sum, s) => sum + s.netAmount);
  }

  double getWeekRevenue() {
    final now = DateTime.now();
    final weekAgo = now.subtract(const Duration(days: 7));

    return _sales
        .where((s) => s.saleDate.isAfter(weekAgo))
        .fold(0.0, (sum, s) => sum + s.netAmount);
  }
}
