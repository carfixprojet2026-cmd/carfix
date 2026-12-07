import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:carfix/core/constants/firebase_constants.dart';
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
  bool _hasSyncedFirestore = false;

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
    _appointments = [
      // Active Bay Queue (matches Screenshot 1 + Scanner item)
      const GarageAppointmentModel(
        id: 'apt_101',
        customerName: 'Marcus Vance',
        customerPhone: '(310) 555-4819',
        vehicleName: 'BMW M3 Competition (2023)',
        serviceType: FirebaseConstants.serviceOilChange,
        serviceDetail: 'Mobil 1 FS 0W-40 Synthetic',
        scheduledTime: '10:30 AM',
        scheduledDayLabel: 'Today • 10:30 AM',
        bayLabel: 'BAY 01',
        price: 89.0,
        status: FirebaseConstants.statusConfirmed,
      ),
      const GarageAppointmentModel(
        id: 'apt_102',
        customerName: 'Sarah Jenkins',
        customerPhone: '(310) 555-9011',
        vehicleName: 'Toyota GR Supra',
        serviceType: FirebaseConstants.serviceOilChange,
        serviceDetail: 'Motul 300V Chrono 10W-40',
        scheduledTime: '11:45 AM',
        scheduledDayLabel: 'Today • 11:45 AM',
        bayLabel: 'BAY 02',
        price: 110.0,
        status: FirebaseConstants.statusConfirmed,
      ),
      const GarageAppointmentModel(
        id: 'apt_103',
        customerName: 'Elena Rostova',
        customerPhone: '(310) 555-8831',
        vehicleName: 'Audi RS6 Avant',
        serviceType: FirebaseConstants.serviceOilChange,
        serviceDetail: 'Castrol EDGE 5W-30 Advanced',
        scheduledTime: '02:15 PM',
        scheduledDayLabel: 'Today • 02:15 PM',
        bayLabel: 'BAY 01',
        price: 79.0,
        status: FirebaseConstants.statusConfirmed,
      ),
      const GarageAppointmentModel(
        id: 'apt_104',
        customerName: 'Julian Mercer',
        customerPhone: '(310) 555-6420',
        vehicleName: 'Porsche Taycan Turbo S (2023)',
        serviceType: FirebaseConstants.serviceScannerDiagnosis,
        serviceDetail: 'OBD-II Full ECU & Telemetry Scan',
        scheduledTime: '04:00 PM',
        scheduledDayLabel: 'Today • 04:00 PM',
        bayLabel: 'BAY 03',
        price: 65.0,
        status: FirebaseConstants.statusConfirmed,
        badgeTag: 'SCANNER',
      ),

      // Completed Shifts (matches Screenshot 1)
      const GarageAppointmentModel(
        id: 'apt_201',
        customerName: 'Alex Morgan',
        customerPhone: '(310) 555-2210',
        vehicleName: 'Porsche 911 Carrera 4S',
        serviceType: FirebaseConstants.serviceOilChange,
        serviceDetail: 'Mobil 1 FS 0W-40 Synthetic',
        scheduledTime: '09:00 AM',
        scheduledDayLabel: 'Today • 09:00 AM',
        bayLabel: 'BAY 01',
        price: 89.0,
        status: FirebaseConstants.statusCompleted,
      ),
      const GarageAppointmentModel(
        id: 'apt_202',
        customerName: 'Liam Thorne',
        customerPhone: '(310) 555-7741',
        vehicleName: 'BMW M5 CS (2022)',
        serviceType: FirebaseConstants.serviceScannerDiagnosis,
        serviceDetail: 'OBD-II Fault Code & Sensor Scan',
        scheduledTime: '08:15 AM',
        scheduledDayLabel: 'Today • 08:15 AM',
        bayLabel: 'BAY 02',
        price: 65.0,
        status: FirebaseConstants.statusCompleted,
        badgeTag: 'SCANNER',
      ),

      // Pending Booking Requests (matches Screenshot 2)
      const GarageAppointmentModel(
        id: 'req_301',
        customerName: 'David Chen',
        customerPhone: '+1 (213) 555-8831',
        vehicleName: '2022 Porsche 718 Cayman GTS',
        serviceType: FirebaseConstants.serviceOilChange,
        serviceDetail: 'Mobil 1 FS 0W-40 Synth',
        scheduledTime: '03:30 PM',
        scheduledDayLabel: 'Today • 03:30 PM',
        bayLabel: 'BAY 01 PREP',
        price: 89.0,
        status: FirebaseConstants.statusPending,
        badgeTag: 'VIP',
      ),
      const GarageAppointmentModel(
        id: 'req_302',
        customerName: 'Michael Vance',
        customerPhone: '+1 (310) 555-2490',
        vehicleName: '2021 BMW M4 Coupe',
        serviceType: FirebaseConstants.serviceOilChange,
        serviceDetail: 'Castrol EDGE 5W-30',
        scheduledTime: '11:00 AM',
        scheduledDayLabel: 'Tomorrow • 11:00 AM',
        bayLabel: 'STANDARD',
        price: 79.0,
        status: FirebaseConstants.statusPending,
        badgeTag: 'REPEAT',
      ),
      const GarageAppointmentModel(
        id: 'req_303',
        customerName: 'Olivia Taylor',
        customerPhone: '+1 (424) 555-7312',
        vehicleName: '2023 Mercedes-AMG C63',
        serviceType: FirebaseConstants.serviceOilChange,
        serviceDetail: 'Liqui Moly Top Tec 4200',
        scheduledTime: '02:00 PM',
        scheduledDayLabel: 'Tomorrow • 02:00 PM',
        bayLabel: 'BAY 02 RESERVED',
        price: 95.0,
        status: FirebaseConstants.statusPending,
        badgeTag: 'AMG SPEC',
      ),
      const GarageAppointmentModel(
        id: 'req_304',
        customerName: 'Daniel Brooks',
        customerPhone: '+1 (310) 555-3910',
        vehicleName: '2022 Porsche 911 GT3',
        serviceType: FirebaseConstants.serviceScannerDiagnosis,
        serviceDetail: 'PIWIS III Full ECU & Telemetry Scan',
        scheduledTime: '01:00 PM',
        scheduledDayLabel: 'Today • 01:00 PM',
        bayLabel: 'BAY 03 PREP',
        price: 120.0,
        status: FirebaseConstants.statusPending,
        badgeTag: 'SCANNER',
      ),
      const GarageAppointmentModel(
        id: 'req_305',
        customerName: 'Sofia Patel',
        customerPhone: '+1 (424) 555-9184',
        vehicleName: '2023 Audi e-tron GT',
        serviceType: FirebaseConstants.serviceScannerDiagnosis,
        serviceDetail: 'Launch EV High-Voltage Battery Scan',
        scheduledTime: '04:30 PM',
        scheduledDayLabel: 'Tomorrow • 04:30 PM',
        bayLabel: 'BAY 04 EV',
        price: 95.0,
        status: FirebaseConstants.statusPending,
        badgeTag: 'EV SCAN',
      ),
      GarageAppointmentModel(
        id: 'apt_future_1',
        customerName: 'Noah Sterling',
        customerPhone: '(310) 555-3318',
        vehicleName: '2024 BMW M2 Coupe',
        serviceType: FirebaseConstants.serviceScannerDiagnosis,
        serviceDetail: 'OBD-II Pre-Track ECU & Boost Check',
        scheduledTime: '11:00 AM',
        scheduledDayLabel: 'Tomorrow • 11:00 AM',
        bayLabel: 'BAY 03',
        price: 65.0,
        status: FirebaseConstants.statusConfirmed,
        badgeTag: 'SCANNER',
        scheduledDate: DateTime.now().add(const Duration(days: 1)),
      ),
      GarageAppointmentModel(
        id: 'apt_future_2',
        customerName: 'Chloe Bennett',
        customerPhone: '(424) 555-7702',
        vehicleName: '2023 Porsche Macan GTS',
        serviceType: FirebaseConstants.serviceScannerDiagnosis,
        serviceDetail: 'PIWIS III Full System & ADAS Check',
        scheduledTime: '02:30 PM',
        scheduledDayLabel: 'Next Week • 02:30 PM',
        bayLabel: 'BAY 03',
        price: 85.0,
        status: FirebaseConstants.statusConfirmed,
        badgeTag: 'SCANNER',
        scheduledDate: DateTime.now().add(const Duration(days: 5)),
      ),
      GarageAppointmentModel(
        id: 'apt_future_3',
        customerName: 'Ethan Morales',
        customerPhone: '(213) 555-8820',
        vehicleName: '2022 Mercedes-AMG GT 63',
        serviceType: FirebaseConstants.serviceScannerDiagnosis,
        serviceDetail: 'Bosch KTS 590 Full Module Scan',
        scheduledTime: '10:00 AM',
        scheduledDayLabel: 'Next Month • 10:00 AM',
        bayLabel: 'BAY 02',
        price: 85.0,
        status: FirebaseConstants.statusConfirmed,
        badgeTag: 'SCANNER',
        scheduledDate: DateTime.now().add(const Duration(days: 32)),
      ),
    ];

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

  DocumentReference<Map<String, dynamic>> get _garageDoc =>
      _firestore.collection(FirebaseConstants.colGarages).doc(_defaultGarageId);

  /// Syncs profile, appointments, oils, and scanners with Firestore.
  Future<void> syncWithFirestore() async {
    if (_hasSyncedFirestore) return;
    _hasSyncedFirestore = true;
    try {
      final snap = await _garageDoc.get();
      if (snap.exists && snap.data() != null) {
        _profile = GarageProfileModel.fromMap(snap.data()!, snap.id);
      } else {
        await _garageDoc.set(_profile.toMap());
      }

      final oilsSnap = await _garageDoc.collection('oils').get();
      if (oilsSnap.docs.isNotEmpty) {
        _oils = oilsSnap.docs
            .map((d) => GarageOilItemModel.fromMap(d.data(), d.id))
            .toList();
      } else {
        for (final oil in _oils) {
          await _garageDoc.collection('oils').doc(oil.id).set(oil.toMap());
        }
      }

      final scannersSnap = await _garageDoc.collection('scanners').get();
      if (scannersSnap.docs.isNotEmpty) {
        _scanners = scannersSnap.docs
            .map((d) => GarageScannerItemModel.fromMap(d.data(), d.id))
            .toList();
      } else {
        for (final sc in _scanners) {
          await _garageDoc.collection('scanners').doc(sc.id).set(sc.toMap());
        }
      }

      final aptSnap = await _firestore
          .collection(FirebaseConstants.colAppointments)
          .where('garage_id', isEqualTo: _defaultGarageId)
          .get();
      if (aptSnap.docs.isNotEmpty) {
        _appointments = aptSnap.docs
            .map((d) => GarageAppointmentModel.fromMap(d.data(), d.id))
            .toList();
      } else {
        for (final apt in _appointments) {
          await _persistAppointment(apt);
        }
      }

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
        'garage_id': _defaultGarageId,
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
  }

  Future<void> toggleOilItem(String oilId, bool isEnabled) async {
    final idx = _oils.indexWhere((o) => o.id == oilId);
    if (idx == -1) return;
    _oils[idx] = _oils[idx].copyWith(isEnabled: isEnabled);
    notifyListeners();
    try {
      await _garageDoc.collection('oils').doc(oilId).set(_oils[idx].toMap(), SetOptions(merge: true));
    } catch (_) {}
  }

  Future<void> updateOilPrice(String oilId, double newPrice) async {
    final idx = _oils.indexWhere((o) => o.id == oilId);
    if (idx == -1) return;
    _oils[idx] = _oils[idx].copyWith(price: newPrice);
    notifyListeners();
    try {
      await _garageDoc.collection('oils').doc(oilId).set(_oils[idx].toMap(), SetOptions(merge: true));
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
    } catch (_) {}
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
    required String garageName,
    required String phone,
    required String address,
    required String operatingHours,
    required int activeBays,
  }) async {
    _profile = _profile.copyWith(
      garageName: garageName,
      phone: phone,
      address: address,
      operatingHours: operatingHours,
      activeBays: activeBays,
    );
    notifyListeners();
    try {
      await _firestore
          .collection(FirebaseConstants.colGarages)
          .doc(_defaultGarageId)
          .set(_profile.toMap(), SetOptions(merge: true));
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
          .doc(_defaultGarageId)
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
      await _firestore
          .collection(FirebaseConstants.colGarages)
          .doc(_defaultGarageId)
          .set(_profile.toMap(), SetOptions(merge: true));
    } catch (e) {
      debugPrint('GarageService preferences save note: $e');
    }
  }

  Future<void> _persistAppointment(GarageAppointmentModel apt) async {
    try {
      final data = apt.toMap();
      data['garage_id'] = _defaultGarageId;
      await _firestore
          .collection(FirebaseConstants.colAppointments)
          .doc(apt.id)
          .set(data, SetOptions(merge: true));
    } catch (e) {
      debugPrint('GarageService appointment persist note: $e');
    }
  }
}
