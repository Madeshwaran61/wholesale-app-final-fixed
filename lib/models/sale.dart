import 'package:cloud_firestore/cloud_firestore.dart';

class SaleItem {
  final String productId;
  final String productName;
  final String unitType;
  final double quantity;
  final double rate;
  final double total;

  SaleItem({
    required this.productId,
    required this.productName,
    required this.unitType,
    required this.quantity,
    required this.rate,
    required this.total,
  });

  factory SaleItem.fromMap(Map<String, dynamic> map) {
    return SaleItem(
      productId: map['productId'] ?? '',
      productName: map['productName'] ?? '',
      unitType: map['unitType'] ?? '',
      quantity: (map['quantity'] ?? 0.0).toDouble(),
      rate: (map['rate'] ?? 0.0).toDouble(),
      total: (map['total'] ?? 0.0).toDouble(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'productId': productId,
      'productName': productName,
      'unitType': unitType,
      'quantity': quantity,
      'rate': rate,
      'total': total,
    };
  }
}

class Sale {
  final String id;
  final String customerId;
  final String customerName;
  final List<SaleItem> items;
  final double totalAmount;
  final double discountAmount;
  final double netAmount;
  final String? remarks;
  final DateTime saleDate;
  final DateTime createdAt;

  Sale({
    required this.id,
    required this.customerId,
    required this.customerName,
    required this.items,
    required this.totalAmount,
    this.discountAmount = 0.0,
    required this.netAmount,
    this.remarks,
    required this.saleDate,
    required this.createdAt,
  });

  factory Sale.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return Sale(
      id: doc.id,
      customerId: data['customerId'] ?? '',
      customerName: data['customerName'] ?? '',
      items: (data['items'] as List<dynamic>? ?? [])
          .map((item) => SaleItem.fromMap(item as Map<String, dynamic>))
          .toList(),
      totalAmount: (data['totalAmount'] ?? 0.0).toDouble(),
      discountAmount: (data['discountAmount'] ?? 0.0).toDouble(),
      netAmount: (data['netAmount'] ?? 0.0).toDouble(),
      remarks: data['remarks'],
      saleDate: (data['saleDate'] as Timestamp).toDate(),
      createdAt: (data['createdAt'] as Timestamp).toDate(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'customerId': customerId,
      'customerName': customerName,
      'items': items.map((item) => item.toMap()).toList(),
      'totalAmount': totalAmount,
      'discountAmount': discountAmount,
      'netAmount': netAmount,
      'remarks': remarks,
      'saleDate': Timestamp.fromDate(saleDate),
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }
}
