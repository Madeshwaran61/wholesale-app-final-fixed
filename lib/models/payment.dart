import 'package:cloud_firestore/cloud_firestore.dart';

enum PaymentMethod { cash, upi, bankTransfer, cheque }

extension PaymentMethodExtension on PaymentMethod {
  String get displayName {
    switch (this) {
      case PaymentMethod.cash:
        return 'Cash';
      case PaymentMethod.upi:
        return 'UPI';
      case PaymentMethod.bankTransfer:
        return 'Bank Transfer';
      case PaymentMethod.cheque:
        return 'Cheque';
    }
  }

  String get icon {
    switch (this) {
      case PaymentMethod.cash:
        return '💵';
      case PaymentMethod.upi:
        return '📱';
      case PaymentMethod.bankTransfer:
        return '🏦';
      case PaymentMethod.cheque:
        return '📄';
    }
  }
}

class Payment {
  final String id;
  final String customerId;
  final String customerName;
  final double amount;
  final PaymentMethod method;
  final String? referenceNumber;
  final String? notes;
  final DateTime paymentDate;
  final DateTime createdAt;

  Payment({
    required this.id,
    required this.customerId,
    required this.customerName,
    required this.amount,
    required this.method,
    this.referenceNumber,
    this.notes,
    required this.paymentDate,
    required this.createdAt,
  });

  factory Payment.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return Payment(
      id: doc.id,
      customerId: data['customerId'] ?? '',
      customerName: data['customerName'] ?? '',
      amount: (data['amount'] ?? 0.0).toDouble(),
      method: PaymentMethod.values.firstWhere(
        (e) => e.name == data['method'],
        orElse: () => PaymentMethod.cash,
      ),
      referenceNumber: data['referenceNumber'],
      notes: data['notes'],
      paymentDate: (data['paymentDate'] as Timestamp).toDate(),
      createdAt: (data['createdAt'] as Timestamp).toDate(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'customerId': customerId,
      'customerName': customerName,
      'amount': amount,
      'method': method.name,
      'referenceNumber': referenceNumber,
      'notes': notes,
      'paymentDate': Timestamp.fromDate(paymentDate),
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }
}
