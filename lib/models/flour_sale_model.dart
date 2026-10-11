import 'package:cloud_firestore/cloud_firestore.dart';

class FlourSale {
  final String id;
  final String customerName;
  final String? customerId;
  final double quantityKg;
  final double ratePerKg;
  final double totalAmount;
  final bool isCredit;
  final DateTime dateTime;
  final String paymentMethod;
  final String createdBy;

  FlourSale({
    required this.id,
    this.customerName = 'Walk-in Customer',
    this.customerId,
    required this.quantityKg,
    required this.ratePerKg,
    required this.totalAmount,
    this.isCredit = false,
    required this.dateTime,
    this.paymentMethod = 'Cash',
    this.createdBy = '',
  });

  Map<String, dynamic> toMap() {
    return {
      'customerName': customerName,
      'customerId': customerId,
      'quantityKg': quantityKg,
      'ratePerKg': ratePerKg,
      'totalAmount': totalAmount,
      'isCredit': isCredit,
      'dateTime': Timestamp.fromDate(dateTime),
      'paymentMethod': paymentMethod,
      'createdBy': createdBy,
      'createdAt': FieldValue.serverTimestamp(),
    };
  }

  factory FlourSale.fromFirestore(DocumentSnapshot doc) {
    final data = (doc.data() as Map<String, dynamic>?) ?? {};
    return FlourSale(
      id: doc.id,
      customerName: data['customerName'] ?? 'Walk-in Customer',
      customerId: data['customerId'],
      quantityKg: (data['quantityKg'] ?? 0.0).toDouble(),
      ratePerKg: (data['ratePerKg'] ?? 0.0).toDouble(),
      totalAmount: (data['totalAmount'] ?? 0.0).toDouble(),
      isCredit: data['isCredit'] ?? false,
      dateTime: (data['dateTime'] as Timestamp?)?.toDate() ?? DateTime.now(),
      paymentMethod: data['paymentMethod'] ?? 'Cash',
      createdBy: data['createdBy'] ?? '',
    );
  }
}
