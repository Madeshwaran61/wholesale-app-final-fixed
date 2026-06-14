import 'package:cloud_firestore/cloud_firestore.dart';

class Customer {
  final String id;
  final String shopName;
  final String ownerName;
  final String mobile;
  final String? alternateMobile;
  final String address;
  final String area;
  final String? gstNumber;
  final String? notes;
  final double totalSales;
  final double totalPaid;
  final DateTime createdAt;
  final DateTime updatedAt;
  final bool isActive;

  Customer({
    required this.id,
    required this.shopName,
    required this.ownerName,
    required this.mobile,
    this.alternateMobile,
    required this.address,
    required this.area,
    this.gstNumber,
    this.notes,
    this.totalSales = 0.0,
    this.totalPaid = 0.0,
    required this.createdAt,
    required this.updatedAt,
    this.isActive = true,
  });

  double get outstandingBalance => totalSales - totalPaid;

  BalanceStatus get balanceStatus {
    if (outstandingBalance <= 0) return BalanceStatus.paid;
    if (outstandingBalance < totalSales * 0.5) return BalanceStatus.partial;
    return BalanceStatus.overdue;
  }

  factory Customer.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return Customer(
      id: doc.id,
      shopName: data['shopName'] ?? '',
      ownerName: data['ownerName'] ?? '',
      mobile: data['mobile'] ?? '',
      alternateMobile: data['alternateMobile'],
      address: data['address'] ?? '',
      area: data['area'] ?? '',
      gstNumber: data['gstNumber'],
      notes: data['notes'],
      totalSales: (data['totalSales'] ?? 0.0).toDouble(),
      totalPaid: (data['totalPaid'] ?? 0.0).toDouble(),
      createdAt: (data['createdAt'] as Timestamp).toDate(),
      updatedAt: (data['updatedAt'] as Timestamp).toDate(),
      isActive: data['isActive'] ?? true,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'shopName': shopName,
      'ownerName': ownerName,
      'mobile': mobile,
      'alternateMobile': alternateMobile,
      'address': address,
      'area': area,
      'gstNumber': gstNumber,
      'notes': notes,
      'totalSales': totalSales,
      'totalPaid': totalPaid,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
      'isActive': isActive,
    };
  }

  Customer copyWith({
    String? shopName,
    String? ownerName,
    String? mobile,
    String? alternateMobile,
    String? address,
    String? area,
    String? gstNumber,
    String? notes,
    double? totalSales,
    double? totalPaid,
    bool? isActive,
  }) {
    return Customer(
      id: id,
      shopName: shopName ?? this.shopName,
      ownerName: ownerName ?? this.ownerName,
      mobile: mobile ?? this.mobile,
      alternateMobile: alternateMobile ?? this.alternateMobile,
      address: address ?? this.address,
      area: area ?? this.area,
      gstNumber: gstNumber ?? this.gstNumber,
      notes: notes ?? this.notes,
      totalSales: totalSales ?? this.totalSales,
      totalPaid: totalPaid ?? this.totalPaid,
      createdAt: createdAt,
      updatedAt: DateTime.now(),
      isActive: isActive ?? this.isActive,
    );
  }
}

enum BalanceStatus { paid, partial, overdue }
