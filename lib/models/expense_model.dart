import 'package:cloud_firestore/cloud_firestore.dart';

class Expense {
  final String id;
  final String category; // 'Electricity', 'Labour', 'Machine Maintenance', 'Transport', 'Rent', 'Cleaning / Repair', 'Other'
  final double amount;
  final String description;
  final DateTime dateTime;
  final String optionalNotes;
  final String recordedBy;

  Expense({
    required this.id,
    required this.category,
    required this.amount,
    required this.description,
    required this.dateTime,
    this.optionalNotes = '',
    this.recordedBy = '',
  });

  Map<String, dynamic> toMap() {
    return {
      'category': category,
      'amount': amount,
      'description': description,
      'dateTime': Timestamp.fromDate(dateTime),
      'optionalNotes': optionalNotes,
      'recordedBy': recordedBy,
      'createdAt': FieldValue.serverTimestamp(),
    };
  }

  factory Expense.fromFirestore(DocumentSnapshot doc) {
    final data = (doc.data() as Map<String, dynamic>?) ?? {};
    return Expense(
      id: doc.id,
      category: data['category'] ?? 'Other',
      amount: (data['amount'] ?? 0.0).toDouble(),
      description: data['description'] ?? '',
      dateTime: (data['dateTime'] as Timestamp?)?.toDate() ?? DateTime.now(),
      optionalNotes: data['optionalNotes'] ?? '',
      recordedBy: data['recordedBy'] ?? '',
    );
  }
}
