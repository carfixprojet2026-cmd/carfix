import 'package:cloud_firestore/cloud_firestore.dart';

class PartHoldModel {
  final String id;
  final String shopId;
  final String clientName;
  final String clientPhone;
  final String clientTier; // 'VIP CLIENT' | 'REPEAT' | 'NEW'
  final String vehicleInfo;
  final String partName;
  final String partNumber;
  final String category;
  final String binLocation;
  final String stockBadge;
  final double totalAmount;
  final String? imageUrl;
  final String status; // 'pending' | 'held' | 'picked_up' | 'declined'
  final String etaLabel;
  final DateTime requestedAt;
  final DateTime? confirmedAt;
  final DateTime? pickupDate;
  final DateTime? expiresAt;
  final DateTime? pickedUpAt;

  const PartHoldModel({
    required this.id,
    required this.shopId,
    required this.clientName,
    required this.clientPhone,
    this.clientTier = 'NEW',
    required this.vehicleInfo,
    required this.partName,
    required this.partNumber,
    this.category = 'Brakes',
    this.binLocation = 'Bin A-01',
    this.stockBadge = 'IN-STOCK CONFIRMED',
    required this.totalAmount,
    this.imageUrl,
    this.status = 'pending',
    this.etaLabel = '',
    required this.requestedAt,
    this.confirmedAt,
    this.pickupDate,
    this.expiresAt,
    this.pickedUpAt,
  });

  String get initials {
    final parts = clientName.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return 'CF';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  int get daysLeft {
    if (expiresAt == null) return 7;
    final diff = expiresAt!.difference(DateTime.now()).inDays;
    return diff.clamp(0, 7);
  }

  bool get isExpiringSoon {
    if (expiresAt == null) return false;
    return expiresAt!.difference(DateTime.now()).inHours <= 36;
  }

  bool matchesDate(DateTime date) {
    final target = pickupDate ?? confirmedAt ?? requestedAt;
    return target.year == date.year &&
        target.month == date.month &&
        target.day == date.day;
  }

  static DateTime? _parseTimestamp(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is String) return DateTime.tryParse(value);
    return null;
  }

  factory PartHoldModel.fromFirestore(DocumentSnapshot doc) {
    final data = (doc.data() as Map<String, dynamic>?) ?? {};
    return PartHoldModel(
      id: doc.id,
      shopId: data['shop_id'] as String? ?? 'motorwerks_default',
      clientName: data['client_name'] as String? ?? 'Client',
      clientPhone: data['client_phone'] as String? ?? '',
      clientTier: data['client_tier'] as String? ?? 'NEW',
      vehicleInfo: data['vehicle_info'] as String? ?? '',
      partName: data['part_name'] as String? ?? '',
      partNumber: data['part_number'] as String? ?? '',
      category: data['category'] as String? ?? 'Brakes',
      binLocation: data['bin_location'] as String? ?? 'Bin A-01',
      stockBadge: data['stock_badge'] as String? ?? 'IN-STOCK CONFIRMED',
      totalAmount: (data['total_amount'] as num?)?.toDouble() ?? 0.0,
      imageUrl: data['image_url'] as String?,
      status: data['status'] as String? ?? 'pending',
      etaLabel: data['eta_label'] as String? ?? '',
      requestedAt: _parseTimestamp(data['requested_at']) ?? DateTime.now(),
      confirmedAt: _parseTimestamp(data['confirmed_at']),
      pickupDate: _parseTimestamp(data['pickup_date']),
      expiresAt: _parseTimestamp(data['expires_at']),
      pickedUpAt: _parseTimestamp(data['picked_up_at']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'shop_id': shopId,
      'client_name': clientName,
      'client_phone': clientPhone,
      'client_tier': clientTier,
      'vehicle_info': vehicleInfo,
      'part_name': partName,
      'part_number': partNumber,
      'category': category,
      'bin_location': binLocation,
      'stock_badge': stockBadge,
      'total_amount': totalAmount,
      'image_url': imageUrl,
      'status': status,
      'eta_label': etaLabel,
      'requested_at': Timestamp.fromDate(requestedAt),
      'confirmed_at':
          confirmedAt != null ? Timestamp.fromDate(confirmedAt!) : null,
      'pickup_date':
          pickupDate != null ? Timestamp.fromDate(pickupDate!) : null,
      'expires_at': expiresAt != null ? Timestamp.fromDate(expiresAt!) : null,
      'picked_up_at':
          pickedUpAt != null ? Timestamp.fromDate(pickedUpAt!) : null,
    };
  }
}
