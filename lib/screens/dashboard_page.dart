import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../services/auth_service.dart';
import '../services/database_service.dart';
import '../models/stock_model.dart';
import '../models/wheat_token_model.dart';
import '../models/flour_sale_model.dart';
import '../models/customer_model.dart';
import '../models/business_profile_model.dart';
import 'wheat_token_screen.dart';
import 'flour_sale_screen.dart';
import 'stock_screen.dart';
import 'customers_screen.dart';
import 'expenses_screen.dart';
import 'business_profile_screen.dart';

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  final _db = DatabaseService();
  bool _isTestingDb = false;
  String? _lastTestResult;

  @override
  void initState() {
    super.initState();
    _db.initializeDefaultStockIfNeeded();
  }

  Future<void> _testFirestoreConnection() async {
    setState(() {
      _isTestingDb = true;
      _lastTestResult = null;
    });

    try {
      final docId = await _db.saveTestRecord();
      final latest = await _db.getLatestTestRecord();

      if (!mounted) return;

      setState(() {
        _lastTestResult = 'Success! Test Record Saved (ID: $docId)';
      });

      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Row(
            children: [
              Icon(Icons.check_circle, color: Colors.green),
              SizedBox(width: 8),
              Text('Firestore Connected!'),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('A test record was successfully written and verified in Cloud Firestore:'),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Document ID: $docId', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                    const SizedBox(height: 4),
                    Text('Collection: test_connection', style: const TextStyle(fontSize: 13)),
                    const SizedBox(height: 4),
                    Text('Tested By: ${latest?['testedBy'] ?? 'Current User'}', style: const TextStyle(fontSize: 13)),
                  ],
                ),
              ),
            ],
          ),
          actions: [
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx),
              style: ElevatedButton.styleFrom(backgroundColor: Colors.green, foregroundColor: Colors.white),
              child: const Text('OK'),
            ),
          ],
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _lastTestResult = 'Error: $e';
      });

      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Row(
            children: [
              Icon(Icons.error, color: Colors.red),
              SizedBox(width: 8),
              Text('Connection Error'),
            ],
          ),
          content: Text(
            'Failed to save test record to Cloud Firestore:\n\n$e\n\nPlease ensure your Firestore Security Rules allow authenticated users.',
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Close')),
          ],
        ),
      );
    } finally {
      if (mounted) setState(() => _isTestingDb = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    final displayName = user?.displayName?.isNotEmpty == true
        ? user!.displayName!
        : (user?.email?.split('@').first ?? 'User');

    return StreamBuilder<BusinessProfile>(
      stream: _db.getBusinessProfileStream(),
      builder: (context, profileSnapshot) {
        final profile = profileSnapshot.data ?? BusinessProfile();
        final millTitle = profile.businessName.isNotEmpty ? profile.businessName : 'Smart Flour Mill';

        return Scaffold(
          appBar: AppBar(
            title: Text(millTitle),
            backgroundColor: Colors.green,
            foregroundColor: Colors.white,
            actions: [
              IconButton(
                tooltip: 'Business Profile & Settings',
                icon: const Icon(Icons.tune),
                onPressed: () {
                  Navigator.push(context, MaterialPageRoute(builder: (_) => const BusinessProfileScreen()));
                },
              ),
              IconButton(
                tooltip: 'Logout',
                icon: const Icon(Icons.logout),
                onPressed: () async {
                  final confirm = await showDialog<bool>(
                    context: context,
                    builder: (ctx) => AlertDialog(
                      title: const Text('Logout'),
                      content: const Text('Are you sure you want to log out?'),
                      actions: [
                        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
                        ElevatedButton(
                          onPressed: () => Navigator.pop(ctx, true),
                          style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
                          child: const Text('Logout'),
                        ),
                      ],
                    ),
                  );

                  if (confirm == true) {
                    await AuthService().signOut();
                  }
                },
              ),
            ],
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // User & Mill Welcome Header
                Card(
                  elevation: 1,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  color: Colors.green.shade50,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 26,
                          backgroundColor: Colors.green,
                          child: Text(
                            displayName.isNotEmpty ? displayName[0].toUpperCase() : 'U',
                            style: const TextStyle(fontSize: 22, color: Colors.white, fontWeight: FontWeight.bold),
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(millTitle, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                              const SizedBox(height: 2),
                              Text('Operator: $displayName', style: TextStyle(color: Colors.grey.shade800, fontSize: 13, fontWeight: FontWeight.w500)),
                              Text(user?.email ?? '', style: TextStyle(color: Colors.grey.shade600, fontSize: 12)),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 16),

                // Firestore Test Banner
                Card(
                  elevation: 2,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: BorderSide(color: Colors.green.shade300),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.cloud_done, color: Colors.green),
                            const SizedBox(width: 8),
                            const Text('Cloud Firestore Status', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                            const Spacer(),
                            ElevatedButton.icon(
                              onPressed: _isTestingDb ? null : _testFirestoreConnection,
                              icon: _isTestingDb
                                  ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                                  : const Icon(Icons.flash_on, size: 18),
                              label: const Text('Test Connection'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.green,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                              ),
                            ),
                          ],
                        ),
                        if (_lastTestResult != null) ...[
                          const SizedBox(height: 8),
                          Text(
                            _lastTestResult!,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: _lastTestResult!.startsWith('Success') ? Colors.green.shade800 : Colors.red,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 20),

                // Real-time Business Metrics (Streamed from Firestore)
                const Text('Live Business Overview', style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold)),
                const SizedBox(height: 12),

                // Live metrics row 1
                Row(
                  children: [
                    Expanded(
                      child: StreamBuilder<List<StockItem>>(
                        stream: _db.getStockItemsStream(),
                        builder: (context, snapshot) {
                          final items = snapshot.data ?? [];
                          final flour = items.firstWhere(
                            (i) => i.id == 'flour',
                            orElse: () => StockItem(id: 'flour', name: 'Flour', availableQuantity: 0.0, updatedAt: DateTime.now()),
                          );
                          return _buildLiveCard(
                            title: 'Flour Stock',
                            value: '${flour.availableQuantity.toStringAsFixed(1)} kg',
                            icon: Icons.inventory_2,
                            color: Colors.green,
                            subtitle: 'Available',
                          );
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: StreamBuilder<List<WheatToken>>(
                        stream: _db.getWheatTokensStream(),
                        builder: (context, snapshot) {
                          final tokens = snapshot.data ?? [];
                          final today = DateTime.now();
                          final todayTokens = tokens.where((t) =>
                              t.dateTime.year == today.year &&
                              t.dateTime.month == today.month &&
                              t.dateTime.day == today.day);
                          final totalCut = todayTokens.fold<double>(0.0, (acc, t) => acc + t.flourCutKg);
                          return _buildLiveCard(
                            title: "Today's Cut",
                            value: '${totalCut.toStringAsFixed(1)} kg',
                            icon: Icons.precision_manufacturing,
                            color: Colors.blue,
                            subtitle: '${todayTokens.length} tokens today',
                          );
                        },
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 12),

                // Live metrics row 2
                Row(
                  children: [
                    Expanded(
                      child: StreamBuilder<List<FlourSale>>(
                        stream: _db.getFlourSalesStream(),
                        builder: (context, snapshot) {
                          final sales = snapshot.data ?? [];
                          final today = DateTime.now();
                          final todaySales = sales.where((s) =>
                              s.dateTime.year == today.year &&
                              s.dateTime.month == today.month &&
                              s.dateTime.day == today.day);
                          final totalAmount = todaySales.fold<double>(0.0, (acc, s) => acc + s.totalAmount);
                          return _buildLiveCard(
                            title: "Today's Sales",
                            value: 'Rs. ${totalAmount.toStringAsFixed(0)}',
                            icon: Icons.point_of_sale,
                            color: Colors.teal,
                            subtitle: '${todaySales.length} sales today',
                          );
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: StreamBuilder<List<Customer>>(
                        stream: _db.getCustomersStream(),
                        builder: (context, snapshot) {
                          final customers = snapshot.data ?? [];
                          final totalCredit = customers.fold<double>(0.0, (acc, c) => acc + c.outstandingBalance);
                          return _buildLiveCard(
                            title: 'Total Udhaar',
                            value: 'Rs. ${totalCredit.toStringAsFixed(0)}',
                            icon: Icons.account_balance_wallet,
                            color: Colors.red.shade700,
                            subtitle: '${customers.length} accounts',
                          );
                        },
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 24),

                // Quick Operations
                const Text('Business Modules', style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold)),
                const SizedBox(height: 12),

                GridView.count(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisCount: 2,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  childAspectRatio: 1.35,
                  children: [
                    _buildActionTile(
                      title: 'Wheat Token',
                      desc: 'Gandum Processing',
                      icon: Icons.receipt_long,
                      color: Colors.green,
                      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const WheatTokenScreen())),
                    ),
                    _buildActionTile(
                      title: 'Flour Sale',
                      desc: 'Aam Atta Sale',
                      icon: Icons.shopping_cart,
                      color: Colors.teal,
                      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const FlourSaleScreen())),
                    ),
                    _buildActionTile(
                      title: 'Stock',
                      desc: 'Flour & Items Stock',
                      icon: Icons.inventory_2,
                      color: Colors.blue,
                      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const StockScreen())),
                    ),
                    _buildActionTile(
                      title: 'Udhaar / Credit',
                      desc: 'Ledger & Recovery',
                      icon: Icons.people_alt,
                      color: Colors.orange.shade800,
                      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const CustomersScreen())),
                    ),
                    _buildActionTile(
                      title: 'Expenses',
                      desc: 'Daily Mill Expenses',
                      icon: Icons.payments,
                      color: Colors.red.shade700,
                      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ExpensesScreen())),
                    ),
                    _buildActionTile(
                      title: 'Mill Profile',
                      desc: 'Settings & Rates',
                      icon: Icons.store,
                      color: Colors.indigo,
                      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const BusinessProfileScreen())),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildLiveCard({
    required String title,
    required String value,
    required IconData icon,
    required Color color,
    required String subtitle,
  }) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(title, style: TextStyle(fontSize: 13, color: Colors.grey.shade700)),
                Icon(icon, color: color, size: 22),
              ],
            ),
            const SizedBox(height: 8),
            Text(value, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 2),
            Text(subtitle, style: TextStyle(fontSize: 11, color: Colors.grey.shade600)),
          ],
        ),
      ),
    );
  }

  Widget _buildActionTile({
    required String title,
    required String desc,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              CircleAvatar(
                radius: 20,
                backgroundColor: color.withValues(alpha: 0.12),
                child: Icon(icon, color: color, size: 22),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                  const SizedBox(height: 2),
                  Text(desc, style: TextStyle(fontSize: 11, color: Colors.grey.shade600)),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
