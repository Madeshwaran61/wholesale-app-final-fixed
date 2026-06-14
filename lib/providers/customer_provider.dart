import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/customer.dart';

class CustomerProvider extends ChangeNotifier {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  List<Customer> _customers = [];
  bool _isLoading = false;
  String _searchQuery = '';

  List<Customer> get customers => _filteredCustomers();
  bool get isLoading => _isLoading;

  List<Customer> _filteredCustomers() {
    if (_searchQuery.isEmpty) return List.from(_customers);
    final q = _searchQuery.toLowerCase();
    return _customers.where((c) =>
      c.shopName.toLowerCase().contains(q) ||
      c.ownerName.toLowerCase().contains(q) ||
      c.mobile.contains(q) ||
      c.area.toLowerCase().contains(q)
    ).toList();
  }

  void setSearch(String query) {
    _searchQuery = query;
    notifyListeners();
  }

  /// ✅ FIX #2 (customer data not showing) + FIX #4 (data isolation):
  /// - Scoped under /users/{userId}/customers so each wholesaler only
  ///   sees their own shops.
  /// - REMOVED `.orderBy('shopName')` combined with
  ///   `.where('isActive', isEqualTo: true)`. That combination requires
  ///   a Firestore COMPOSITE INDEX that was never created, so the query
  ///   was silently throwing FAILED_PRECONDITION every time, the catch
  ///   block swallowed it, and `_customers` stayed empty — making every
  ///   previously-saved customer "disappear" after reopening the app
  ///   (which is why customers were being re-added again and again).
  ///   Sorting is now done client-side instead.
  Future<void> loadCustomers(String userId) async {
    if (userId.isEmpty) return;
    _isLoading = true;
    notifyListeners();
    try {
      final snap = await _db
          .collection('users')
          .doc(userId)
          .collection('customers')
          .where('isActive', isEqualTo: true)
          .get();
      _customers = snap.docs.map((d) => Customer.fromFirestore(d)).toList()
        ..sort((a, b) => a.shopName.toLowerCase().compareTo(b.shopName.toLowerCase()));
    } catch (e) {
      debugPrint('Error loading customers: $e');
    }
    _isLoading = false;
    notifyListeners();
  }

  /// Resets state on sign-out so the next user never sees stale data.
  void clear() {
    _customers = [];
    _searchQuery = '';
    notifyListeners();
  }

  Future<Customer?> getCustomer(String userId, String id) async {
    try {
      final doc = await _db
          .collection('users')
          .doc(userId)
          .collection('customers')
          .doc(id)
          .get();
      if (doc.exists) return Customer.fromFirestore(doc);
    } catch (e) {
      debugPrint('Error getting customer: $e');
    }
    return null;
  }

  Future<bool> addCustomer(String userId, Customer customer) async {
    try {
      await _db
          .collection('users')
          .doc(userId)
          .collection('customers')
          .doc(customer.id)
          .set(customer.toFirestore());
      _customers.add(customer);
      _customers.sort((a, b) => a.shopName.toLowerCase().compareTo(b.shopName.toLowerCase()));
      notifyListeners();
      return true;
    } catch (e) {
      debugPrint('Error adding customer: $e');
      return false;
    }
  }

  Future<bool> updateCustomer(String userId, Customer customer) async {
    try {
      await _db
          .collection('users')
          .doc(userId)
          .collection('customers')
          .doc(customer.id)
          .update(customer.toFirestore());
      final idx = _customers.indexWhere((c) => c.id == customer.id);
      if (idx != -1) {
        _customers[idx] = customer;
        notifyListeners();
      }
      return true;
    } catch (e) {
      debugPrint('Error updating customer: $e');
      return false;
    }
  }

  Future<bool> deleteCustomer(String userId, String id) async {
    try {
      await _db
          .collection('users')
          .doc(userId)
          .collection('customers')
          .doc(id)
          .update({'isActive': false});
      _customers.removeWhere((c) => c.id == id);
      notifyListeners();
      return true;
    } catch (e) {
      return false;
    }
  }

  Future<void> updateBalance(
      String userId, String customerId, double saleAmount, double paymentAmount) async {
    final idx = _customers.indexWhere((c) => c.id == customerId);
    if (idx == -1) return;
    final c = _customers[idx];
    final updated = c.copyWith(
      totalSales: c.totalSales + saleAmount,
      totalPaid: c.totalPaid + paymentAmount,
    );
    await updateCustomer(userId, updated);
  }

  double getTotalOutstanding() =>
      _customers.fold(0, (sum, c) => sum + c.outstandingBalance.clamp(0, double.infinity));
  int getOverdueCount() =>
      _customers.where((c) => c.balanceStatus == BalanceStatus.overdue).length;
  int getActiveCount() => _customers.where((c) => c.isActive).length;

  List<Customer> getTopCustomers(int count) {
    final sorted = List<Customer>.from(_customers)
      ..sort((a, b) => b.totalSales.compareTo(a.totalSales));
    return sorted.take(count).toList();
  }

  List<Customer> getCustomersByStatus(BalanceStatus status) =>
      _customers.where((c) => c.balanceStatus == status).toList();
}
