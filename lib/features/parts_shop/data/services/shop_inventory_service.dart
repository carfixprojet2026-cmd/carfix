import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:carfix/core/constants/firebase_constants.dart';
import 'package:carfix/features/parts_catalog/data/models/spare_part_model.dart';
import 'package:carfix/features/parts_shop/data/models/shop_part_listing_model.dart';
import 'package:carfix/features/parts_shop/data/services/parts_shop_service.dart';

class ShopInventoryService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _inventoryCol =>
      _firestore.collection(FirebaseConstants.colShopInventory);

  CollectionReference<Map<String, dynamic>> get _masterPartsCol =>
      _firestore.collection(FirebaseConstants.colSpareParts);

  /// Live stream of all master catalog parts created by the Admin
  Stream<List<SparePartModel>> getMasterCatalogStream() {
    return _masterPartsCol.snapshots().map((snapshot) {
      final list = snapshot.docs
          .map((doc) => SparePartModel.fromFirestore(doc))
          .toList();
      list.sort((a, b) => a.partName.compareTo(b.partName));
      return list;
    });
  }

  /// Live stream of parts actively listed & priced by this shop
  Stream<List<ShopPartListingModel>> getShopListingsStream({
    String? shopId,
  }) {
    final resolvedShopId = shopId ?? PartsShopService.currentShopId;
    return _inventoryCol
        .where('shop_id', isEqualTo: resolvedShopId)
        .snapshots()
        .map((snapshot) {
      final list = snapshot.docs
          .map((doc) => ShopPartListingModel.fromFirestore(doc))
          .toList();
      list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return list;
    });
  }

  /// Link an existing Admin master part to this shop with a custom retail price
  Future<void> linkMasterPart({
    String? shopId,
    required SparePartModel masterPart,
    required double retailPrice,
    bool isSpecialOrder = false,
  }) async {
    final resolvedShopId = shopId ?? PartsShopService.currentShopId;
    // Prevent duplicate linking of the same master part for this shop
    final existing = await _inventoryCol
        .where('shop_id', isEqualTo: resolvedShopId)
        .where('master_part_id', isEqualTo: masterPart.id)
        .limit(1)
        .get();

    if (existing.docs.isNotEmpty) {
      await _inventoryCol.doc(existing.docs.first.id).update({
        'retail_price': retailPrice,
        'is_in_stock': true,
        'is_special_order': isSpecialOrder,
        'updated_at': FieldValue.serverTimestamp(),
      });
      return;
    }

    final listing = ShopPartListingModel(
      id: '',
      shopId: resolvedShopId,
      masterPartId: masterPart.id,
      partName: masterPart.partName,
      partNumber: masterPart.partNumber,
      category: masterPart.category,
      specTag: masterPart.specTag,
      fitment: masterPart.fitment,
      position: masterPart.position,
      imageUrl: masterPart.imageUrl,
      msrpPrice: masterPart.price,
      retailPrice: retailPrice,
      isInStock: true,
      isSpecialOrder:
          isSpecialOrder || masterPart.specTag.toLowerCase().contains('special'),
      createdAt: DateTime.now(),
    );

    await _inventoryCol.add(listing.toMap());

    // Best-effort increment on master part's partner count
    try {
      await _masterPartsCol.doc(masterPart.id).update({
        'partner_shops_count': FieldValue.increment(1),
      });
    } catch (_) {}
  }

  /// Update the shop's retail price for a listed part
  Future<void> updateRetailPrice(String listingId, double newPrice) async {
    await _inventoryCol.doc(listingId).update({
      'retail_price': newPrice,
      'updated_at': FieldValue.serverTimestamp(),
    });
  }

  /// Toggle In-Stock / Out-of-Stock availability
  Future<void> toggleStockStatus(String listingId, bool isInStock) async {
    await _inventoryCol.doc(listingId).update({
      'is_in_stock': isInStock,
      'updated_at': FieldValue.serverTimestamp(),
    });
  }

  /// Remove a part listing from the shop's inventory
  Future<void> removeListing(String listingId, String masterPartId) async {
    await _inventoryCol.doc(listingId).delete();
    if (masterPartId.isNotEmpty) {
      try {
        await _masterPartsCol.doc(masterPartId).update({
          'partner_shops_count': FieldValue.increment(-1),
        });
      } catch (_) {}
    }
  }
}
