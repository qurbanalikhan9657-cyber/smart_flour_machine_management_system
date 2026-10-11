import 'package:flutter/material.dart';
import '../models/customer_model.dart';
import '../services/database_service.dart';

class CustomerDetailScreen extends StatefulWidget {
  final Customer customer;

  const CustomerDetailScreen({super.key, required this.customer});

  @override
  State<CustomerDetailScreen> createState() => _CustomerDetailScreenState();
}

class _CustomerDetailScreenState extends State<CustomerDetailScreen> {
  final _db = DatabaseService();

  void _openReceivePaymentDialog(Customer customer) {
    final amountController = TextEditingController();
    final noteController = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Receive Payment: ${customer.name}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Balance Due: Rs. ${customer.outstandingBalance.toStringAsFixed(0)}',
              style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.red),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: amountController,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                labelText: 'Amount Received (Rs) *',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: noteController,
              decoration: const InputDecoration(
                labelText: 'Note / Receipt Info (Optional)',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              final amount = double.tryParse(amountController.text) ?? 0.0;
              if (amount <= 0) return;

              Navigator.pop(ctx);
              await _db.recordCustomerPayment(
                customerId: customer.id,
                customerName: customer.name,
                amount: amount,
                paymentMethod: 'Cash',
                note: noteController.text.trim(),
              );

              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Received Rs. ${amount.toStringAsFixed(0)} from ${customer.name}')),
                );
              }
            },
            child: const Text('Record Payment'),
          ),
        ],
      ),
    );
  }

  void _openAddCreditDialog(Customer customer) {
    final amountController = TextEditingController();
    final noteController = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Add Udhaar / Credit: ${customer.name}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: amountController,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                labelText: 'Udhaar Amount (Rs) *',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: noteController,
              decoration: const InputDecoration(
                labelText: 'Reason / Item Details *',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              final amount = double.tryParse(amountController.text) ?? 0.0;
              final note = noteController.text.trim();
              if (amount <= 0 || note.isEmpty) return;

              Navigator.pop(ctx);
              await _db.recordCreditGiven(
                customerId: customer.id,
                customerName: customer.name,
                amount: amount,
                note: note,
              );

              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Added Rs. ${amount.toStringAsFixed(0)} to ${customer.name}')),
                );
              }
            },
            child: const Text('Add Credit'),
          ),
        ],
      ),
    );
  }

  void _showReminderDialog(Customer customer) {
    final msg =
        'Dear ${customer.name}, your outstanding balance at Smart Flour Mill is Rs. ${customer.outstandingBalance.toStringAsFixed(0)}. Please clear your payment at your convenience. Thank you.';

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Payment Reminder Message'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('To: ${customer.name} (${customer.phone})', style: const TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.grey.shade100,
                borderRadius: BorderRadius.circular(8),
              ),
              child: SelectableText(msg),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Close')),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<Customer>(
      stream: _db.getCustomerStream(widget.customer.id),
      initialData: widget.customer,
      builder: (context, snapshot) {
        final customer = snapshot.data ?? widget.customer;

        return Scaffold(
          appBar: AppBar(
            title: Text('${customer.name} - Ledger'),
            backgroundColor: Colors.green,
            foregroundColor: Colors.white,
          ),
          body: Column(
            children: [
              // Customer Summary Card
              Container(
                color: Colors.green.shade50,
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    Row(
                      children: [
                        CircleAvatar(
                          radius: 26,
                          backgroundColor: Colors.green,
                          child: Text(
                            customer.name.isNotEmpty ? customer.name[0].toUpperCase() : 'C',
                            style: const TextStyle(fontSize: 22, color: Colors.white, fontWeight: FontWeight.bold),
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(customer.name, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                              Text('Phone: ${customer.phone}', style: TextStyle(color: Colors.grey.shade700)),
                              if (customer.address.isNotEmpty)
                                Text('Address: ${customer.address}', style: TextStyle(color: Colors.grey.shade600, fontSize: 12)),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        _buildStatBox('Total Udhaar', 'Rs. ${customer.totalCredit.toStringAsFixed(0)}', Colors.black87),
                        const SizedBox(width: 8),
                        _buildStatBox('Total Paid', 'Rs. ${customer.totalPaid.toStringAsFixed(0)}', Colors.green.shade800),
                        const SizedBox(width: 8),
                        _buildStatBox(
                          'Balance Due',
                          'Rs. ${customer.outstandingBalance.toStringAsFixed(0)}',
                          customer.outstandingBalance > 0 ? Colors.red.shade800 : Colors.green.shade800,
                          isHighlight: true,
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: () => _openReceivePaymentDialog(customer),
                            icon: const Icon(Icons.payment, size: 18),
                            label: const Text('Receive Payment'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.green,
                              foregroundColor: Colors.white,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => _openAddCreditDialog(customer),
                            icon: const Icon(Icons.add_shopping_cart, size: 18),
                            label: const Text('Add Credit'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        IconButton.filled(
                          onPressed: () => _showReminderDialog(customer),
                          icon: const Icon(Icons.message, size: 18),
                          tooltip: 'Send Reminder',
                          style: IconButton.styleFrom(backgroundColor: Colors.teal),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              const Padding(
                padding: EdgeInsets.fromLTRB(16, 12, 16, 8),
                child: Row(
                  children: [
                    Text('Transaction Ledger / History', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                  ],
                ),
              ),

              // Transaction List Stream
              Expanded(
                child: StreamBuilder<List<CreditTransaction>>(
                  stream: _db.getCustomerTransactionsStream(customer.id),
                  builder: (context, txSnapshot) {
                    if (txSnapshot.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator());
                    }

                    final transactions = txSnapshot.data ?? [];

                    if (transactions.isEmpty) {
                      return const Center(
                        child: Text('No credit transactions recorded yet for this customer.', style: TextStyle(color: Colors.grey)),
                      );
                    }

                    return ListView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      itemCount: transactions.length,
                      itemBuilder: (context, index) {
                        final tx = transactions[index];
                        final isPayment = tx.type == 'payment_received';

                        return Card(
                          elevation: 1,
                          margin: const EdgeInsets.only(bottom: 8),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                          child: ListTile(
                            leading: CircleAvatar(
                              backgroundColor: isPayment ? Colors.green.shade100 : Colors.red.shade100,
                              child: Icon(
                                isPayment ? Icons.arrow_downward : Icons.arrow_upward,
                                color: isPayment ? Colors.green.shade800 : Colors.red.shade800,
                              ),
                            ),
                            title: Text(
                              isPayment ? 'Payment Received' : 'Credit Given',
                              style: const TextStyle(fontWeight: FontWeight.bold),
                            ),
                            subtitle: Text(
                              '${tx.note.isNotEmpty ? '${tx.note}\n' : ''}${tx.dateTime.day}/${tx.dateTime.month}/${tx.dateTime.year} ${tx.dateTime.hour}:${tx.dateTime.minute.toString().padLeft(2, '0')}',
                            ),
                            trailing: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(
                                  '${isPayment ? '-' : '+'} Rs. ${tx.amount.toStringAsFixed(0)}',
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.bold,
                                    color: isPayment ? Colors.green.shade800 : Colors.red.shade800,
                                  ),
                                ),
                                Text(
                                  'Bal: Rs. ${tx.balanceAfter.toStringAsFixed(0)}',
                                  style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildStatBox(String title, String value, Color color, {bool isHighlight = false}) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: isHighlight ? color : Colors.grey.shade300, width: isHighlight ? 1.5 : 1),
        ),
        child: Column(
          children: [
            Text(title, style: TextStyle(fontSize: 11, color: Colors.grey.shade600)),
            const SizedBox(height: 4),
            Text(value, style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: color)),
          ],
        ),
      ),
    );
  }
}
