import 'package:cloud_firestore/cloud_firestore.dart';

class WheatToken {
  final String id;
  final String tokenNumber;
  final String customerName;
  final String customerPhone;
  final String? customerId;
  final bool isCredit;
  final double wheatQuantityKg;
  final DateTime dateTime;
  final double flourCutKg;
  final double flourRatePerKg;
  final String flourCutPaymentType; // 'flour' or 'cash'
  final double cleaningCharge;
  final double cleaningOutputKg;
  final double cleaningWasteKg;
  final double totalCashToPay; // Total cash payable by customer for this token
  final bool flourCutAddedToStock;
  final String notes;
  final String createdBy;

  WheatToken({
    required this.id,
    required this.tokenNumber,
    this.customerName = '',
    this.customerPhone = '',
    this.customerId,
    this.isCredit = false,
    required this.wheatQuantityKg,
    required this.dateTime,
    this.flourCutKg = 2.0,
    this.flourRatePerKg = 150.0,
    this.flourCutPaymentType = 'flour', // 'flour' or 'cash'
    this.cleaningCharge = 50.0,
    this.cleaningOutputKg = 0.0,
    this.cleaningWasteKg = 0.0,
    required this.totalCashToPay,
    this.flourCutAddedToStock = true,
    this.notes = '',
    this.createdBy = '',
  });

  Map<String, dynamic> toMap() {
    return {
      'tokenNumber': tokenNumber,
      'customerName': customerName,
      'customerPhone': customerPhone,
      'customerId': customerId,
      'isCredit': isCredit,
      'wheatQuantityKg': wheatQuantityKg,
      'dateTime': Timestamp.fromDate(dateTime),
      'flourCutKg': flourCutKg,
      'flourRatePerKg': flourRatePerKg,
      'flourCutPaymentType': flourCutPaymentType,
      'cleaningCharge': cleaningCharge,
      'cleaningOutputKg': cleaningOutputKg,
      'cleaningWasteKg': cleaningWasteKg,
      'totalCashToPay': totalCashToPay,
      'flourCutAddedToStock': flourCutAddedToStock,
      'notes': notes,
      'createdBy': createdBy,
      'createdAt': FieldValue.serverTimestamp(),
    };
  }

  factory WheatToken.fromFirestore(DocumentSnapshot doc) {
    final data = (doc.data() as Map<String, dynamic>?) ?? {};
    return WheatToken(
      id: doc.id,
      tokenNumber: data['tokenNumber'] ?? '',
      customerName: data['customerName'] ?? '',
      customerPhone: data['customerPhone'] ?? '',
      customerId: data['customerId'],
      isCredit: data['isCredit'] ?? false,
      wheatQuantityKg: (data['wheatQuantityKg'] ?? 0.0).toDouble(),
      dateTime: (data['dateTime'] as Timestamp?)?.toDate() ?? DateTime.now(),
      flourCutKg: (data['flourCutKg'] ?? 2.0).toDouble(),
      flourRatePerKg: (data['flourRatePerKg'] ?? 150.0).toDouble(),
      flourCutPaymentType: data['flourCutPaymentType'] ?? 'flour',
      cleaningCharge: (data['cleaningCharge'] ?? 50.0).toDouble(),
      cleaningOutputKg: (data['cleaningOutputKg'] ?? 0.0).toDouble(),
      cleaningWasteKg: (data['cleaningWasteKg'] ?? 0.0).toDouble(),
      totalCashToPay: (data['totalCashToPay'] ?? 0.0).toDouble(),
      flourCutAddedToStock: data['flourCutAddedToStock'] ?? true,
      notes: data['notes'] ?? '',
      createdBy: data['createdBy'] ?? '',
    );
  }
}
