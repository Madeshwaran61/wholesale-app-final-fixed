import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/payment.dart';

class PaymentProvider extends ChangeNotifier {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  List<Payment> _payments = [];
  bool _isLoading = false;

  List<Payment> get payments => _payments;
  bool get isLoading => _isLoading;

  /// ✅ FIX #4 (data isolation): scoped under /users/{userId}/payments.
  Future<void> loadPayments(String userId) async {
    if (userId.isEmpty) return;
    _isLoading = true;
    notifyListeners();
    try {
      final snap = await _db
          .collection('users')
          .doc(userId)
          .collection('payments')
          .orderBy('paymentDate', descending: true)
          .limit(200)
          .get();
      _payments = snap.docs.map((d) => Payment.fromFirestore(d)).toList();
    } catch (e) {
      debugPrint('Error loading payments: $e');
    }
    _isLoading = false;
    notifyListeners();
  }

  void clear() {
    _payments = [];
    notifyListeners();
  }

  /// ✅ FIX (data not showing for a customer's payment history):
  /// REMOVED `.orderBy('paymentDate')` combined with
  /// `.where('customerId', isEqualTo: ...)` — that combination needs a
  /// composite index that doesn't exist. Sort client-side instead.
  Future<List<Payment>> getPaymentsForCustomer(String userId, String customerId) async {
    try {
      final snap = await _db
          .collection('users')
          .doc(userId)
          .collection('payments')
          .where('customerId', isEqualTo: customerId)
          .get();
      final list = snap.docs.map((d) => Payment.fromFirestore(d)).toList();
      list.sort((a, b) => b.paymentDate.compareTo(a.paymentDate));
      return list;
    } catch (e) {
      debugPrint('Error loading customer payments: $e');
      return [];
    }
  }

  Future<bool> addPayment(String userId, Payment payment) async {
    try {
      await _db
          .collection('users')
          .doc(userId)
          .collection('payments')
          .doc(payment.id)
          .set(payment.toFirestore());
      _payments.insert(0, payment);
      notifyListeners();
      return true;
    } catch (e) {
      debugPrint('Error adding payment: $e');
      return false;
    }
  }

  double getTodayCollection() {
    final today = DateTime.now();
    return _payments
        .where((p) =>
            p.paymentDate.year == today.year &&
            p.paymentDate.month == today.month &&
            p.paymentDate.day == today.day)
        .fold(0.0, (sum, p) => sum + p.amount);
  }

  List<Payment> getPaymentsForDateRange(DateTime start, DateTime end) {
    return _payments.where((p) =>
        p.paymentDate.isAfter(start.subtract(const Duration(days: 1))) &&
        p.paymentDate.isBefore(end.add(const Duration(days: 1)))).toList();
  }
}
