import 'package:cloud_firestore/cloud_firestore.dart';

class BusinessProfile {
  final String businessName;
  final String ownerName;
  final String phoneNumber;
  final String whatsAppNumber;
  final String address;
  final String email;
  final String logoUrl;
  final double defaultFlourCutKg;
  final double defaultFlourRate;
  final double defaultCleaningRate;

  BusinessProfile({
    this.businessName = 'Smart Flour Mill',
    this.ownerName = '',
    this.phoneNumber = '',
    this.whatsAppNumber = '',
    this.address = '',
    this.email = '',
    this.logoUrl = '',
    this.defaultFlourCutKg = 2.0,
    this.defaultFlourRate = 150.0,
    this.defaultCleaningRate = 50.0,
  });

  Map<String, dynamic> toMap() {
    return {
      'businessName': businessName,
      'ownerName': ownerName,
      'phoneNumber': phoneNumber,
      'whatsAppNumber': whatsAppNumber,
      'address': address,
      'email': email,
      'logoUrl': logoUrl,
      'defaultFlourCutKg': defaultFlourCutKg,
      'defaultFlourRate': defaultFlourRate,
      'defaultCleaningRate': defaultCleaningRate,
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  factory BusinessProfile.fromFirestore(DocumentSnapshot doc) {
    if (!doc.exists) return BusinessProfile();
    final data = (doc.data() as Map<String, dynamic>?) ?? {};
    return BusinessProfile(
      businessName: data['businessName'] ?? 'Smart Flour Mill',
      ownerName: data['ownerName'] ?? '',
      phoneNumber: data['phoneNumber'] ?? '',
      whatsAppNumber: data['whatsAppNumber'] ?? '',
      address: data['address'] ?? '',
      email: data['email'] ?? '',
      logoUrl: data['logoUrl'] ?? '',
      defaultFlourCutKg: (data['defaultFlourCutKg'] ?? 2.0).toDouble(),
      defaultFlourRate: (data['defaultFlourRate'] ?? 150.0).toDouble(),
      defaultCleaningRate: (data['defaultCleaningRate'] ?? 50.0).toDouble(),
    );
  }
}
