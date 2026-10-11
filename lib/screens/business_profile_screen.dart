import 'package:flutter/material.dart';
import '../models/business_profile_model.dart';
import '../services/database_service.dart';

class BusinessProfileScreen extends StatefulWidget {
  const BusinessProfileScreen({super.key});

  @override
  State<BusinessProfileScreen> createState() => _BusinessProfileScreenState();
}

class _BusinessProfileScreenState extends State<BusinessProfileScreen> {
  final _db = DatabaseService();

  final _businessNameController = TextEditingController();
  final _ownerNameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _whatsappController = TextEditingController();
  final _addressController = TextEditingController();
  final _emailController = TextEditingController();
  final _flourCutController = TextEditingController(text: '2.0');
  final _flourRateController = TextEditingController(text: '150');
  final _cleaningChargeController = TextEditingController(text: '50');

  bool _isLoading = false;
  bool _isInitialized = false;

  @override
  void dispose() {
    _businessNameController.dispose();
    _ownerNameController.dispose();
    _phoneController.dispose();
    _whatsappController.dispose();
    _addressController.dispose();
    _emailController.dispose();
    _flourCutController.dispose();
    _flourRateController.dispose();
    _cleaningChargeController.dispose();
    super.dispose();
  }

  void _populate(BusinessProfile profile) {
    if (_isInitialized) return;
    _businessNameController.text = profile.businessName;
    _ownerNameController.text = profile.ownerName;
    _phoneController.text = profile.phoneNumber;
    _whatsappController.text = profile.whatsAppNumber;
    _addressController.text = profile.address;
    _emailController.text = profile.email;
    _flourCutController.text = profile.defaultFlourCutKg.toStringAsFixed(1);
    _flourRateController.text = profile.defaultFlourRate.toStringAsFixed(0);
    _cleaningChargeController.text = profile.defaultCleaningRate.toStringAsFixed(0);
    _isInitialized = true;
  }

  Future<void> _saveProfile() async {
    final name = _businessNameController.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter Business Name.')),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final profile = BusinessProfile(
        businessName: name,
        ownerName: _ownerNameController.text.trim(),
        phoneNumber: _phoneController.text.trim(),
        whatsAppNumber: _whatsappController.text.trim(),
        address: _addressController.text.trim(),
        email: _emailController.text.trim(),
        defaultFlourCutKg: double.tryParse(_flourCutController.text) ?? 2.0,
        defaultFlourRate: double.tryParse(_flourRateController.text) ?? 150.0,
        defaultCleaningRate: double.tryParse(_cleaningChargeController.text) ?? 50.0,
      );

      await _db.saveBusinessProfile(profile);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Business Profile & Rates saved to Cloud Firestore!'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error saving profile: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Business Profile & Settings'),
        backgroundColor: Colors.green,
        foregroundColor: Colors.white,
      ),
      body: StreamBuilder<BusinessProfile>(
        stream: _db.getBusinessProfileStream(),
        builder: (context, snapshot) {
          if (snapshot.hasData) {
            _populate(snapshot.data!);
          }

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Card(
                  elevation: 2,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Row(
                          children: [
                            Icon(Icons.store, color: Colors.green),
                            SizedBox(width: 8),
                            Text(
                              'Flour Mill Information',
                              style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        TextField(
                          controller: _businessNameController,
                          decoration: const InputDecoration(
                            labelText: 'Mill / Business Name *',
                            border: OutlineInputBorder(),
                            prefixIcon: Icon(Icons.business),
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _ownerNameController,
                          decoration: const InputDecoration(
                            labelText: 'Owner Name',
                            border: OutlineInputBorder(),
                            prefixIcon: Icon(Icons.person),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: _phoneController,
                                keyboardType: TextInputType.phone,
                                decoration: const InputDecoration(
                                  labelText: 'Phone Number',
                                  border: OutlineInputBorder(),
                                  prefixIcon: Icon(Icons.phone),
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: TextField(
                                controller: _whatsappController,
                                keyboardType: TextInputType.phone,
                                decoration: const InputDecoration(
                                  labelText: 'WhatsApp',
                                  border: OutlineInputBorder(),
                                  prefixIcon: Icon(Icons.chat),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _addressController,
                          decoration: const InputDecoration(
                            labelText: 'Address / Location',
                            border: OutlineInputBorder(),
                            prefixIcon: Icon(Icons.location_on_outlined),
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _emailController,
                          keyboardType: TextInputType.emailAddress,
                          decoration: const InputDecoration(
                            labelText: 'Business Email',
                            border: OutlineInputBorder(),
                            prefixIcon: Icon(Icons.email_outlined),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 16),

                Card(
                  elevation: 2,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Row(
                          children: [
                            Icon(Icons.tune, color: Colors.green),
                            SizedBox(width: 8),
                            Text(
                              'Default Mill Rates & Rules',
                              style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'These default values will auto-fill when creating tokens and sales.',
                          style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
                        ),
                        const SizedBox(height: 16),
                        TextField(
                          controller: _flourCutController,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          decoration: const InputDecoration(
                            labelText: 'Default Flour Cut (kg per 40 kg)',
                            border: OutlineInputBorder(),
                            suffixText: 'kg / 40 kg',
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _flourRateController,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          decoration: const InputDecoration(
                            labelText: 'Default Flour Rate (Rs per kg)',
                            border: OutlineInputBorder(),
                            suffixText: 'Rs / kg',
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _cleaningChargeController,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          decoration: const InputDecoration(
                            labelText: 'Default Cleaning Charge (Rs per 40 kg)',
                            border: OutlineInputBorder(),
                            suffixText: 'Rs / 40 kg',
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 24),

                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton.icon(
                    onPressed: _isLoading ? null : _saveProfile,
                    icon: _isLoading
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                          )
                        : const Icon(Icons.save),
                    label: const Text(
                      'SAVE BUSINESS PROFILE',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green,
                      foregroundColor: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
