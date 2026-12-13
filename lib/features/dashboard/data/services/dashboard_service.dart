import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../../core/constants/firebase_constants.dart';

class DashboardStats {
  final int clientsCount;
  final int garagesCount;
  final int partsCount;
  final int pendingApprovalsCount;
  final int appointmentsCount;
  final int partHoldsCount;
  final int partHoldsFulfillmentPercent;

  const DashboardStats({
    this.clientsCount = 0,
    this.garagesCount = 0,
    this.partsCount = 0,
    this.pendingApprovalsCount = 0,
    this.appointmentsCount = 0,
    this.partHoldsCount = 0,
    this.partHoldsFulfillmentPercent = 0,
  });

  DashboardStats copyWith({
    int? clientsCount,
    int? garagesCount,
    int? partsCount,
    int? pendingApprovalsCount,
    int? appointmentsCount,
    int? partHoldsCount,
    int? partHoldsFulfillmentPercent,
  }) {
    return DashboardStats(
      clientsCount: clientsCount ?? this.clientsCount,
      garagesCount: garagesCount ?? this.garagesCount,
      partsCount: partsCount ?? this.partsCount,
      pendingApprovalsCount:
          pendingApprovalsCount ?? this.pendingApprovalsCount,
      appointmentsCount: appointmentsCount ?? this.appointmentsCount,
      partHoldsCount: partHoldsCount ?? this.partHoldsCount,
      partHoldsFulfillmentPercent:
          partHoldsFulfillmentPercent ?? this.partHoldsFulfillmentPercent,
    );
  }
}

class DashboardService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Real-time stream aggregating live collection counts across Firestore.
  Stream<DashboardStats> getStatsStream() {
    late final StreamController<DashboardStats> controller;
    final subs = <StreamSubscription<dynamic>>[];
    var current = const DashboardStats();

    void emit(DashboardStats next) {
      current = next;
      if (!controller.isClosed) {
        controller.add(current);
      }
    }

    controller = StreamController<DashboardStats>.broadcast(
      onListen: () {
        subs.add(
          _firestore
              .collection(FirebaseConstants.colUsers)
              .where(FirebaseConstants.fieldRole,
                  isEqualTo: FirebaseConstants.roleClient)
              .snapshots()
              .listen(
                (snap) => emit(current.copyWith(clientsCount: snap.size)),
                onError: (_) {},
              ),
        );

        subs.add(
          _firestore
              .collection(FirebaseConstants.colGarages)
              .snapshots()
              .listen(
                (snap) => emit(current.copyWith(garagesCount: snap.size)),
                onError: (_) {},
              ),
        );

        subs.add(
          _firestore
              .collection(FirebaseConstants.colPartsShops)
              .snapshots()
              .listen(
                (snap) => emit(current.copyWith(partsCount: snap.size)),
                onError: (_) {},
              ),
        );

        subs.add(
          _firestore
              .collection('partner_applications')
              .where('status', isEqualTo: 'pending')
              .snapshots()
              .listen(
                (snap) =>
                    emit(current.copyWith(pendingApprovalsCount: snap.size)),
                onError: (_) {},
              ),
        );

        subs.add(
          _firestore
              .collection(FirebaseConstants.colAppointments)
              .snapshots()
              .listen(
                (snap) => emit(current.copyWith(appointmentsCount: snap.size)),
                onError: (_) {},
              ),
        );

        subs.add(
          _firestore
              .collection(FirebaseConstants.colPartHolds)
              .snapshots()
              .listen(
            (snap) {
              var activeHolds = 0;
              var fulfilledOrHeld = 0;
              var totalNonDeclined = 0;

              for (final doc in snap.docs) {
                final status =
                    (doc.data()['status'] as String? ?? 'pending').toLowerCase();
                if (status == 'pending' || status == 'held') {
                  activeHolds++;
                }
                if (status != 'declined' && status != 'cancelled') {
                  totalNonDeclined++;
                }
                if (status == 'picked_up' || status == 'held') {
                  fulfilledOrHeld++;
                }
              }

              final pct = totalNonDeclined == 0
                  ? 0
                  : ((fulfilledOrHeld / totalNonDeclined) * 100)
                      .round()
                      .clamp(0, 100);

              emit(current.copyWith(
                partHoldsCount: activeHolds,
                partHoldsFulfillmentPercent: pct,
              ));
            },
            onError: (_) {},
          ),
        );
      },
      onCancel: () async {
        for (final sub in subs) {
          await sub.cancel();
        }
        subs.clear();
      },
    );

    return controller.stream;
  }
}
