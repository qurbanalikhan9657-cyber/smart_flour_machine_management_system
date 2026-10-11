import 'package:cloud_firestore/cloud_firestore.dart';

class Customer {
  final String id;
  final String name;
  final String phone;
  final String address;
  final double totalCredit;
  final double totalPaid;
  final double outstandingBalance;
  final DateTime createdAt;

  Customer({
    required this.id,
    required this.name,
    required this.phone,
    this.address = '',
    this.totalCredit = 0.0,
    this.totalPaid = 0.0,
    this.outstandingBalance = 0.0,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'phone': phone,
      'address': address,
      'totalCredit': totalCredit,
      'totalPaid': totalPaid,
      'outstandingBalance': outstandingBalance,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }

  factory Customer.fromFirestore(DocumentSnapshot doc) {
    final data = (doc.data() as Map<String, dynamic>?) ?? {};
    return Customer(
      id: doc.id,
      name: data['name'] ?? '',
      phone: data['phone'] ?? '',
      address: data['address'] ?? '',
      totalCredit: (data['totalCredit'] ?? 0.0).toDouble(),
      totalPaid: (data['totalPaid'] ?? 0.0).toDouble(),
      outstandingBalance: (data['outstandingBalance'] ?? 0.0).toDouble(),
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }
}

class CreditTransaction {
  final String id;
  final String customerId;
  final String customerName;
  final String type; // 'credit_given', 'payment_received', 'deposit'
  final double amount;
  final double balanceAfter;
  final String note;
  final String paymentMethod;
  final DateTime dateTime;
  final String recordedBy;

  CreditTransaction({
    required this.id,
    required this.customerId,
    required this.customerName,
    required this.type,
    required this.amount,
    required this.balanceAfter,
    this.note = '',
    this.paymentMethod = 'Cash',
    required this.dateTime,
    this.recordedBy = '',
  });

  Map<String, dynamic> toMap() {
    return {
      'customerId': customerId,
      'customerName': customerName,
      'type': type,
      'amount': amount,
      'balanceAfter': balanceAfter,
      'note': note,
      'paymentMethod': paymentMethod,
      'dateTime': Timestamp.fromDate(dateTime),
      'recordedBy': recordedBy,
      'createdAt': FieldValue.serverTimestamp(),
    };
  }

  factory CreditTransaction.fromFirestore(DocumentSnapshot doc) {
    final data = (doc.data() as Map<String, dynamic>?) ?? {};
    return CreditTransaction(
      id: doc.id,
      customerId: data['customerId'] ?? '',
      customerName: data['customerName'] ?? '',
      type: data['type'] ?? 'credit_given',
      amount: (data['amount'] ?? 0.0).toDouble(),
      balanceAfter: (data['balanceAfter'] ?? 0.0).toDouble(),
      note: data['note'] ?? '',
      paymentMethod: data['paymentMethod'] ?? 'Cash',
      dateTime: (data['dateTime'] as Timestamp?)?.toDate() ?? DateTime.now(),
      recordedBy: data['recordedBy'] ?? '',
    );
  }
}
