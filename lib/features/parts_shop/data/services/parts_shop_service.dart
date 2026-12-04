import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:carfix/core/constants/firebase_constants.dart';
import 'package:carfix/features/parts_shop/data/models/parts_shop_model.dart';

class PartsShopService {
  static const String defaultShopId = 'motorwerks_default';

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _shopsCol =>
      _firestore.collection(FirebaseConstants.colPartsShops);

  Stream<PartsShopModel> getShopStream({String shopId = defaultShopId}) {
    return _shopsCol.doc(shopId).snapshots().map((doc) {
      if (!doc.exists) {
        return PartsShopModel.defaultSeed();
      }
      return PartsShopModel.fromFirestore(doc);
    });
  }

  Future<void> seedDefaultShopIfEmpty({String shopId = defaultShopId}) async {
    try {
      final doc = await _shopsCol.doc(shopId).get();
      if (!doc.exists) {
        await _shopsCol.doc(shopId).set(PartsShopModel.defaultSeed().toMap());
      }
    } catch (_) {
      // Best-effort offline/seed fallback
    }
  }

  Future<void> updateCoreInfo({
    String shopId = defaultShopId,
    required String shopName,
    required String phone,
    required String address,
    required String operatingHours,
    required int holdShelfBays,
  }) async {
    await _shopsCol.doc(shopId).set({
      'shop_name': shopName,
      'phone': phone,
      'address': address,
      'operating_hours': operatingHours,
      'hold_shelf_bays': holdShelfBays,
      'updated_at': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<void> toggleOnlineStatus({
    String shopId = defaultShopId,
    required bool isOnline,
  }) async {
    await _shopsCol.doc(shopId).set({
      'is_online': isOnline,
      'updated_at': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<void> updateLogoUrl({
    String shopId = defaultShopId,
    required String logoUrl,
  }) async {
    await _shopsCol.doc(shopId).set({
      'logo_url': logoUrl,
      'updated_at': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<void> updatePassword({
    String shopId = defaultShopId,
    required String newPassword,
  }) async {
    await _shopsCol.doc(shopId).set({
      'portal_password': newPassword,
      'updated_at': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<bool> verifyDealerCredentials(String username, String password,
      {String shopId = defaultShopId}) async {
    if (username != 'dealer') return false;
    try {
      final doc = await _shopsCol.doc(shopId).get();
      if (doc.exists) {
        final storedPassword =
            doc.data()?['portal_password'] as String? ?? 'dealer';
        return password == storedPassword;
      }
    } catch (_) {
      // Fallback to default credential if offline
    }
    return password == 'dealer';
  }
}
