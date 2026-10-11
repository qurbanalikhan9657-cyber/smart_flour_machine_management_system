import 'package:flutter/material.dart';
import '../models/flour_sale_model.dart';
import '../models/customer_model.dart';
import '../services/database_service.dart';

class FlourSaleScreen extends StatefulWidget {
  const FlourSaleScreen({super.key});

  @override
  State<FlourSaleScreen> createState() => _FlourSaleScreenState();
}

class _FlourSaleScreenState extends State<FlourSaleScreen> {
  final _db = DatabaseService();

  void _openNewSaleSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => const _NewSaleSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Flour Sales / Atta Sale'),
        backgroundColor: Colors.green,
        foregroundColor: Colors.white,
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openNewSaleSheet,
        backgroundColor: Colors.green,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_shopping_cart),
        label: const Text('New Flour Sale'),
      ),
      body: StreamBuilder<List<FlourSale>>(
        stream: _db.getFlourSalesStream(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final sales = snapshot.data ?? [];

          if (sales.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.shopping_bag_outlined, size: 70, color: Colors.grey.shade400),
                  const SizedBox(height: 16),
                  const Text(
                    'No flour sales recorded yet.',
                    style: TextStyle(fontSize: 16, color: Colors.grey),
                  ),
                  const SizedBox(height: 12),
                  ElevatedButton.icon(
                    onPressed: _openNewSaleSheet,
                    icon: const Icon(Icons.add),
                    label: const Text('Record First Sale'),
                  ),
                ],
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: sales.length,
            itemBuilder: (context, index) {
              final sale = sales[index];
              return Card(
                elevation: 2,
                margin: const EdgeInsets.only(bottom: 12),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: sale.isCredit ? Colors.orange.shade100 : Colors.green.shade100,
                    child: Icon(
                      sale.isCredit ? Icons.credit_card : Icons.attach_money,
                      color: sale.isCredit ? Colors.orange.shade800 : Colors.green.shade800,
                    ),
                  ),
                  title: Text(
                    sale.customerName,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: Text(
                    '${sale.quantityKg} kg @ Rs. ${sale.ratePerKg.toStringAsFixed(0)}/kg\n${sale.dateTime.day}/${sale.dateTime.month}/${sale.dateTime.year} • ${sale.paymentMethod}',
                  ),
                  trailing: Text(
                    'Rs. ${sale.totalAmount.toStringAsFixed(0)}',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: sale.isCredit ? Colors.orange.shade800 : Colors.green.shade800,
                    ),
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

class _NewSaleSheet extends StatefulWidget {
  const _NewSaleSheet();

  @override
  State<_NewSaleSheet> createState() => _NewSaleSheetState();
}

class _NewSaleSheetState extends State<_NewSaleSheet> {
  final _customerNameController = TextEditingController(text: 'Walk-in Customer');
  final _customerPhoneController = TextEditingController();
  final _qtyController = TextEditingController(text: '10');
  final _rateController = TextEditingController(text: '150');

  String? _selectedCustomerId;
  bool _isCredit = false;
  bool _isLoading = false;

  @override
  void dispose() {
    _customerNameController.dispose();
    _customerPhoneController.dispose();
    _qtyController.dispose();
    _rateController.dispose();
    super.dispose();
  }

  double get _totalAmount {
    final qty = double.tryParse(_qtyController.text) ?? 0.0;
    final rate = double.tryParse(_rateController.text) ?? 0.0;
    return qty * rate;
  }

  Future<void> _recordSale() async {
    final qty = double.tryParse(_qtyController.text) ?? 0.0;
    final rate = double.tryParse(_rateController.text) ?? 0.0;

    if (qty <= 0 || rate <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter valid quantity and rate.')),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      String? custId = _selectedCustomerId;
      String custName = _customerNameController.text.trim();

      if (custName.isEmpty) custName = 'Walk-in Customer';

      // If this is a credit sale, ensure a customer record exists
      if (_isCredit) {
        if (custId == null || custId.isEmpty) {
          if (custName == 'Walk-in Customer') {
            throw Exception('Please specify customer name for credit/udhaar sale.');
          }
          // Auto-create customer
          custId = await DatabaseService().addCustomer(
            Customer(
              id: '',
              name: custName,
              phone: _customerPhoneController.text.trim(),
              createdAt: DateTime.now(),
            ),
          );
        }
      }

      final sale = FlourSale(
        id: '',
        customerName: custName,
        customerId: custId,
        quantityKg: qty,
        ratePerKg: rate,
        totalAmount: qty * rate,
        isCredit: _isCredit,
        paymentMethod: _isCredit ? 'Credit (Udhaar)' : 'Cash',
        dateTime: DateTime.now(),
      );

      await DatabaseService().recordFlourSale(sale);

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              _isCredit
                  ? 'Credit sale of $qty kg recorded and added to $custName\'s Udhaar!'
                  : 'Cash sale of $qty kg flour recorded!',
            ),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: ${e.toString().replaceAll('Exception: ', '')}'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Record Flour Sale',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
            const Divider(),
            const SizedBox(height: 10),

            // Credit / Cash Switch
            Container(
              decoration: BoxDecoration(
                color: _isCredit ? Colors.orange.shade50 : Colors.green.shade50,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: _isCredit ? Colors.orange.shade300 : Colors.green.shade200),
              ),
              child: SwitchListTile(
                title: Text(
                  _isCredit ? 'Sale Type: Credit / Udhaar' : 'Sale Type: Cash Sale',
                  style: TextStyle(fontWeight: FontWeight.bold, color: _isCredit ? Colors.orange.shade900 : Colors.green.shade900),
                ),
                subtitle: Text(_isCredit ? 'Will update customer udhaar ledger' : 'Immediate cash payment'),
                value: _isCredit,
                onChanged: (val) {
                  setState(() {
                    _isCredit = val;
                    if (_isCredit && _customerNameController.text == 'Walk-in Customer') {
                      _customerNameController.clear();
                    }
                  });
                },
              ),
            ),

            const SizedBox(height: 12),

            // If Credit, offer Customer selection from database
            if (_isCredit) ...[
              StreamBuilder<List<Customer>>(
                stream: DatabaseService().getCustomersStream(),
                builder: (context, snapshot) {
                  final customers = snapshot.data ?? [];
                  if (customers.isEmpty) {
                    return const SizedBox.shrink();
                  }

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      DropdownButtonFormField<String>(
                        decoration: const InputDecoration(
                          labelText: 'Select Existing Customer',
                          border: OutlineInputBorder(),
                          prefixIcon: Icon(Icons.person_search),
                        ),
                        initialValue: _selectedCustomerId,
                        items: [
                          const DropdownMenuItem(value: null, child: Text('[+] Type New Customer Below')),
                          ...customers.map(
                            (c) => DropdownMenuItem(
                              value: c.id,
                              child: Text('${c.name} (${c.phone}) - Bal: Rs.${c.outstandingBalance.toStringAsFixed(0)}'),
                            ),
                          ),
                        ],
                        onChanged: (val) {
                          setState(() {
                            _selectedCustomerId = val;
                            if (val != null) {
                              final match = customers.firstWhere((c) => c.id == val);
                              _customerNameController.text = match.name;
                              _customerPhoneController.text = match.phone;
                            }
                          });
                        },
                      ),
                      const SizedBox(height: 12),
                    ],
                  );
                },
              ),
            ],

            TextField(
              controller: _customerNameController,
              decoration: InputDecoration(
                labelText: _isCredit ? 'Customer Name *' : 'Customer Name (Default: Walk-in)',
                border: const OutlineInputBorder(),
                prefixIcon: const Icon(Icons.person),
              ),
            ),

            if (_isCredit) ...[
              const SizedBox(height: 12),
              TextField(
                controller: _customerPhoneController,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(
                  labelText: 'Customer Phone Number',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.phone),
                ),
              ),
            ],

            const SizedBox(height: 12),

            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _qtyController,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    onChanged: (val) => setState(() {}),
                    decoration: const InputDecoration(
                      labelText: 'Quantity (kg)',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.scale),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextField(
                    controller: _rateController,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    onChanged: (val) => setState(() {}),
                    decoration: const InputDecoration(
                      labelText: 'Rate (Rs/kg)',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.attach_money),
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 14),

            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.green.shade50,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.green.shade200),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Total Amount:', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                  Text(
                    'Rs. ${_totalAmount.toStringAsFixed(0)}',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.green.shade900),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: _isLoading ? null : _recordSale,
                style: ElevatedButton.styleFrom(
                  backgroundColor: _isCredit ? Colors.orange.shade800 : Colors.green,
                  foregroundColor: Colors.white,
                ),
                child: _isLoading
                    ? const CircularProgressIndicator(color: Colors.white)
                    : Text(
                        _isCredit ? 'RECORD CREDIT SALE (UDHAAR)' : 'CONFIRM CASH SALE',
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
