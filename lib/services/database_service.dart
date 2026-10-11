import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/wheat_token_model.dart';
import '../models/flour_sale_model.dart';
import '../models/stock_model.dart';
import '../models/customer_model.dart';
import '../models/expense_model.dart';
import '../models/business_profile_model.dart';

class DatabaseService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  String? get currentUserId => _auth.currentUser?.uid;

  // ================= 1. TEST CONNECTION =================

  /// Saves a test document in the `test_connection` collection to verify Firestore read/write
  Future<String> saveTestRecord() async {
    final ref = await _db.collection('test_connection').add({
      'message': 'Firestore connection verified successfully!',
      'timestamp': FieldValue.serverTimestamp(),
      'testedBy': _auth.currentUser?.email ?? 'Anonymous User',
      'userId': currentUserId ?? 'unauthenticated',
      'app': 'Smart Flour Mill Management System',
    });
    return ref.id;
  }

  /// Retrieves the latest test record
  Future<Map<String, dynamic>?> getLatestTestRecord() async {
    final snapshot = await _db
        .collection('test_connection')
        .orderBy('timestamp', descending: true)
        .limit(1)
        .get();

    if (snapshot.docs.isNotEmpty) {
      final doc = snapshot.docs.first;
      final data = doc.data();
      data['id'] = doc.id;
      return data;
    }
    return null;
  }

  // ================= 2. WHEAT PROCESSING / TOKENS =================

  /// Creates a wheat token, updates flour stock (if taken as flour), and updates customer credit (if taken on credit)
  Future<String> createWheatToken(WheatToken token) async {
    final tokenRef = _db.collection('tokens').doc();
    final flourStockRef = _db.collection('stockItems').doc('flour');
    final DocumentReference<Map<String, dynamic>>? custRef = (token.isCredit && token.customerId != null && token.customerId!.isNotEmpty)
        ? _db.collection('customers').doc(token.customerId)
        : null;

    await _db.runTransaction((transaction) async {
      // 1. ALL READS FIRST (Mandatory in Cloud Firestore transactions)
      DocumentSnapshot<Map<String, dynamic>>? stockDoc;
      if (token.flourCutAddedToStock && token.flourCutKg > 0) {
        stockDoc = await transaction.get(flourStockRef);
      }

      DocumentSnapshot<Map<String, dynamic>>? custDoc;
      if (custRef != null) {
        custDoc = await transaction.get(custRef);
      }

      // 2. ALL WRITES AFTER READS
      // 2a. Write the token document
      transaction.set(tokenRef, token.toMap());

      // 2b. If flour cut is taken as flour, add it to general mill flour stock
      if (token.flourCutAddedToStock && token.flourCutKg > 0) {
        double currentQty = 0.0;
        if (stockDoc != null && stockDoc.exists) {
          final data = stockDoc.data();
          currentQty = (data?['availableQuantity'] ?? 0.0).toDouble();
        }

        final newQty = currentQty + token.flourCutKg;

        transaction.set(
          flourStockRef,
          {
            'name': 'Flour',
            'unit': 'kg',
            'availableQuantity': newQty,
            'updatedAt': FieldValue.serverTimestamp(),
          },
          SetOptions(merge: true),
        );

        // Record stock transaction log
        final txRef = _db.collection('stockTransactions').doc();
        transaction.set(txRef, {
          'itemId': 'flour',
          'itemName': 'Flour',
          'type': 'production',
          'quantityChange': token.flourCutKg,
          'balanceAfter': newQty,
          'reason': 'Wheat Token #${token.tokenNumber} Flour Cut',
          'dateTime': Timestamp.fromDate(token.dateTime),
          'performedBy': token.createdBy.isNotEmpty ? token.createdBy : (currentUserId ?? ''),
          'createdAt': FieldValue.serverTimestamp(),
        });
      }

      // 2c. If processing charges are taken on credit (Udhaar), update customer ledger
      if (custDoc != null && custDoc.exists) {
        final custData = custDoc.data();
        final oldCredit = (custData?['totalCredit'] ?? 0.0).toDouble();
        final oldBalance = (custData?['outstandingBalance'] ?? 0.0).toDouble();

        final newCredit = oldCredit + token.totalCashToPay;
        final newBalance = oldBalance + token.totalCashToPay;

        transaction.update(custRef!, {
          'totalCredit': newCredit,
          'outstandingBalance': newBalance,
        });

        final creditTxRef = _db.collection('creditTransactions').doc();
        transaction.set(creditTxRef, {
          'customerId': token.customerId,
          'customerName': token.customerName,
          'type': 'credit_given',
          'amount': token.totalCashToPay,
          'balanceAfter': newBalance,
          'note': 'Wheat Token #${token.tokenNumber}: ${token.wheatQuantityKg} kg processing',
          'paymentMethod': 'Credit (Udhaar)',
          'dateTime': Timestamp.fromDate(token.dateTime),
          'recordedBy': token.createdBy.isNotEmpty ? token.createdBy : (_auth.currentUser?.email ?? ''),
          'createdAt': FieldValue.serverTimestamp(),
        });
      }
    });

    return tokenRef.id;
  }

  /// Stream of all wheat processing tokens
  Stream<List<WheatToken>> getWheatTokensStream() {
    return _db
        .collection('tokens')
        .orderBy('dateTime', descending: true)
        .snapshots()
        .map((snapshot) =>
            snapshot.docs.map((doc) => WheatToken.fromFirestore(doc)).toList());
  }

  // ================= 3. FLOUR SALES =================

  /// Records flour sale, decrements stock, and updates customer credit if applicable
  Future<String> recordFlourSale(FlourSale sale) async {
    final saleRef = _db.collection('flourSales').doc();
    final flourStockRef = _db.collection('stockItems').doc('flour');
    final DocumentReference<Map<String, dynamic>>? custRef = (sale.isCredit && sale.customerId != null && sale.customerId!.isNotEmpty)
        ? _db.collection('customers').doc(sale.customerId)
        : null;

    await _db.runTransaction((transaction) async {
      // 1. ALL READS FIRST (Mandatory in Cloud Firestore transactions)
      final stockDoc = await transaction.get(flourStockRef);

      DocumentSnapshot<Map<String, dynamic>>? custDoc;
      if (custRef != null) {
        custDoc = await transaction.get(custRef);
      }

      double currentStock = 0.0;
      if (stockDoc.exists) {
        final stockData = stockDoc.data();
        currentStock = (stockData?['availableQuantity'] ?? 0.0).toDouble();
      }

      final newStock = (currentStock - sale.quantityKg) < 0 ? 0.0 : (currentStock - sale.quantityKg);

      // 2. ALL WRITES AFTER READS
      // 2a. Record sale
      transaction.set(saleRef, sale.toMap());

      // 2b. Decrement flour stock
      transaction.set(
        flourStockRef,
        {
          'name': 'Flour',
          'unit': 'kg',
          'availableQuantity': newStock,
          'updatedAt': FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );

      // 2c. Log stock transaction
      final txRef = _db.collection('stockTransactions').doc();
      transaction.set(txRef, {
        'itemId': 'flour',
        'itemName': 'Flour',
        'type': 'sale',
        'quantityChange': -sale.quantityKg,
        'balanceAfter': newStock,
        'reason': 'Flour Sale to ${sale.customerName}',
        'dateTime': Timestamp.fromDate(sale.dateTime),
        'performedBy': sale.createdBy,
        'createdAt': FieldValue.serverTimestamp(),
      });

      // 2d. If credit sale, update customer balance and ledger
      if (custDoc != null && custDoc.exists) {
        final custData = custDoc.data();
        final oldCredit = (custData?['totalCredit'] ?? 0.0).toDouble();
        final oldBalance = (custData?['outstandingBalance'] ?? 0.0).toDouble();

        final newCredit = oldCredit + sale.totalAmount;
        final newBalance = oldBalance + sale.totalAmount;

        transaction.update(custRef!, {
          'totalCredit': newCredit,
          'outstandingBalance': newBalance,
        });

        final creditTxRef = _db.collection('creditTransactions').doc();
        transaction.set(creditTxRef, {
          'customerId': sale.customerId,
          'customerName': sale.customerName,
          'type': 'credit_given',
          'amount': sale.totalAmount,
          'balanceAfter': newBalance,
          'note': 'Flour Sale: ${sale.quantityKg} kg @ Rs. ${sale.ratePerKg.toStringAsFixed(0)}',
          'paymentMethod': 'Credit (Udhaar)',
          'dateTime': Timestamp.fromDate(sale.dateTime),
          'recordedBy': sale.createdBy.isNotEmpty ? sale.createdBy : (_auth.currentUser?.email ?? ''),
          'createdAt': FieldValue.serverTimestamp(),
        });
      }
    });

    return saleRef.id;
  }

  /// Stream of flour sales
  Stream<List<FlourSale>> getFlourSalesStream() {
    return _db
        .collection('flourSales')
        .orderBy('dateTime', descending: true)
        .snapshots()
        .map((snapshot) =>
            snapshot.docs.map((doc) => FlourSale.fromFirestore(doc)).toList());
  }

  // ================= 4. STOCK MANAGEMENT =================

  /// Initializes default stock items (Flour, Wheat, Rice, Maize) if they do not exist
  Future<void> initializeDefaultStockIfNeeded() async {
    final defaults = [
      {'id': 'flour', 'name': 'Flour', 'unit': 'kg', 'qty': 250.0, 'threshold': 50.0, 'rate': 150.0},
      {'id': 'wheat', 'name': 'Wheat', 'unit': 'kg', 'qty': 500.0, 'threshold': 100.0, 'rate': 130.0},
      {'id': 'rice', 'name': 'Rice', 'unit': 'kg', 'qty': 100.0, 'threshold': 30.0, 'rate': 280.0},
      {'id': 'maize', 'name': 'Maize', 'unit': 'kg', 'qty': 80.0, 'threshold': 20.0, 'rate': 110.0},
    ];

    for (final item in defaults) {
      final docRef = _db.collection('stockItems').doc(item['id'] as String);
      final doc = await docRef.get();
      if (!doc.exists) {
        await docRef.set({
          'name': item['name'],
          'unit': item['unit'],
          'availableQuantity': item['qty'],
          'lowStockThreshold': item['threshold'],
          'defaultRate': item['rate'],
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }
    }
  }

  /// Stream of stock items
  Stream<List<StockItem>> getStockItemsStream() {
    return _db.collection('stockItems').snapshots().map((snapshot) =>
        snapshot.docs.map((doc) => StockItem.fromFirestore(doc)).toList());
  }

  /// Manually adjust stock quantity with audit reason
  Future<void> adjustStock({
    required String itemId,
    required String itemName,
    required double newQuantity,
    required String reason,
  }) async {
    final docRef = _db.collection('stockItems').doc(itemId);
    final doc = await docRef.get();
    final oldQty = doc.exists ? (doc.data()?['availableQuantity'] ?? 0.0).toDouble() : 0.0;
    final change = newQuantity - oldQty;

    await docRef.set({
      'name': itemName,
      'availableQuantity': newQuantity,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    await _db.collection('stockTransactions').add({
      'itemId': itemId,
      'itemName': itemName,
      'type': 'adjustment',
      'quantityChange': change,
      'balanceAfter': newQuantity,
      'reason': reason,
      'dateTime': FieldValue.serverTimestamp(),
      'performedBy': _auth.currentUser?.email ?? '',
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  // ================= 5. CUSTOMERS & CREDIT (UDHAAR) =================

  /// Adds a new customer
  Future<String> addCustomer(Customer customer) async {
    final ref = await _db.collection('customers').add(customer.toMap());
    return ref.id;
  }

  /// Stream of customers
  Stream<List<Customer>> getCustomersStream() {
    return _db
        .collection('customers')
        .orderBy('name')
        .snapshots()
        .map((snapshot) =>
            snapshot.docs.map((doc) => Customer.fromFirestore(doc)).toList());
  }

  /// Stream of a single customer
  Stream<Customer> getCustomerStream(String customerId) {
    return _db
        .collection('customers')
        .doc(customerId)
        .snapshots()
        .map((doc) => Customer.fromFirestore(doc));
  }

  /// Stream of transactions for a specific customer
  Stream<List<CreditTransaction>> getCustomerTransactionsStream(String customerId) {
    return _db
        .collection('creditTransactions')
        .where('customerId', isEqualTo: customerId)
        .snapshots()
        .map((snapshot) {
          final list = snapshot.docs.map((doc) => CreditTransaction.fromFirestore(doc)).toList();
          list.sort((a, b) => b.dateTime.compareTo(a.dateTime));
          return list;
        });
  }

  /// Records payment received from customer to reduce outstanding udhaar
  Future<void> recordCustomerPayment({
    required String customerId,
    required String customerName,
    required double amount,
    required String paymentMethod,
    required String note,
  }) async {
    final custRef = _db.collection('customers').doc(customerId);

    await _db.runTransaction((transaction) async {
      final doc = await transaction.get(custRef);
      if (!doc.exists) throw Exception('Customer not found');

      final currentPaid = (doc.data()?['totalPaid'] ?? 0.0).toDouble();
      final currentBalance = (doc.data()?['outstandingBalance'] ?? 0.0).toDouble();

      final newPaid = currentPaid + amount;
      final newBalance = currentBalance - amount;

      transaction.update(custRef, {
        'totalPaid': newPaid,
        'outstandingBalance': newBalance,
      });

      final txRef = _db.collection('creditTransactions').doc();
      transaction.set(txRef, {
        'customerId': customerId,
        'customerName': customerName,
        'type': 'payment_received',
        'amount': amount,
        'balanceAfter': newBalance,
        'note': note.isNotEmpty ? note : 'Cash payment against credit',
        'paymentMethod': paymentMethod,
        'dateTime': Timestamp.now(),
        'recordedBy': _auth.currentUser?.email ?? '',
        'createdAt': FieldValue.serverTimestamp(),
      });
    });
  }

  /// Records additional credit (udhaar) given directly to a customer
  Future<void> recordCreditGiven({
    required String customerId,
    required String customerName,
    required double amount,
    required String note,
  }) async {
    final custRef = _db.collection('customers').doc(customerId);

    await _db.runTransaction((transaction) async {
      final doc = await transaction.get(custRef);
      if (!doc.exists) throw Exception('Customer not found');

      final currentCredit = (doc.data()?['totalCredit'] ?? 0.0).toDouble();
      final currentBalance = (doc.data()?['outstandingBalance'] ?? 0.0).toDouble();

      final newCredit = currentCredit + amount;
      final newBalance = currentBalance + amount;

      transaction.update(custRef, {
        'totalCredit': newCredit,
        'outstandingBalance': newBalance,
      });

      final txRef = _db.collection('creditTransactions').doc();
      transaction.set(txRef, {
        'customerId': customerId,
        'customerName': customerName,
        'type': 'credit_given',
        'amount': amount,
        'balanceAfter': newBalance,
        'note': note.isNotEmpty ? note : 'Direct credit given',
        'paymentMethod': 'Credit (Udhaar)',
        'dateTime': Timestamp.now(),
        'recordedBy': _auth.currentUser?.email ?? '',
        'createdAt': FieldValue.serverTimestamp(),
      });
    });
  }

  // ================= 6. EXPENSES =================

  /// Adds an operating expense
  Future<String> addExpense(Expense expense) async {
    final ref = await _db.collection('expenses').add(expense.toMap());
    return ref.id;
  }

  /// Stream of expenses
  Stream<List<Expense>> getExpensesStream() {
    return _db
        .collection('expenses')
        .orderBy('dateTime', descending: true)
        .snapshots()
        .map((snapshot) =>
            snapshot.docs.map((doc) => Expense.fromFirestore(doc)).toList());
  }

  // ================= 7. BUSINESS PROFILE =================

  /// Fetches business profile stream
  Stream<BusinessProfile> getBusinessProfileStream() {
    return _db
        .collection('settings')
        .doc('businessProfile')
        .snapshots()
        .map((doc) => BusinessProfile.fromFirestore(doc));
  }

  /// Updates business profile
  Future<void> saveBusinessProfile(BusinessProfile profile) async {
    await _db
        .collection('settings')
        .doc('businessProfile')
        .set(profile.toMap(), SetOptions(merge: true));
  }
}
