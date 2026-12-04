import 'package:cloud_firestore/cloud_firestore.dart';

class PartsShopModel {
  final String id;
  final String shopName;
  final String phone;
  final String address;
  final String operatingHours;
  final int holdShelfBays;
  final bool isOnline;
  final bool isVerified;
  final String partnerTier;
  final String accountEmail;
  final String portalPassword;
  final String? logoUrl;
  final int pendingRequestsCount;
  final DateTime? updatedAt;
  final DateTime? createdAt;

  const PartsShopModel({
    required this.id,
    required this.shopName,
    required this.phone,
    required this.address,
    required this.operatingHours,
    this.holdShelfBays = 8,
    this.isOnline = true,
    this.isVerified = true,
    this.partnerTier = 'PARTNER PRO',
    required this.accountEmail,
    this.portalPassword = 'dealer',
    this.logoUrl,
    this.pendingRequestsCount = 3,
    this.updatedAt,
    this.createdAt,
  });

  factory PartsShopModel.defaultSeed() {
    return PartsShopModel(
      id: 'motorwerks_default',
      shopName: 'MotorWerks Performance Parts',
      phone: '+1 (213) 555-8831',
      address: '1420 Olympic Blvd, Los Angeles, CA 90015',
      operatingHours: 'Mon - Sat: 8:00 AM - 7:00 PM',
      holdShelfBays: 8,
      isOnline: true,
      isVerified: true,
      partnerTier: 'PARTNER PRO',
      accountEmail: 'contact@motorwerks.example.com',
      portalPassword: 'dealer',
      pendingRequestsCount: 3,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );
  }

  factory PartsShopModel.fromFirestore(DocumentSnapshot doc) {
    final data = (doc.data() as Map<String, dynamic>?) ?? {};
    return PartsShopModel(
      id: doc.id,
      shopName: data['shop_name'] as String? ?? 'MotorWerks Performance Parts',
      phone: data['phone'] as String? ?? '+1 (213) 555-8831',
      address: data['address'] as String? ?? '1420 Olympic Blvd, Los Angeles, CA 90015',
      operatingHours: data['operating_hours'] as String? ?? 'Mon - Sat: 8:00 AM - 7:00 PM',
      holdShelfBays: (data['hold_shelf_bays'] as num?)?.toInt() ?? 8,
      isOnline: data['is_online'] as bool? ?? true,
      isVerified: data['is_verified'] as bool? ?? true,
      partnerTier: data['partner_tier'] as String? ?? 'PARTNER PRO',
      accountEmail: data['account_email'] as String? ?? 'contact@motorwerks.example.com',
      portalPassword: data['portal_password'] as String? ?? 'dealer',
      logoUrl: data['logo_url'] as String?,
      pendingRequestsCount: (data['pending_requests_count'] as num?)?.toInt() ?? 3,
      updatedAt: data['updated_at'] is Timestamp
          ? (data['updated_at'] as Timestamp).toDate()
          : null,
      createdAt: data['created_at'] is Timestamp
          ? (data['created_at'] as Timestamp).toDate()
          : null,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'shop_name': shopName,
      'phone': phone,
      'address': address,
      'operating_hours': operatingHours,
      'hold_shelf_bays': holdShelfBays,
      'is_online': isOnline,
      'is_verified': isVerified,
      'partner_tier': partnerTier,
      'account_email': accountEmail,
      'portal_password': portalPassword,
      'logo_url': logoUrl,
      'pending_requests_count': pendingRequestsCount,
      'updated_at': FieldValue.serverTimestamp(),
      'created_at': createdAt != null ? Timestamp.fromDate(createdAt!) : FieldValue.serverTimestamp(),
    };
  }
}
