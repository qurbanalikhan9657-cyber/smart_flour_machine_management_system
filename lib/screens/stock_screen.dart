import 'package:flutter/material.dart';
import '../models/stock_model.dart';
import '../services/database_service.dart';

class StockScreen extends StatefulWidget {
  const StockScreen({super.key});

  @override
  State<StockScreen> createState() => _StockScreenState();
}

class _StockScreenState extends State<StockScreen> {
  final _db = DatabaseService();

  @override
  void initState() {
    super.initState();
    _db.initializeDefaultStockIfNeeded();
  }

  void _showAdjustDialog(StockItem item) {
    final qtyController = TextEditingController(text: item.availableQuantity.toStringAsFixed(1));
    final reasonController = TextEditingController(text: 'Physical audit correction');

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Adjust Stock: ${item.name}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: qtyController,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(
                labelText: 'New Quantity (${item.unit})',
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: reasonController,
              decoration: const InputDecoration(
                labelText: 'Reason for Adjustment',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              final newQty = double.tryParse(qtyController.text) ?? item.availableQuantity;
              final reason = reasonController.text.trim();
              Navigator.pop(ctx);
              await _db.adjustStock(
                itemId: item.id,
                itemName: item.name,
                newQuantity: newQty,
                reason: reason,
              );
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('${item.name} stock adjusted to $newQty ${item.unit}')),
                );
              }
            },
            child: const Text('Save Adjustment'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Stock Management'),
        backgroundColor: Colors.green,
        foregroundColor: Colors.white,
      ),
      body: StreamBuilder<List<StockItem>>(
        stream: _db.getStockItemsStream(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final items = snapshot.data ?? [];

          if (items.isEmpty) {
            return Center(
              child: ElevatedButton.icon(
                onPressed: () => _db.initializeDefaultStockIfNeeded(),
                icon: const Icon(Icons.refresh),
                label: const Text('Initialize Stock Catalog'),
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: items.length,
            itemBuilder: (context, index) {
              final item = items[index];
              final isLow = item.availableQuantity <= item.lowStockThreshold;

              return Card(
                elevation: 2,
                margin: const EdgeInsets.only(bottom: 12),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 26,
                        backgroundColor: isLow ? Colors.red.shade100 : Colors.green.shade100,
                        child: Icon(
                          Icons.inventory_2,
                          color: isLow ? Colors.red.shade800 : Colors.green.shade800,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.name,
                              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Available: ${item.availableQuantity.toStringAsFixed(1)} ${item.unit}',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                                color: isLow ? Colors.red : Colors.green.shade900,
                              ),
                            ),
                            if (isLow)
                              Text(
                                'Low Stock Alert (< ${item.lowStockThreshold} ${item.unit})',
                                style: TextStyle(fontSize: 12, color: Colors.red.shade700),
                              ),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.edit_note, size: 28),
                        tooltip: 'Adjust Quantity',
                        onPressed: () => _showAdjustDialog(item),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
