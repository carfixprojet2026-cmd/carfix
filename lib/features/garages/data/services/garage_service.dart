import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:carfix/core/constants/firebase_constants.dart';
import 'package:carfix/core/services/push_notification_service.dart';
import 'package:carfix/core/services/user_session.dart';
import '../models/garage_models.dart';

class GarageService extends ChangeNotifier {
  GarageService._internal() {
    _seedLocalDefaults();
  }

  static final GarageService instance = GarageService._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  static const String _defaultGarageId = 'garage_apex_demo';

  GarageProfileModel _profile = GarageProfileModel.defaultProfile();
  List<GarageAppointmentModel> _appointments = [];
  List<GarageOilItemModel> _oils = [];
  List<GarageScannerItemModel> _scanners = [];
  String? _syncedGarageId;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _aptSub;
  bool get hasSyncedFirestore => _syncedGarageId == _activeGarageId;

  GarageProfileModel get profile => _profile;
  List<GarageAppointmentModel> get appointments => List.unmodifiable(_appointments);
  List<GarageOilItemModel> get oils => List.unmodifiable(_oils);
  List<GarageScannerItemModel> get scanners => List.unmodifiable(_scanners);

  List<GarageAppointmentModel> get upcomingQueue =>
      _appointments.where((a) => a.isUpcoming).toList();

  List<GarageAppointmentModel> get completedShifts =>
      _appointments.where((a) => a.isCompleted).toList();

  List<GarageAppointmentModel> get pendingRequests =>
      _appointments.where((a) => a.isPending).toList();

  void _seedLocalDefaults() {
    _appointments = [];

    // Oil Inventory (matches Screenshot 4)
    _oils = [
      const GarageOilItemModel(
        id: 'oil_mobil1_0w40',
        brand: 'MOBIL 1',
        specBadge: 'Euro Spec',
        title: 'Mobil 1 FS 0W-40 Synthetic',
        viscosity: '0W-40',
        approvals: 'Porsche A40, MB 229.5 Approved',
        price: 89.0,
        priceNote: 'incl. filter',
        isEnabled: true,
      ),
      const GarageOilItemModel(
        id: 'oil_castrol_5w30',
        brand: 'CASTROL',
        specBadge: 'Fluid TITANIUM',
        title: 'Castrol EDGE 5W-30 Advanced',
        viscosity: '5W-30',
        approvals: 'Full Synthetic API SP',
        price: 79.0,
        priceNote: 'incl. filter',
        isEnabled: true,
      ),
      const GarageOilItemModel(
        id: 'oil_motul_10w40',
        brand: 'MOTUL',
        specBadge: 'Ester Core®',
        title: 'Motul 300V Chrono 10W-40',
        viscosity: '10W-40',
        approvals: 'Motorsport Ester Track Formulation',
        price: 110.0,
        priceNote: 'premium',
        isEnabled: true,
      ),
      const GarageOilItemModel(
        id: 'oil_liquimoly_5w30',
        brand: 'LIQUI MOLY',
        specBadge: 'VAG 504.00',
        title: 'Top Tec 4200 5W-30',
        viscosity: '5W-30',
        approvals: 'Longlife III German Formulation',
        price: 95.0,
        priceNote: 'incl. filter',
        isEnabled: true,
      ),
    ];

    // Diagnostic Scanners Inventory
    _scanners = [
      const GarageScannerItemModel(
        id: 'scan_autel_mk908',
        brand: 'AUTEL',
        specBadge: 'OEM Bi-Directional',
        title: 'Autel MaxiCOM MK908 Pro II',
        protocols: 'CAN-FD, DoIP',
        capabilities: 'Porsche, BMW, Mercedes ECU Coding',
        price: 65.0,
        priceNote: 'incl. report',
        isEnabled: true,
      ),
      const GarageScannerItemModel(
        id: 'scan_bosch_kts590',
        brand: 'BOSCH',
        specBadge: 'Euro Dealer',
        title: 'Bosch KTS 590 ESI[tronic]',
        protocols: 'PassThru J2534',
        capabilities: 'Full ABS, Airbag & ADAS Calibration',
        price: 85.0,
        priceNote: 'incl. report',
        isEnabled: true,
      ),
      const GarageScannerItemModel(
        id: 'scan_piwis_ista',
        brand: 'PIWIS / ISTA',
        specBadge: 'Factory Level',
        title: 'OEM Factory Telemetry Suite',
        protocols: 'PIWIS III / ISTA+',
        capabilities: 'Deep Module Flash & Live Telemetry',
        price: 120.0,
        priceNote: 'premium',
        isEnabled: true,
      ),
      const GarageScannerItemModel(
        id: 'scan_launch_ev',
        brand: 'LAUNCH',
        specBadge: 'EV & Hybrid',
        title: 'Launch X-431 PAD VII EV',
        protocols: 'HV BMS',
        capabilities: 'Battery SOH & Thermal Diagnostics',
        price: 95.0,
        priceNote: 'incl. report',
        isEnabled: true,
      ),
    ];
  }

  String get _activeGarageId {
    final uid = UserSession.instance.userId;
    return (uid != null && uid.isNotEmpty) ? uid : _defaultGarageId;
  }

  DocumentReference<Map<String, dynamic>> get _garageDoc =>
      _firestore.collection(FirebaseConstants.colGarages).doc(_activeGarageId);

  /// Syncs profile, appointments, oils, and scanners with Firestore.
  Future<void> syncWithFirestore() async {
    final targetId = _activeGarageId;
    if (_syncedGarageId == targetId) return;
    _syncedGarageId = targetId;
    try {
      final snap = await _garageDoc.get();
      final session = UserSession.instance;
      String? userDocAddress =
          session.userData?[FirebaseConstants.fieldAddress] as String?;
      String? userDocWilaya = session.wilaya;
      if ((userDocAddress == null || userDocAddress.trim().isEmpty) &&
          targetId != _defaultGarageId) {
        try {
          final userSnap = await _firestore
              .collection(FirebaseConstants.colUsers)
              .doc(targetId)
              .get();
          userDocAddress =
              userSnap.data()?[FirebaseConstants.fieldAddress] as String?;
          userDocWilaya ??=
              userSnap.data()?[FirebaseConstants.fieldWilaya] as String?;
        } catch (_) {}
      }

      if (snap.exists && snap.data() != null) {
        final loaded = GarageProfileModel.fromMap(snap.data()!, snap.id);
        // Backfill missing fields from UserSession / users/{uid}
        _profile = loaded.copyWith(
          garageName: loaded.garageName.isNotEmpty
              ? loaded.garageName
              : session.displayName,
          phone: loaded.phone.isNotEmpty ? loaded.phone : (session.phone ?? ''),
          email: loaded.email.isNotEmpty ? loaded.email : (session.email ?? ''),
          address: loaded.address.isNotEmpty
              ? loaded.address
              : (userDocAddress ?? ''),
          logoUrl: (loaded.logoUrl != null && loaded.logoUrl!.isNotEmpty)
              ? loaded.logoUrl
              : session.avatarUrl,
        );
      } else {
        final userRole = session.role;
        final gType = userRole == FirebaseConstants.roleScannerGarage
            ? 'scanner'
            : (userRole == FirebaseConstants.roleOilChangeGarage
                ? 'oil_change'
                : 'oil_and_scanner');
        _profile = _profile.copyWith(
          id: targetId,
          garageName: session.displayName,
          garageType: gType,
          phone: session.phone ?? '',
          email: session.email ?? '',
          address: userDocAddress ?? '',
          logoUrl: session.avatarUrl,
        );
        final map = _profile.toMap();
        if (userDocWilaya != null && userDocWilaya.isNotEmpty) {
          map[FirebaseConstants.fieldWilaya] = userDocWilaya;
        }
        await _garageDoc.set(map, SetOptions(merge: true));
      }

      final oilsSnap = await _garageDoc.collection('oils').get();
      if (oilsSnap.docs.isNotEmpty) {
        _oils = oilsSnap.docs
            .map((d) => GarageOilItemModel.fromMap(d.data(), d.id))
            .toList();
      }

      final scannersSnap = await _garageDoc.collection('scanners').get();
      if (scannersSnap.docs.isNotEmpty) {
        _scanners = scannersSnap.docs
            .map((d) => GarageScannerItemModel.fromMap(d.data(), d.id))
            .toList();
      }

      await _aptSub?.cancel();
      _aptSub = _firestore
          .collection(FirebaseConstants.colAppointments)
          .where('garage_id', isEqualTo: targetId)
          .snapshots()
          .listen((aptSnap) {
        _appointments = aptSnap.docs
            .map((d) => GarageAppointmentModel.fromMap(d.data(), d.id))
            .toList();
        notifyListeners();
      }, onError: (e) {
        debugPrint('GarageService appointments stream note: $e');
      });

      notifyListeners();
    } catch (e) {
      debugPrint('GarageService Firestore sync note: $e');
    }
  }

  Future<void> updateLogoUrl(String logoUrl) async {
    _profile = _profile.copyWith(logoUrl: logoUrl);
    notifyListeners();
    try {
      await _garageDoc.set(
        {FirebaseConstants.fieldImageUrl: logoUrl},
        SetOptions(merge: true),
      );
    } catch (e) {
      debugPrint('GarageService logo save note: $e');
    }
  }

  Future<void> saveDiagnosticReport({
    required String appointmentId,
    required String vehicleName,
    required String customerName,
    required String notes,
    String? reportImageUrl,
  }) async {
    try {
      await _firestore.collection(FirebaseConstants.colDiagnosticReports).add({
        'garage_id': _activeGarageId,
        'appointment_id': appointmentId,
        'vehicle_name': vehicleName,
        'customer_name': customerName,
        'notes': notes,
        FirebaseConstants.fieldImageUrl: reportImageUrl,
        FirebaseConstants.fieldCreatedAt: FieldValue.serverTimestamp(),
      });
    } catch (e) {
      debugPrint('GarageService diagnostic report save note: $e');
    }
  }

  List<GarageAppointmentModel> appointmentsForDate(DateTime date) {
    return _appointments.where((a) {
      final d = a.scheduledDate ?? DateTime.now();
      return d.year == date.year && d.month == date.month && d.day == date.day;
    }).toList();
  }

  Future<void> markAppointmentDone(
    String appointmentId, {
    String? diagnosticNotes,
  }) async {
    final idx = _appointments.indexWhere((a) => a.id == appointmentId);
    if (idx == -1) return;
    final trimmedNotes = diagnosticNotes?.trim();
    _appointments[idx] = _appointments[idx].copyWith(
      status: FirebaseConstants.statusCompleted,
      diagnosticNotes:
          (trimmedNotes != null && trimmedNotes.isNotEmpty) ? trimmedNotes : null,
    );
    notifyListeners();
    _persistAppointment(_appointments[idx]);
    if (trimmedNotes != null && trimmedNotes.isNotEmpty) {
      saveDiagnosticReport(
        appointmentId: _appointments[idx].id,
        vehicleName: _appointments[idx].vehicleName,
        customerName: _appointments[idx].customerName,
        notes: trimmedNotes,
      );
    }
    unawaited(_notifyAppointmentClient(
      appointmentId: appointmentId,
      title: 'Service Completed',
      body: '${_profile.garageName} marked your service as completed.',
    ));
  }

  Future<void> undoCompletedAppointment(String appointmentId) async {
    final idx = _appointments.indexWhere((a) => a.id == appointmentId);
    if (idx == -1) return;
    _appointments[idx] = _appointments[idx].copyWith(
      status: FirebaseConstants.statusConfirmed,
    );
    notifyListeners();
    _persistAppointment(_appointments[idx]);
  }

  Future<void> acceptBookingRequest(String requestId) async {
    final idx = _appointments.indexWhere((a) => a.id == requestId);
    if (idx == -1) return;
    final item = _appointments[idx];
    _appointments[idx] = item.copyWith(
      status: FirebaseConstants.statusConfirmed,
      bayLabel: item.bayLabel.contains('BAY') ? item.bayLabel : 'BAY 02',
    );
    notifyListeners();
    _persistAppointment(_appointments[idx]);
    unawaited(_notifyAppointmentClient(
      appointmentId: requestId,
      title: 'Booking Confirmed',
      body: '${_profile.garageName} confirmed your ${item.scheduledTime} appointment.',
    ));
  }

  Future<void> rejectBookingRequest(String requestId) async {
    final idx = _appointments.indexWhere((a) => a.id == requestId);
    if (idx == -1) return;
    final item = _appointments[idx];
    _appointments[idx] = item.copyWith(
      status: FirebaseConstants.statusRejected,
    );
    notifyListeners();
    _persistAppointment(_appointments[idx]);
    unawaited(_notifyAppointmentClient(
      appointmentId: requestId,
      title: 'Booking Declined',
      body: '${_profile.garageName} could not accept your booking request.',
    ));
  }

  Future<void> _notifyAppointmentClient({
    required String appointmentId,
    required String title,
    required String body,
  }) async {
    try {
      final doc = await _firestore
          .collection(FirebaseConstants.colAppointments)
          .doc(appointmentId)
          .get();
      final clientId = doc.data()?['client_id'] as String?;
      if (clientId != null && clientId.isNotEmpty && clientId != 'guest_driver') {
        await PushNotificationService.instance.sendPush(
          targetUserId: clientId,
          title: title,
          body: body,
        );
      }
    } catch (_) {}
  }

  Future<void> toggleOilItem(String oilId, bool isEnabled) async {
    final idx = _oils.indexWhere((o) => o.id == oilId);
    if (idx == -1) return;
    _oils[idx] = _oils[idx].copyWith(isEnabled: isEnabled);
    notifyListeners();
    try {
      await _garageDoc.collection('oils').doc(oilId).set(_oils[idx].toMap(), SetOptions(merge: true));
      await _syncBaseOilPriceToGarage();
    } catch (_) {}
  }

  Future<void> updateOilPrice(String oilId, double newPrice) async {
    final idx = _oils.indexWhere((o) => o.id == oilId);
    if (idx == -1) return;
    _oils[idx] = _oils[idx].copyWith(price: newPrice);
    notifyListeners();
    try {
      await _garageDoc.collection('oils').doc(oilId).set(_oils[idx].toMap(), SetOptions(merge: true));
      await _syncBaseOilPriceToGarage();
    } catch (_) {}
  }

  Future<void> addOilFromCatalog(GarageOilItemModel item) async {
    final exists = _oils.any(
      (o) => o.title.toLowerCase() == item.title.toLowerCase(),
    );
    if (exists) return;
    _oils.add(item);
    notifyListeners();
    try {
      await _garageDoc.collection('oils').doc(item.id).set(item.toMap());
      await _syncBaseOilPriceToGarage();
    } catch (_) {}
  }

  Future<void> _syncBaseOilPriceToGarage() async {
    final enabledPrices = _oils
        .where((o) => o.isEnabled && o.price > 0)
        .map((o) => o.price)
        .toList();
    if (enabledPrices.isEmpty) return;
    enabledPrices.sort();
    final minPrice = enabledPrices.first;
    await _garageDoc.set({
      FirebaseConstants.fieldPrice: minPrice,
      'oil_change_price': minPrice,
    }, SetOptions(merge: true));
  }

  Future<void> toggleScannerItem(String scannerId, bool isEnabled) async {
    final idx = _scanners.indexWhere((s) => s.id == scannerId);
    if (idx == -1) return;
    _scanners[idx] = _scanners[idx].copyWith(isEnabled: isEnabled);
    notifyListeners();
    try {
      await _garageDoc.collection('scanners').doc(scannerId).set(_scanners[idx].toMap(), SetOptions(merge: true));
    } catch (_) {}
  }

  Future<void> updateScannerPrice(String scannerId, double newPrice) async {
    final idx = _scanners.indexWhere((s) => s.id == scannerId);
    if (idx == -1) return;
    _scanners[idx] = _scanners[idx].copyWith(price: newPrice);
    notifyListeners();
    try {
      await _garageDoc.collection('scanners').doc(scannerId).set(_scanners[idx].toMap(), SetOptions(merge: true));
    } catch (_) {}
  }

  Future<void> addScannerFromCatalog(GarageScannerItemModel item) async {
    final exists = _scanners.any(
      (s) => s.title.toLowerCase() == item.title.toLowerCase(),
    );
    if (exists) return;
    _scanners.add(item);
    notifyListeners();
    try {
      await _garageDoc.collection('scanners').doc(item.id).set(item.toMap());
    } catch (_) {}
  }

  Future<void> updateWorkshopProfile({
    String? garageName,
    String? phone,
    required String address,
    String? landmark,
    required String operatingHours,
    required int activeBays,
    int? maxDailyCapacity,
    double? scannerDiagnosticRate,
  }) async {
    _profile = _profile.copyWith(
      garageName: garageName,
      phone: phone,
      address: address,
      landmark: landmark,
      operatingHours: operatingHours,
      activeBays: activeBays,
      maxDailyCapacity: maxDailyCapacity,
      scannerDiagnosticRate: scannerDiagnosticRate,
    );
    notifyListeners();
    try {
      final map = _profile.toMap();
      if (scannerDiagnosticRate != null && scannerDiagnosticRate > 0) {
        map['scanner_price'] = scannerDiagnosticRate;
        map[FirebaseConstants.fieldPrice] = scannerDiagnosticRate;
      }
      await _firestore
          .collection(FirebaseConstants.colGarages)
          .doc(_activeGarageId)
          .set(map, SetOptions(merge: true));
      if (_activeGarageId != _defaultGarageId) {
        await _firestore
            .collection(FirebaseConstants.colUsers)
            .doc(_activeGarageId)
            .set({
          FirebaseConstants.fieldAddress: address,
          FirebaseConstants.fieldUpdatedAt: FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      }
    } catch (e) {
      debugPrint('GarageService profile save note: $e');
    }
  }

  Future<void> toggleOnlineStatus(bool isOnline) async {
    _profile = _profile.copyWith(isOnline: isOnline);
    notifyListeners();
    try {
      await _firestore
          .collection(FirebaseConstants.colGarages)
          .doc(_activeGarageId)
          .set(
            {FirebaseConstants.fieldIsActive: isOnline},
            SetOptions(merge: true),
          );
    } catch (e) {
      debugPrint('GarageService online toggle note: $e');
    }
  }

  Future<void> updateBookingPreferences({
    bool? instantBooking,
    bool? smsAlerts,
    int? maxDailyCapacity,
    double? scannerDiagnosticRate,
  }) async {
    _profile = _profile.copyWith(
      instantBooking: instantBooking,
      smsAlerts: smsAlerts,
      maxDailyCapacity: maxDailyCapacity,
      scannerDiagnosticRate: scannerDiagnosticRate,
    );
    notifyListeners();
    try {
      final map = _profile.toMap();
      if (scannerDiagnosticRate != null && scannerDiagnosticRate > 0) {
        map['scanner_price'] = scannerDiagnosticRate;
        map[FirebaseConstants.fieldPrice] = scannerDiagnosticRate;
      }
      await _firestore
          .collection(FirebaseConstants.colGarages)
          .doc(_activeGarageId)
          .set(map, SetOptions(merge: true));
    } catch (e) {
      debugPrint('GarageService preferences save note: $e');
    }
  }

  Future<void> _persistAppointment(GarageAppointmentModel apt) async {
    try {
      final data = apt.toMap();
      data['garage_id'] = _activeGarageId;
      await _firestore
          .collection(FirebaseConstants.colAppointments)
          .doc(apt.id)
          .set(data, SetOptions(merge: true));
    } catch (e) {
      debugPrint('GarageService appointment persist note: $e');
    }
  }
}
