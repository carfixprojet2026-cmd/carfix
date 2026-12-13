import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../../core/constants/firebase_constants.dart';

class PartnerApplicationModel {
  final String id;
  final String userId;
  final String name;
  final String email;
  final String role;
  final String type; // 'garage' | 'parts_shop'
  final String categoryTag; // e.g. 'GARAGE • Oil Change', 'PARTS SHOP • Dealer'
  final String address;
  final String wilaya;
  final String contactPerson;
  final String phone;
  final String specsSummary;
  final String cityBadge;
  final String specsBadge;
  final String? imageUrl;
  final String status; // 'pending' | 'approved' | 'rejected'
  final DateTime createdAt;

  const PartnerApplicationModel({
    required this.id,
    this.userId = '',
    required this.name,
    this.email = '',
    this.role = '',
    required this.type,
    required this.categoryTag,
    required this.address,
    this.wilaya = '',
    required this.contactPerson,
    required this.phone,
    required this.specsSummary,
    required this.cityBadge,
    required this.specsBadge,
    this.imageUrl,
    this.status = 'pending',
    required this.createdAt,
  });

  factory PartnerApplicationModel.fromFirestore(DocumentSnapshot doc) {
    final data = (doc.data() as Map<String, dynamic>?) ?? {};
    final rawRole = data['role'] as String? ?? '';
    final inferredType = data['type'] as String? ??
        (rawRole == FirebaseConstants.roleSparePartsDealer
            ? 'parts_shop'
            : 'garage');

    String defaultCategoryTag() {
      switch (rawRole) {
        case FirebaseConstants.roleOilChangeGarage:
          return 'GARAGE • Oil Change';
        case FirebaseConstants.roleScannerGarage:
          return 'GARAGE • Diagnostics';
        case FirebaseConstants.roleSparePartsDealer:
          return 'PARTS SHOP • Dealer';
        default:
          return inferredType == 'parts_shop'
              ? 'PARTS SHOP • Partner'
              : 'GARAGE • Certified';
      }
    }

    String defaultSpecsSummary() {
      switch (rawRole) {
        case FirebaseConstants.roleOilChangeGarage:
          return 'Synthetic Oil Change & Lubrication Facility';
        case FirebaseConstants.roleScannerGarage:
          return 'OBD-II Computer Diagnostics & Inspection';
        case FirebaseConstants.roleSparePartsDealer:
          return 'OEM & Aftermarket Spare Parts Supplier';
        default:
          return 'Verified CarFix Partner';
      }
    }

    final rawName = (data['name'] as String?)?.trim();
    final rawBusiness = (data['business_name'] as String?)?.trim();
    final resolvedName = (rawName != null && rawName.isNotEmpty)
        ? rawName
        : (rawBusiness != null && rawBusiness.isNotEmpty)
            ? rawBusiness
            : 'Unnamed Partner';

    final rawWilaya = (data['wilaya'] as String?)?.trim() ?? '';
    final rawCityBadge = (data['city_badge'] as String?)?.trim() ?? '';
    final resolvedCityBadge = rawWilaya.isNotEmpty
        ? rawWilaya
        : (rawCityBadge.isNotEmpty ? rawCityBadge : 'Wilaya not set');

    final rawImage = (data['image_url'] as String?)?.trim() ??
        (data['avatar_url'] as String?)?.trim();

    final rawTimestamp = data['created_at'] ?? data['submitted_at'];
    final createdAt =
        rawTimestamp is Timestamp ? rawTimestamp.toDate() : DateTime.now();

    return PartnerApplicationModel(
      id: doc.id,
      userId: data['user_id'] as String? ?? doc.id,
      name: resolvedName,
      email: data['email'] as String? ?? '',
      role: rawRole,
      type: inferredType,
      categoryTag: (data['category_tag'] as String?)?.trim().isNotEmpty == true
          ? data['category_tag'] as String
          : defaultCategoryTag(),
      address: data['address'] as String? ?? '',
      wilaya: rawWilaya,
      contactPerson: data['contact_person'] as String? ?? '',
      phone: data['phone'] as String? ?? '',
      specsSummary:
          (data['specs_summary'] as String?)?.trim().isNotEmpty == true
              ? data['specs_summary'] as String
              : defaultSpecsSummary(),
      cityBadge: resolvedCityBadge,
      specsBadge: (data['specs_badge'] as String?)?.trim().isNotEmpty == true
          ? data['specs_badge'] as String
          : 'Partner Application',
      imageUrl: (rawImage != null && rawImage.isNotEmpty) ? rawImage : null,
      status: data['status'] as String? ?? 'pending',
      createdAt: createdAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'user_id': userId,
      'name': name,
      'business_name': name,
      'email': email,
      'role': role,
      'type': type,
      'category_tag': categoryTag,
      'address': address,
      'wilaya': wilaya,
      'contact_person': contactPerson,
      'phone': phone,
      'specs_summary': specsSummary,
      'city_badge': cityBadge,
      'specs_badge': specsBadge,
      'image_url': imageUrl,
      'status': status,
      'created_at': Timestamp.fromDate(createdAt),
    };
  }
}
