import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:carfix/core/constants/firebase_constants.dart';
import 'package:carfix/core/services/push_notification_service.dart';
import 'package:carfix/features/parts_shop/data/models/part_hold_model.dart';
import 'package:carfix/features/parts_shop/data/services/parts_shop_service.dart';

class PartHoldsService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _holdsCol =>
      _firestore.collection(FirebaseConstants.colPartHolds);

  CollectionReference<Map<String, dynamic>> get _shopsCol =>
      _firestore.collection(FirebaseConstants.colPartsShops);

  /// Live stream of incoming pending hold requests
  Stream<List<PartHoldModel>> getPendingRequestsStream({
    String? shopId,
  }) {
    final resolvedShopId = shopId ?? PartsShopService.currentShopId;
    return _holdsCol
        .where('shop_id', isEqualTo: resolvedShopId)
        .where('status', isEqualTo: 'pending')
        .snapshots()
        .map((snapshot) {
      final list = snapshot.docs
          .map((doc) => PartHoldModel.fromFirestore(doc))
          .toList();
      list.sort((a, b) => b.requestedAt.compareTo(a.requestedAt));
      return list;
    });
  }

  /// Live count of pending requests for navigation badge
  Stream<int> getPendingCountStream({
    String? shopId,
  }) {
    final resolvedShopId = shopId ?? PartsShopService.currentShopId;
    return _holdsCol
        .where('shop_id', isEqualTo: resolvedShopId)
        .where('status', isEqualTo: 'pending')
        .snapshots()
        .map((snapshot) => snapshot.docs.length);
  }

  /// Live stream of active holds & completed pickups for the Pickups queue
  Stream<List<PartHoldModel>> getPickupsStream({
    String? shopId,
  }) {
    final resolvedShopId = shopId ?? PartsShopService.currentShopId;
    return _holdsCol
        .where('shop_id', isEqualTo: resolvedShopId)
        .snapshots()
        .map((snapshot) {
      final list = snapshot.docs
          .map((doc) => PartHoldModel.fromFirestore(doc))
          .where((h) => h.status == 'held' || h.status == 'picked_up')
          .toList();
      // Sort active holds by earliest expiry first
      list.sort((a, b) {
        final expA = a.expiresAt ?? DateTime.now().add(const Duration(days: 7));
        final expB = b.expiresAt ?? DateTime.now().add(const Duration(days: 7));
        return expA.compareTo(expB);
      });
      return list;
    });
  }

  /// Approve a pending request and move it into the 7-day counter pickup queue
  Future<void> confirmRequest(
    String holdId, {
    String shopId = PartsShopService.defaultShopId,
  }) async {
    final now = DateTime.now();
    await _holdsCol.doc(holdId).update({
      'status': 'held',
      'confirmed_at': Timestamp.fromDate(now),
      'pickup_date': Timestamp.fromDate(now),
      'expires_at': Timestamp.fromDate(now.add(const Duration(days: 7))),
    });
    await _syncPendingBadgeCount(shopId);
    unawaited(_notifyHoldClient(
      holdId: holdId,
      title: 'Part Ready for Pickup',
      body: 'Your part hold has been confirmed for counter pickup.',
    ));
  }

  /// Decline a pending hold request
  Future<void> declineRequest(
    String holdId, {
    String shopId = PartsShopService.defaultShopId,
  }) async {
    await _holdsCol.doc(holdId).update({
      'status': 'declined',
    });
    await _syncPendingBadgeCount(shopId);
    unawaited(_notifyHoldClient(
      holdId: holdId,
      title: 'Part Hold Declined',
      body: 'The parts shop could not fulfill your hold request.',
    ));
  }

  Future<void> _notifyHoldClient({
    required String holdId,
    required String title,
    required String body,
  }) async {
    try {
      final doc = await _holdsCol.doc(holdId).get();
      final clientId = doc.data()?['client_id'] as String?;
      if (clientId != null && clientId.isNotEmpty && clientId != 'guest') {
        await PushNotificationService.instance.sendPush(
          targetUserId: clientId,
          title: title,
          body: body,
        );
      }
    } catch (_) {}
  }

  /// Confirm customer has picked up and paid for the part at counter
  Future<void> markPickedUp(String holdId) async {
    await _holdsCol.doc(holdId).update({
      'status': 'picked_up',
      'picked_up_at': Timestamp.fromDate(DateTime.now()),
    });
    unawaited(_notifyHoldClient(
      holdId: holdId,
      title: 'Part Picked Up',
      body: 'Your part order has been marked as picked up. Thank you!',
    ));
  }

  /// Undo a completed pickup and return it to active holds
  Future<void> undoPickup(String holdId) async {
    await _holdsCol.doc(holdId).update({
      'status': 'held',
      'picked_up_at': null,
    });
  }

  Future<void> _syncPendingBadgeCount(String shopId) async {
    try {
      final pending = await _holdsCol
          .where('shop_id', isEqualTo: shopId)
          .where('status', isEqualTo: 'pending')
          .get();
      await _shopsCol.doc(shopId).set({
        'pending_requests_count': pending.docs.length,
      }, SetOptions(merge: true));
    } catch (_) {}
  }

  /// Seed sample requests and scheduled pickups if Firestore collection is empty
  Future<void> seedInitialHoldsIfEmpty({
    String shopId = PartsShopService.defaultShopId,
  }) async {
    try {
      final existing = await _holdsCol
          .where('shop_id', isEqualTo: shopId)
          .limit(1)
          .get();
      if (existing.docs.isNotEmpty) return;

      final now = DateTime.now();
      final batch = _firestore.batch();

      final initialHolds = [
        // 3 Pending Requests (for Requests page)
        PartHoldModel(
          id: 'req_1',
          shopId: shopId,
          clientName: 'Elena Rostova',
          clientPhone: '(310) 555-8831',
          clientTier: 'VIP CLIENT',
          vehicleInfo: 'Audi RS6 Avant',
          partName: 'Brembo High-Performance Calipers (Pair)',
          partNumber: 'CAL-9912',
          category: 'Brakes',
          binLocation: 'Bin A-14 • Shelf 2',
          stockBadge: 'IN-STOCK CONFIRMED',
          totalAmount: 780.0,
          imageUrl:
              'https://images.unsplash.com/photo-1600790142055-619df03207e6?w=400&auto=format&fit=crop&q=80',
          status: 'pending',
          requestedAt: now.subtract(const Duration(minutes: 15)),
        ),
        PartHoldModel(
          id: 'req_2',
          shopId: shopId,
          clientName: 'Julian Cruz',
          clientPhone: '(424) 555-7312',
          clientTier: 'REPEAT',
          vehicleInfo: 'Mercedes-AMG C63',
          partName: 'Garrett Twin Turbochargers GT2860R',
          partNumber: 'TUR-4820',
          category: 'Engines',
          binLocation: 'Vault C-01 • Secure Bay',
          stockBadge: 'SPECIAL ORDER READY',
          totalAmount: 2450.0,
          imageUrl:
              'https://images.unsplash.com/photo-1619642751034-765dfdf7c58e?w=400&auto=format&fit=crop&q=80',
          status: 'pending',
          requestedAt: now.subtract(const Duration(minutes: 45)),
        ),
        PartHoldModel(
          id: 'req_3',
          shopId: shopId,
          clientName: 'Samantha Reed',
          clientPhone: '(213) 555-4419',
          clientTier: 'NEW',
          vehicleInfo: 'Chevrolet Corvette Z06',
          partName: 'EBC Yellowstuff Brake Pads (Rear)',
          partNumber: 'EBC-DP-400',
          category: 'Brakes',
          binLocation: 'Rack D • Level 1',
          stockBadge: 'SHELF READY',
          totalAmount: 120.0,
          imageUrl:
              'https://images.unsplash.com/photo-1558981403-c5f9899a28bc?w=400&auto=format&fit=crop&q=80',
          status: 'pending',
          requestedAt: now.subtract(const Duration(hours: 1)),
        ),

        // 3 Active Holds scheduled for Today (for Pickups page)
        PartHoldModel(
          id: 'pickup_1',
          shopId: shopId,
          clientName: 'Alex Morgan',
          clientPhone: '(310) 555-0192',
          clientTier: 'REPEAT',
          vehicleInfo: 'Porsche 911 Carrera 4S (2022)',
          partName: 'Brembo Ceramic Front Brake Pads',
          partNumber: 'BRM-CC-911',
          category: 'Brakes',
          binLocation: 'BIN A-04',
          stockBadge: 'READY FOR PICKUP',
          totalAmount: 340.0,
          status: 'held',
          requestedAt: now.subtract(const Duration(days: 2)),
          confirmedAt: now.subtract(const Duration(days: 2)),
          pickupDate: now,
          expiresAt: now.add(const Duration(days: 5)),
        ),
        PartHoldModel(
          id: 'pickup_2',
          shopId: shopId,
          clientName: 'David Chen',
          clientPhone: '(310) 555-7729',
          clientTier: 'VIP CLIENT',
          vehicleInfo: 'BMW M4 (G82)',
          partName: 'StopTech Braided Brake Lines',
          partNumber: 'ST-BL-G82',
          category: 'Hydraulics',
          binLocation: 'SHELF B-12',
          stockBadge: 'EXPIRING SOON',
          totalAmount: 165.0,
          status: 'held',
          requestedAt: now.subtract(const Duration(days: 6)),
          confirmedAt: now.subtract(const Duration(days: 6)),
          pickupDate: now,
          expiresAt: now.add(const Duration(hours: 20)),
        ),
        PartHoldModel(
          id: 'pickup_3',
          shopId: shopId,
          clientName: 'Sarah Jenkins',
          clientPhone: '(310) 555-9011',
          clientTier: 'NEW',
          vehicleInfo: 'Toyota GR Supra',
          partName: 'K&N High-Flow Air Filter Kit',
          partNumber: 'KN-TY-SUPRA',
          category: 'Intake',
          binLocation: 'WILL CALL BIN C-1',
          stockBadge: 'READY FOR PICKUP',
          totalAmount: 85.0,
          status: 'held',
          etaLabel: 'ETA 2:30 PM pickup',
          requestedAt: now.subtract(const Duration(hours: 2)),
          confirmedAt: now.subtract(const Duration(hours: 1)),
          pickupDate: now,
          expiresAt: now.add(const Duration(days: 7)),
        ),

        // 1 Completed Pickup for Today
        PartHoldModel(
          id: 'pickup_done_1',
          shopId: shopId,
          clientName: 'Marcus Vance',
          clientPhone: '(310) 555-3304',
          clientTier: 'REPEAT',
          vehicleInfo: 'Audi S4 (B9)',
          partName: 'Mann-Filter Oil Filter Set',
          partNumber: 'HU-7020-Z',
          category: 'Filters',
          binLocation: 'BIN D-02',
          stockBadge: 'COMPLETED',
          totalAmount: 28.0,
          status: 'picked_up',
          requestedAt: now.subtract(const Duration(days: 1)),
          confirmedAt: now.subtract(const Duration(days: 1)),
          pickupDate: now,
          expiresAt: now.add(const Duration(days: 6)),
          pickedUpAt: now.subtract(const Duration(hours: 2)),
        ),
      ];

      for (final hold in initialHolds) {
        batch.set(_holdsCol.doc(hold.id), hold.toMap());
      }

      await batch.commit();
      await _syncPendingBadgeCount(shopId);
    } catch (_) {}
  }
}
