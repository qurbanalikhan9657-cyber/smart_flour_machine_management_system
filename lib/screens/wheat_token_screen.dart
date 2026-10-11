import 'package:flutter/material.dart';
import '../models/wheat_token_model.dart';
import '../models/customer_model.dart';
import '../services/database_service.dart';

class WheatTokenScreen extends StatefulWidget {
  const WheatTokenScreen({super.key});

  @override
  State<WheatTokenScreen> createState() => _WheatTokenScreenState();
}

class _WheatTokenScreenState extends State<WheatTokenScreen> {
  final _db = DatabaseService();

  void _openNewTokenDialog() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => const _NewTokenSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Wheat Processing / Tokens'),
        backgroundColor: Colors.green,
        foregroundColor: Colors.white,
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openNewTokenDialog,
        backgroundColor: Colors.green,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('New Token'),
      ),
      body: StreamBuilder<List<WheatToken>>(
        stream: _db.getWheatTokensStream(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final tokens = snapshot.data ?? [];

          if (tokens.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.receipt_long, size: 70, color: Colors.grey.shade400),
                  const SizedBox(height: 16),
                  const Text(
                    'No wheat processing tokens yet.',
                    style: TextStyle(fontSize: 16, color: Colors.grey),
                  ),
                  const SizedBox(height: 12),
                  ElevatedButton.icon(
                    onPressed: _openNewTokenDialog,
                    icon: const Icon(Icons.add),
                    label: const Text('Create First Token'),
                  ),
                ],
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: tokens.length,
            itemBuilder: (context, index) {
              final token = tokens[index];
              return Card(
                elevation: 2,
                margin: const EdgeInsets.only(bottom: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: token.isCredit ? Colors.orange.shade100 : Colors.green.shade100,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              'Token #${token.tokenNumber}',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: token.isCredit ? Colors.orange.shade900 : Colors.green.shade900,
                              ),
                            ),
                          ),
                          Text(
                            '${token.dateTime.day}/${token.dateTime.month}/${token.dateTime.year} ${token.dateTime.hour}:${token.dateTime.minute.toString().padLeft(2, '0')}',
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey.shade600,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              token.customerName.isNotEmpty
                                  ? token.customerName
                                  : 'Walk-in Customer',
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          if (token.isCredit)
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                color: Colors.orange.shade50,
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(color: Colors.orange),
                              ),
                              child: const Text(
                                'Udhaar',
                                style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.orange),
                              ),
                            ),
                        ],
                      ),
                      if (token.customerPhone.isNotEmpty)
                        Text(
                          'Phone: ${token.customerPhone}',
                          style: TextStyle(
                            fontSize: 13,
                            color: Colors.grey.shade700,
                          ),
                        ),
                      const Divider(height: 20),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          _buildDetailColumn('Wheat', '${token.wheatQuantityKg} kg'),
                          _buildDetailColumn(
                            'Flour Cut',
                            '${token.flourCutKg} kg (${token.flourCutPaymentType})',
                          ),
                          _buildDetailColumn(
                            token.isCredit ? 'Udhaar Added' : 'Total Cash',
                            'Rs. ${token.totalCashToPay.toStringAsFixed(0)}',
                            isBold: true,
                            color: token.isCredit ? Colors.orange.shade800 : Colors.green.shade800,
                          ),
                        ],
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

  Widget _buildDetailColumn(
    String label,
    String value, {
    bool isBold = false,
    Color? color,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: TextStyle(
            fontSize: 14,
            fontWeight: isBold ? FontWeight.bold : FontWeight.w500,
            color: color,
          ),
        ),
      ],
    );
  }
}

class _NewTokenSheet extends StatefulWidget {
  const _NewTokenSheet();

  @override
  State<_NewTokenSheet> createState() => _NewTokenSheetState();
}

class _NewTokenSheetState extends State<_NewTokenSheet> {
  final _customerNameController = TextEditingController();
  final _customerPhoneController = TextEditingController();
  final _wheatQtyController = TextEditingController(text: '40');
  final _flourCutController = TextEditingController(text: '2.0');
  final _flourRateController = TextEditingController(text: '150');
  final _cleaningChargeController = TextEditingController(text: '50');

  String _flourCutPaymentType = 'flour'; // 'flour' or 'cash'
  String? _selectedCustomerId;
  bool _isCredit = false;
  DateTime _selectedDate = DateTime.now();
  bool _isLoading = false;

  @override
  void dispose() {
    _customerNameController.dispose();
    _customerPhoneController.dispose();
    _wheatQtyController.dispose();
    _flourCutController.dispose();
    _flourRateController.dispose();
    _cleaningChargeController.dispose();
    super.dispose();
  }

  void _calculateDefaults(String val) {
    final qty = double.tryParse(val) ?? 0.0;
    if (qty > 0) {
      // 2 kg per 40 kg default
      final cut = (qty / 40.0) * 2.0;
      final cleaning = (qty / 40.0) * 50.0;
      setState(() {
        _flourCutController.text = cut.toStringAsFixed(1);
        _cleaningChargeController.text = cleaning.toStringAsFixed(0);
      });
    }
  }

  double get _calculatedTotalCash {
    final cleaning = double.tryParse(_cleaningChargeController.text) ?? 0.0;
    if (_flourCutPaymentType == 'cash') {
      final cut = double.tryParse(_flourCutController.text) ?? 0.0;
      final rate = double.tryParse(_flourRateController.text) ?? 150.0;
      return cleaning + (cut * rate);
    } else {
      return cleaning;
    }
  }

  Future<void> _pickDateTime() async {
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 1)),
    );

    if (pickedDate != null && mounted) {
      final pickedTime = await showTimePicker(
        context: context,
        initialTime: TimeOfDay.fromDateTime(_selectedDate),
      );

      if (pickedTime != null && mounted) {
        setState(() {
          _selectedDate = DateTime(
            pickedDate.year,
            pickedDate.month,
            pickedDate.day,
            pickedTime.hour,
            pickedTime.minute,
          );
        });
      }
    }
  }

  Future<void> _saveToken() async {
    final wheatQty = double.tryParse(_wheatQtyController.text) ?? 0.0;
    if (wheatQty <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter valid wheat quantity.')),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      String? custId = _selectedCustomerId;
      String custName = _customerNameController.text.trim();

      // If credit, ensure customer account exists
      if (_isCredit) {
        if (custId == null || custId.isEmpty) {
          if (custName.isEmpty) {
            throw Exception('Customer name required for credit/udhaar token.');
          }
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

      final flourCut = double.tryParse(_flourCutController.text) ?? 2.0;
      final flourRate = double.tryParse(_flourRateController.text) ?? 150.0;
      final cleaning = double.tryParse(_cleaningChargeController.text) ?? 50.0;
      final tokenNum = DateTime.now().millisecondsSinceEpoch.toString().substring(7);

      final token = WheatToken(
        id: '',
        tokenNumber: tokenNum,
        customerName: custName,
        customerPhone: _customerPhoneController.text.trim(),
        customerId: custId,
        isCredit: _isCredit,
        wheatQuantityKg: wheatQty,
        dateTime: _selectedDate,
        flourCutKg: flourCut,
        flourRatePerKg: flourRate,
        flourCutPaymentType: _flourCutPaymentType,
        cleaningCharge: cleaning,
        totalCashToPay: _calculatedTotalCash,
        flourCutAddedToStock: _flourCutPaymentType == 'flour',
      );

      await DatabaseService().createWheatToken(token);

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              _isCredit
                  ? 'Token #$tokenNum saved & added to $custName\'s Udhaar!'
                  : 'Token #$tokenNum saved successfully!',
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
                  'New Wheat Processing Token',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
            const Divider(),
            const SizedBox(height: 6),

            // Date / Time picker banner
            InkWell(
              onTap: _pickDateTime,
              borderRadius: BorderRadius.circular(8),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.grey.shade300),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.calendar_today, size: 18, color: Colors.green),
                    const SizedBox(width: 8),
                    Text(
                      'Entry Date: ${_selectedDate.day}/${_selectedDate.month}/${_selectedDate.year} ${_selectedDate.hour}:${_selectedDate.minute.toString().padLeft(2, '0')}',
                      style: const TextStyle(fontWeight: FontWeight.w500),
                    ),
                    const Spacer(),
                    const Text('Edit', style: TextStyle(color: Colors.green, fontWeight: FontWeight.bold)),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 12),

            // Credit / Cash toggle
            Container(
              decoration: BoxDecoration(
                color: _isCredit ? Colors.orange.shade50 : Colors.green.shade50,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: _isCredit ? Colors.orange.shade300 : Colors.green.shade200),
              ),
              child: SwitchListTile(
                title: Text(
                  _isCredit ? 'Payment: Credit / Udhaar' : 'Payment: Cash Received',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: _isCredit ? Colors.orange.shade900 : Colors.green.shade900,
                  ),
                ),
                subtitle: Text(_isCredit ? 'Charges will be added to customer udhaar' : 'Cash paid on delivery'),
                value: _isCredit,
                onChanged: (val) => setState(() => _isCredit = val),
              ),
            ),

            const SizedBox(height: 12),

            // Customer Selector if credit
            if (_isCredit) ...[
              StreamBuilder<List<Customer>>(
                stream: DatabaseService().getCustomersStream(),
                builder: (context, snapshot) {
                  final customers = snapshot.data ?? [];
                  if (customers.isEmpty) return const SizedBox.shrink();

                  return Column(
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

            // Customer Name & Phone
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _customerNameController,
                    decoration: InputDecoration(
                      labelText: _isCredit ? 'Customer Name *' : 'Customer Name (Optional)',
                      isDense: true,
                      border: const OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: _customerPhoneController,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(
                      labelText: 'Phone (Optional)',
                      isDense: true,
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 12),

            // Wheat Quantity
            TextField(
              controller: _wheatQtyController,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              onChanged: _calculateDefaults,
              decoration: const InputDecoration(
                labelText: 'Wheat Quantity (kg) *',
                prefixIcon: Icon(Icons.grain),
                border: OutlineInputBorder(),
              ),
            ),

            const SizedBox(height: 12),

            // Flour Cut Type
            const Text(
              'Flour Cut Payment Type:',
              style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
            ),
            const SizedBox(height: 6),
            SizedBox(
              width: double.infinity,
              child: SegmentedButton<String>(
                segments: const [
                  ButtonSegment<String>(
                    value: 'flour',
                    label: Text('Flour (Stock+)'),
                    icon: Icon(Icons.inventory_2_outlined),
                  ),
                  ButtonSegment<String>(
                    value: 'cash',
                    label: Text('Cash (Rs)'),
                    icon: Icon(Icons.attach_money),
                  ),
                ],
                selected: {_flourCutPaymentType},
                onSelectionChanged: (newSelection) {
                  setState(() => _flourCutPaymentType = newSelection.first);
                },
              ),
            ),
            const SizedBox(height: 12),

            // Flour Cut Kg & Rate
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _flourCutController,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(
                      labelText: 'Flour Cut (kg)',
                      isDense: true,
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: _flourRateController,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(
                      labelText: 'Flour Rate (Rs/kg)',
                      isDense: true,
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 12),

            // Cleaning Charge
            TextField(
              controller: _cleaningChargeController,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                labelText: 'Cleaning Charge (Rs)',
                border: OutlineInputBorder(),
              ),
            ),

            const SizedBox(height: 14),

            // Summary calculation
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: _isCredit ? Colors.orange.shade50 : Colors.green.shade50,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: _isCredit ? Colors.orange.shade200 : Colors.green.shade200),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    _isCredit ? 'Total Added to Udhaar:' : 'Total Cash to Collect:',
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                  ),
                  Text(
                    'Rs. ${_calculatedTotalCash.toStringAsFixed(0)}',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                      color: _isCredit ? Colors.orange.shade900 : Colors.green.shade900,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: _isLoading ? null : _saveToken,
                style: ElevatedButton.styleFrom(
                  backgroundColor: _isCredit ? Colors.orange.shade800 : Colors.green,
                  foregroundColor: Colors.white,
                ),
                child: _isLoading
                    ? const CircularProgressIndicator(color: Colors.white)
                    : Text(
                        _isCredit ? 'SAVE TOKEN & ADD TO UDHAAR' : 'SAVE TOKEN RECEIPT',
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
