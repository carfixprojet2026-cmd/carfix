import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:carfix/core/constants/firebase_constants.dart';
import 'package:carfix/core/services/user_session.dart';
import 'package:carfix/features/parts_shop/data/models/parts_shop_model.dart';

class PartsShopService {
  static const String defaultShopId = 'motorwerks_default';

  static String get currentShopId =>
      UserSession.instance.userId ??
      FirebaseAuth.instance.currentUser?.uid ??
      defaultShopId;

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
        final session = UserSession.instance;
        final user = FirebaseAuth.instance.currentUser;
        return PartsShopModel(
          id: resolvedId,
          shopName: session.displayName.isNotEmpty
              ? session.displayName
              : (user?.displayName ?? 'My Parts Shop'),
          phone: session.phone ?? '',
          address: (session.userData?[FirebaseConstants.fieldAddress]
                  as String?) ??
              '',
          operatingHours: 'Sat - Thu: 8:00 AM - 6:00 PM',
          holdShelfBays: 8,
          isOnline: true,
          accountEmail: session.email ?? user?.email ?? '',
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
    String? landmark,
    required String operatingHours,
    required int holdShelfBays,
  }) async {
    final resolvedId = shopId ?? currentShopId;
    await _shopsCol.doc(resolvedId).set({
      'shop_name': shopName,
      'phone': phone,
      'address': address,
      if (landmark != null) 'landmark': landmark,
      'operating_hours': operatingHours,
      'hold_shelf_bays': holdShelfBays,
      'updated_at': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
    if (resolvedId != defaultShopId) {
      await _firestore
          .collection(FirebaseConstants.colUsers)
          .doc(resolvedId)
          .set({
        FirebaseConstants.fieldAddress: address,
        FirebaseConstants.fieldUpdatedAt: FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    }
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
