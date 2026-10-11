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

  @override
  void initState() {
    super.initState();
    _db.initializeDefaultStockIfNeeded();
  }

  Future<void> _testFirestoreConnection() async {
    setState(() {
      _isTestingDb = true;
    });

    try {
      final docId = await _db.saveTestRecord();
      final latest = await _db.getLatestTestRecord();

      if (!mounted) return;

      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Row(
            children: [
              Icon(Icons.check_circle, color: Color(0xFF2E7D32), size: 28),
              SizedBox(width: 10),
              Text('Firestore Online', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Firebase Cloud Firestore successfully verified with live read/write:'),
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFF1F8E9),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFFA5D6A7)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Document ID: $docId', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                    const SizedBox(height: 4),
                    const Text('Collection: test_connection', style: TextStyle(fontSize: 12)),
                    const SizedBox(height: 4),
                    Text('Operator: ${latest?['testedBy'] ?? 'Current User'}', style: const TextStyle(fontSize: 12)),
                  ],
                ),
              ),
            ],
          ),
          actions: [
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF2E7D32),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
              child: const Text('OK'),
            ),
          ],
        ),
      );
    } catch (e) {
      if (!mounted) return;

      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Row(
            children: [
              Icon(Icons.error_outline, color: Colors.red, size: 28),
              SizedBox(width: 10),
              Text('Connection Error', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
            ],
          ),
          content: Text('$e'),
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
        : (user?.email?.split('@').first ?? 'Operator');

    return StreamBuilder<BusinessProfile>(
      stream: _db.getBusinessProfileStream(),
      builder: (context, profileSnapshot) {
        final profile = profileSnapshot.data ?? BusinessProfile();
        final millTitle = profile.businessName.isNotEmpty ? profile.businessName : 'Smart Flour Mill';

        return Scaffold(
          backgroundColor: const Color(0xFFF6F8FA),
          body: SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final isWide = constraints.maxWidth > 650;

                return SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(minHeight: constraints.maxHeight - 20),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // 1. Sleek Compact Header
                        _buildCompactHeader(millTitle, displayName, user?.email),

                        const SizedBox(height: 10),

                        // 2. Live Key Stats (4 Compact KPI Cards)
                        _buildLiveStatsSection(isWide),

                        const SizedBox(height: 12),

                        // 3. Section Title with quick status
                        Row(
                          children: [
                            Container(
                              width: 4,
                              height: 16,
                              decoration: BoxDecoration(
                                color: const Color(0xFF2E7D32),
                                borderRadius: BorderRadius.circular(2),
                              ),
                            ),
                            const SizedBox(width: 8),
                            const Text(
                              'Business Modules',
                              style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Color(0xFF1E293B)),
                            ),
                            const Spacer(),
                            // Quick Firestore Test Chip
                            InkWell(
                              onTap: _isTestingDb ? null : _testFirestoreConnection,
                              borderRadius: BorderRadius.circular(20),
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color: Colors.green.shade50,
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(color: Colors.green.shade200),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    _isTestingDb
                                        ? const SizedBox(
                                            width: 10,
                                            height: 10,
                                            child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF2E7D32)),
                                          )
                                        : const Icon(Icons.cloud_done, size: 13, color: Color(0xFF2E7D32)),
                                    const SizedBox(width: 5),
                                    Text(
                                      _isTestingDb ? 'Testing...' : 'Live Cloud',
                                      style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Colors.green.shade800),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 8),

                        // 4. Compact 6-Module Grid (Fits perfectly on one screen)
                        _buildModulesGrid(context, isWide),

                        const SizedBox(height: 8),

                        // 5. Minimal Footer
                        Center(
                          child: Text(
                            'Smart Flour Mill System • Cloud Powered',
                            style: TextStyle(fontSize: 11, color: Colors.grey.shade500),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        );
      },
    );
  }

  // ================= 1. COMPACT MODERN HEADER =================
  Widget _buildCompactHeader(String millTitle, String displayName, String? email) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF1B5E20), Color(0xFF2E7D32)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF1B5E20).withValues(alpha: 0.22),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          // Logo / Avatar
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.18),
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white.withValues(alpha: 0.35), width: 1.5),
            ),
            child: Center(
              child: Text(
                displayName.isNotEmpty ? displayName[0].toUpperCase() : 'M',
                style: const TextStyle(fontSize: 19, color: Colors.white, fontWeight: FontWeight.bold),
              ),
            ),
          ),
          const SizedBox(width: 12),
          // Mill Title & Operator
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  millTitle,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                    letterSpacing: 0.3,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  'Operator: $displayName',
                  style: TextStyle(fontSize: 12, color: Colors.white.withValues(alpha: 0.90)),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          // Header Action Buttons
          IconButton(
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(),
            tooltip: 'Profile & Settings',
            icon: const Icon(Icons.tune, color: Colors.white, size: 20),
            onPressed: () {
              Navigator.push(context, MaterialPageRoute(builder: (_) => const BusinessProfileScreen()));
            },
          ),
          const SizedBox(width: 12),
          IconButton(
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(),
            tooltip: 'Logout',
            icon: const Icon(Icons.logout, color: Colors.white, size: 20),
            onPressed: () => _confirmLogout(context),
          ),
        ],
      ),
    );
  }

  // ================= 2. COMPACT LIVE STATS SECTION =================
  Widget _buildLiveStatsSection(bool isWide) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final cardWidth = isWide ? (constraints.maxWidth - 36) / 4 : (constraints.maxWidth - 10) / 2;

        return Wrap(
          spacing: 10,
          runSpacing: 8,
          children: [
            // Stat 1: Flour Stock
            SizedBox(
              width: cardWidth,
              child: StreamBuilder<List<StockItem>>(
                stream: _db.getStockItemsStream(),
                builder: (context, snapshot) {
                  final items = snapshot.data ?? [];
                  final flour = items.firstWhere(
                    (i) => i.id == 'flour',
                    orElse: () => StockItem(id: 'flour', name: 'Flour', availableQuantity: 0.0, updatedAt: DateTime.now()),
                  );
                  return _buildKpiCard(
                    title: 'Flour Stock',
                    value: '${flour.availableQuantity.toStringAsFixed(1)} kg',
                    subtitle: 'Tayyar Atta',
                    icon: Icons.inventory_2,
                    color: const Color(0xFF2E7D32),
                    bgColor: const Color(0xFFE8F5E9),
                  );
                },
              ),
            ),

            // Stat 2: Today's Cut
            SizedBox(
              width: cardWidth,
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
                  return _buildKpiCard(
                    title: "Today's Cut",
                    value: '${totalCut.toStringAsFixed(1)} kg',
                    subtitle: '${todayTokens.length} Tokens Today',
                    icon: Icons.precision_manufacturing,
                    color: const Color(0xFF1976D2),
                    bgColor: const Color(0xFFE3F2FD),
                  );
                },
              ),
            ),

            // Stat 3: Today's Sales
            SizedBox(
              width: cardWidth,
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
                  return _buildKpiCard(
                    title: "Today's Sale",
                    value: 'Rs. ${totalAmount.toStringAsFixed(0)}',
                    subtitle: '${todaySales.length} Sales Today',
                    icon: Icons.point_of_sale,
                    color: const Color(0xFF00897B),
                    bgColor: const Color(0xFFE0F2F1),
                  );
                },
              ),
            ),

            // Stat 4: Total Udhaar
            SizedBox(
              width: cardWidth,
              child: StreamBuilder<List<Customer>>(
                stream: _db.getCustomersStream(),
                builder: (context, snapshot) {
                  final customers = snapshot.data ?? [];
                  final totalCredit = customers.fold<double>(0.0, (acc, c) => acc + c.outstandingBalance);
                  return _buildKpiCard(
                    title: 'Total Udhaar',
                    value: 'Rs. ${totalCredit.toStringAsFixed(0)}',
                    subtitle: '${customers.length} Khata Accounts',
                    icon: Icons.account_balance_wallet,
                    color: const Color(0xFFD32F2F),
                    bgColor: const Color(0xFFFFEBEE),
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }

  // ================= 3. COMPACT KPI CARD =================
  Widget _buildKpiCard({
    required String title,
    required String value,
    required String subtitle,
    required IconData icon,
    required Color color,
    required Color bgColor,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 5,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: bgColor,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: color, size: 19),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.w500, color: Colors.grey.shade600),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  value,
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Color(0xFF1E293B)),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  subtitle,
                  style: TextStyle(fontSize: 10, color: Colors.grey.shade500),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ================= 4. COMPACT 6 MODULES GRID =================
  Widget _buildModulesGrid(BuildContext context, bool isWide) {
    final modules = [
      _ModuleItem(
        title: 'Wheat Token',
        subtitle: 'Gandum Token & Pisai',
        icon: Icons.receipt_long,
        color: const Color(0xFF2E7D32),
        bgColor: const Color(0xFFE8F5E9),
        screen: const WheatTokenScreen(),
      ),
      _ModuleItem(
        title: 'Flour Sale',
        subtitle: 'Atta Farokht (Cash/Credit)',
        icon: Icons.shopping_cart,
        color: const Color(0xFF00897B),
        bgColor: const Color(0xFFE0F2F1),
        screen: const FlourSaleScreen(),
      ),
      _ModuleItem(
        title: 'Stock / Inventory',
        subtitle: 'Atta, Gandum & Items',
        icon: Icons.inventory_2,
        color: const Color(0xFF1976D2),
        bgColor: const Color(0xFFE3F2FD),
        screen: const StockScreen(),
      ),
      _ModuleItem(
        title: 'Udhaar / Customers',
        subtitle: 'Khata Ledger & Wasooli',
        icon: Icons.people_alt,
        color: const Color(0xFFE65100),
        bgColor: const Color(0xFFFFF3E0),
        screen: const CustomersScreen(),
      ),
      _ModuleItem(
        title: 'Mill Expenses',
        subtitle: 'Bijli, Labour & Kharch',
        icon: Icons.payments,
        color: const Color(0xFFD32F2F),
        bgColor: const Color(0xFFFFEBEE),
        screen: const ExpensesScreen(),
      ),
      _ModuleItem(
        title: 'Mill Profile & Rates',
        subtitle: 'Rates, Contact & Settings',
        icon: Icons.store,
        color: const Color(0xFF512DA8),
        bgColor: const Color(0xFFEDE7F6),
        screen: const BusinessProfileScreen(),
      ),
    ];

    final crossAxisCount = isWide ? 3 : 2;

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: modules.length,
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: crossAxisCount,
        crossAxisSpacing: 10,
        mainAxisSpacing: 8,
        childAspectRatio: isWide ? 2.6 : 2.1,
      ),
      itemBuilder: (context, index) {
        final mod = modules[index];
        return Material(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () {
              Navigator.push(context, MaterialPageRoute(builder: (_) => mod.screen));
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.grey.shade200),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.02),
                    blurRadius: 4,
                    offset: const Offset(0, 1),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: mod.bgColor,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(mod.icon, color: mod.color, size: 21),
                  ),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          mod.title,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF1E293B),
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          mod.subtitle,
                          style: TextStyle(
                            fontSize: 10,
                            color: Colors.grey.shade600,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  Icon(Icons.chevron_right, size: 16, color: Colors.grey.shade400),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  // ================= 5. LOGOUT CONFIRMATION =================
  Future<void> _confirmLogout(BuildContext context) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        title: const Text('Logout', style: TextStyle(fontWeight: FontWeight.bold)),
        content: const Text('Are you sure you want to log out from the system?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            child: const Text('Logout'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await AuthService().signOut();
    }
  }
}

class _ModuleItem {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final Color bgColor;
  final Widget screen;

  _ModuleItem({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.bgColor,
    required this.screen,
  });
}
