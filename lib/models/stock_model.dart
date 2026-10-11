import 'package:cloud_firestore/cloud_firestore.dart';

class StockItem {
  final String id;
  final String name;
  final String unit;
  final double availableQuantity;
  final double lowStockThreshold;
  final double defaultRate;
  final DateTime updatedAt;

  StockItem({
    required this.id,
    required this.name,
    this.unit = 'kg',
    required this.availableQuantity,
    this.lowStockThreshold = 50.0,
    this.defaultRate = 150.0,
    required this.updatedAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'unit': unit,
      'availableQuantity': availableQuantity,
      'lowStockThreshold': lowStockThreshold,
      'defaultRate': defaultRate,
      'updatedAt': Timestamp.fromDate(updatedAt),
    };
  }

  factory StockItem.fromFirestore(DocumentSnapshot doc) {
    final data = (doc.data() as Map<String, dynamic>?) ?? {};
    return StockItem(
      id: doc.id,
      name: data['name'] ?? '',
      unit: data['unit'] ?? 'kg',
      availableQuantity: (data['availableQuantity'] ?? 0.0).toDouble(),
      lowStockThreshold: (data['lowStockThreshold'] ?? 50.0).toDouble(),
      defaultRate: (data['defaultRate'] ?? 0.0).toDouble(),
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }
}

class StockTransaction {
  final String id;
  final String itemId;
  final String itemName;
  final String type; // 'production', 'sale', 'purchase', 'adjustment'
  final double quantityChange; // + or -
  final double balanceAfter;
  final String reason;
  final DateTime dateTime;
  final String performedBy;

  StockTransaction({
    required this.id,
    required this.itemId,
    required this.itemName,
    required this.type,
    required this.quantityChange,
    required this.balanceAfter,
    this.reason = '',
    required this.dateTime,
    this.performedBy = '',
  });

  Map<String, dynamic> toMap() {
    return {
      'itemId': itemId,
      'itemName': itemName,
      'type': type,
      'quantityChange': quantityChange,
      'balanceAfter': balanceAfter,
      'reason': reason,
      'dateTime': Timestamp.fromDate(dateTime),
      'performedBy': performedBy,
      'createdAt': FieldValue.serverTimestamp(),
    };
  }

  factory StockTransaction.fromFirestore(DocumentSnapshot doc) {
    final data = (doc.data() as Map<String, dynamic>?) ?? {};
    return StockTransaction(
      id: doc.id,
      itemId: data['itemId'] ?? '',
      itemName: data['itemName'] ?? '',
      type: data['type'] ?? '',
      quantityChange: (data['quantityChange'] ?? 0.0).toDouble(),
      balanceAfter: (data['balanceAfter'] ?? 0.0).toDouble(),
      reason: data['reason'] ?? '',
      dateTime: (data['dateTime'] as Timestamp?)?.toDate() ?? DateTime.now(),
      performedBy: data['performedBy'] ?? '',
    );
  }
}
