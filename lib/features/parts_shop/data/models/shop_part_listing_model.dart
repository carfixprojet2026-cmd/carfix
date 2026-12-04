import 'package:cloud_firestore/cloud_firestore.dart';

class ShopPartListingModel {
  final String id;
  final String shopId;
  final String masterPartId;
  final String partName;
  final String partNumber;
  final String category;
  final String specTag;
  final String fitment;
  final String position;
  final String? imageUrl;
  final double? msrpPrice;
  final double retailPrice;
  final bool isInStock;
  final bool isSpecialOrder;
  final DateTime createdAt;
  final DateTime? updatedAt;

  const ShopPartListingModel({
    required this.id,
    required this.shopId,
    required this.masterPartId,
    required this.partName,
    required this.partNumber,
    required this.category,
    this.specTag = 'Standard Spec',
    this.fitment = '',
    this.position = '',
    this.imageUrl,
    this.msrpPrice,
    required this.retailPrice,
    this.isInStock = true,
    this.isSpecialOrder = false,
    required this.createdAt,
    this.updatedAt,
  });

  factory ShopPartListingModel.fromFirestore(DocumentSnapshot doc) {
    final data = (doc.data() as Map<String, dynamic>?) ?? {};
    return ShopPartListingModel(
      id: doc.id,
      shopId: data['shop_id'] as String? ?? 'motorwerks_default',
      masterPartId: data['master_part_id'] as String? ?? '',
      partName: data['part_name'] as String? ?? '',
      partNumber: data['part_number'] as String? ?? '',
      category: data['category'] as String? ?? 'General',
      specTag: data['spec_tag'] as String? ?? 'Standard Spec',
      fitment: data['fitment'] as String? ?? '',
      position: data['position'] as String? ?? '',
      imageUrl: data['image_url'] as String?,
      msrpPrice: (data['msrp_price'] as num?)?.toDouble(),
      retailPrice: (data['retail_price'] as num?)?.toDouble() ?? 0.0,
      isInStock: data['is_in_stock'] as bool? ?? true,
      isSpecialOrder: data['is_special_order'] as bool? ?? false,
      createdAt: data['created_at'] is Timestamp
          ? (data['created_at'] as Timestamp).toDate()
          : DateTime.now(),
      updatedAt: data['updated_at'] is Timestamp
          ? (data['updated_at'] as Timestamp).toDate()
          : null,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'shop_id': shopId,
      'master_part_id': masterPartId,
      'part_name': partName,
      'part_number': partNumber,
      'category': category,
      'spec_tag': specTag,
      'fitment': fitment,
      'position': position,
      'image_url': imageUrl,
      'msrp_price': msrpPrice,
      'retail_price': retailPrice,
      'is_in_stock': isInStock,
      'is_special_order': isSpecialOrder,
      'created_at': Timestamp.fromDate(createdAt),
      'updated_at': FieldValue.serverTimestamp(),
    };
  }
}
