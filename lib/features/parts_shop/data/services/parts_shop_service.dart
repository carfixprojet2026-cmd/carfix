import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:carfix/core/constants/firebase_constants.dart';
import 'package:carfix/features/parts_shop/data/models/parts_shop_model.dart';

class PartsShopService {
  static const String defaultShopId = 'motorwerks_default';

  static String get currentShopId =>
      FirebaseAuth.instance.currentUser?.uid ?? defaultShopId;

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _shopsCol =>
      _firestore.collection(FirebaseConstants.colPartsShops);

  Stream<PartsShopModel> getShopStream({String? shopId}) {
    final resolvedId = shopId ?? currentShopId;
    return _shopsCol.doc(resolvedId).snapshots().map((doc) {
      if (!doc.exists) {
        if (resolvedId == defaultShopId) {
          return PartsShopModel.defaultSeed();
        }
        final user = FirebaseAuth.instance.currentUser;
        return PartsShopModel(
          id: resolvedId,
          shopName: user?.displayName ?? 'My Parts Shop',
          phone: '',
          address: '',
          operatingHours: 'Mon - Sat: 8:00 AM - 7:00 PM',
          holdShelfBays: 8,
          isOnline: true,
          accountEmail: user?.email ?? '',
        );
      }
      return PartsShopModel.fromFirestore(doc);
    });
  }

  Future<void> seedDefaultShopIfEmpty({String? shopId}) async {
    final resolvedId = shopId ?? currentShopId;
    if (resolvedId != defaultShopId) return;
    try {
      final doc = await _shopsCol.doc(resolvedId).get();
      if (!doc.exists) {
        await _shopsCol.doc(resolvedId).set(PartsShopModel.defaultSeed().toMap());
      }
    } catch (_) {
      // Best-effort offline/seed fallback
    }
  }

  Future<void> updateCoreInfo({
    String? shopId,
    required String shopName,
    required String phone,
    required String address,
    required String operatingHours,
    required int holdShelfBays,
  }) async {
    final resolvedId = shopId ?? currentShopId;
    await _shopsCol.doc(resolvedId).set({
      'shop_name': shopName,
      'phone': phone,
      'address': address,
      'operating_hours': operatingHours,
      'hold_shelf_bays': holdShelfBays,
      'updated_at': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<void> toggleOnlineStatus({
    String? shopId,
    required bool isOnline,
  }) async {
    final resolvedId = shopId ?? currentShopId;
    await _shopsCol.doc(resolvedId).set({
      'is_online': isOnline,
      'updated_at': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<void> updateLogoUrl({
    String? shopId,
    required String logoUrl,
  }) async {
    final resolvedId = shopId ?? currentShopId;
    await _shopsCol.doc(resolvedId).set({
      'logo_url': logoUrl,
      'updated_at': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<void> updatePassword({
    String? shopId,
    required String newPassword,
  }) async {
    final resolvedId = shopId ?? currentShopId;
    await _shopsCol.doc(resolvedId).set({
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
