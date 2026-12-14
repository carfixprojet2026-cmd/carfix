import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:carfix/core/constants/firebase_constants.dart';

class GarageProfileModel {
  final String id;
  final String garageName;
  final String garageType; // 'oil_and_scanner' | 'oil_change' | 'scanner'
  final String phone;
  final String address;
  final String landmark;
  final String operatingHours;
  final int activeBays;
  final bool isOnline;
  final bool instantBooking;
  final bool smsAlerts;
  final int maxDailyCapacity;
  final String email;
  final double scannerDiagnosticRate;
  final String? logoUrl;

  const GarageProfileModel({
    required this.id,
    required this.garageName,
    required this.garageType,
    required this.phone,
    required this.address,
    this.landmark = '',
    required this.operatingHours,
    required this.activeBays,
    required this.isOnline,
    required this.instantBooking,
    required this.smsAlerts,
    required this.maxDailyCapacity,
    required this.email,
    this.scannerDiagnosticRate = 65.0,
    this.logoUrl,
  });

  factory GarageProfileModel.defaultProfile() {
    return const GarageProfileModel(
      id: '',
      garageName: '',
      garageType: 'oil_change',
      phone: '',
      address: '',
      landmark: '',
      operatingHours: 'Mon - Sat: 8:00 AM - 6:00 PM',
      activeBays: 2,
      isOnline: true,
      instantBooking: true,
      smsAlerts: true,
      maxDailyCapacity: 10,
      email: '',
      scannerDiagnosticRate: 0.0,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      FirebaseConstants.fieldId: id,
      FirebaseConstants.fieldGarageName: garageName,
      FirebaseConstants.fieldGarageType: garageType,
      FirebaseConstants.fieldPhoneNumber: phone,
      FirebaseConstants.fieldAddress: address,
      'landmark': landmark,
      FirebaseConstants.fieldOpeningHours: operatingHours,
      'active_bays': activeBays,
      FirebaseConstants.fieldIsActive: isOnline,
      'instant_booking': instantBooking,
      'sms_alerts': smsAlerts,
      'max_daily_capacity': maxDailyCapacity,
      FirebaseConstants.fieldEmail: email,
      'scanner_diagnostic_rate': scannerDiagnosticRate,
      FirebaseConstants.fieldImageUrl: logoUrl,
    };
  }

  factory GarageProfileModel.fromMap(Map<String, dynamic> map, String docId) {
    return GarageProfileModel(
      id: docId,
      garageName: map[FirebaseConstants.fieldGarageName] as String? ?? '',
      garageType: map[FirebaseConstants.fieldGarageType] as String? ??
          'oil_change',
      phone: map[FirebaseConstants.fieldPhoneNumber] as String? ?? '',
      address: map[FirebaseConstants.fieldAddress] as String? ?? '',
      landmark:
          map['landmark'] as String? ?? map['simple_address'] as String? ?? '',
      operatingHours: map[FirebaseConstants.fieldOpeningHours] as String? ??
          'Mon - Sat: 8:00 AM - 6:00 PM',
      activeBays: (map['active_bays'] as num?)?.toInt() ?? 2,
      isOnline: map[FirebaseConstants.fieldIsActive] as bool? ?? true,
      instantBooking: map['instant_booking'] as bool? ?? true,
      smsAlerts: map['sms_alerts'] as bool? ?? true,
      maxDailyCapacity: (map['max_daily_capacity'] as num?)?.toInt() ?? 10,
      email: map[FirebaseConstants.fieldEmail] as String? ?? '',
      scannerDiagnosticRate:
          (map['scanner_diagnostic_rate'] as num?)?.toDouble() ?? 0.0,
      logoUrl: map[FirebaseConstants.fieldImageUrl] as String?,
    );
  }

  GarageProfileModel copyWith({
    String? id,
    String? garageName,
    String? garageType,
    String? phone,
    String? address,
    String? landmark,
    String? operatingHours,
    int? activeBays,
    bool? isOnline,
    bool? instantBooking,
    bool? smsAlerts,
    int? maxDailyCapacity,
    String? email,
    double? scannerDiagnosticRate,
    String? logoUrl,
  }) {
    return GarageProfileModel(
      id: id ?? this.id,
      garageName: garageName ?? this.garageName,
      garageType: garageType ?? this.garageType,
      phone: phone ?? this.phone,
      address: address ?? this.address,
      landmark: landmark ?? this.landmark,
      operatingHours: operatingHours ?? this.operatingHours,
      activeBays: activeBays ?? this.activeBays,
      isOnline: isOnline ?? this.isOnline,
      instantBooking: instantBooking ?? this.instantBooking,
      smsAlerts: smsAlerts ?? this.smsAlerts,
      maxDailyCapacity: maxDailyCapacity ?? this.maxDailyCapacity,
      email: email ?? this.email,
      scannerDiagnosticRate:
          scannerDiagnosticRate ?? this.scannerDiagnosticRate,
      logoUrl: logoUrl ?? this.logoUrl,
    );
  }
}

class GarageAppointmentModel {
  final String id;
  final String customerName;
  final String customerPhone;
  final String vehicleName;
  final String
      serviceType; // FirebaseConstants.serviceOilChange | serviceScannerDiagnosis
  final String
      serviceDetail; // e.g. 'Mobil 1 FS 0W-40 Synthetic' or 'OBD-II Full System Scan'
  final String scheduledTime; // e.g. '10:30 AM'
  final String scheduledDayLabel; // e.g. 'Today • 03:30 PM'
  final String bayLabel; // e.g. 'BAY 01'
  final double price;
  final String
      status; // FirebaseConstants.statusPending | statusConfirmed | statusCompleted | statusRejected
  final String? badgeTag; // e.g. 'VIP', 'REPEAT', 'AMG SPEC', 'SCANNER'
  final String? diagnosticNotes;
  final DateTime? scheduledDate;

  const GarageAppointmentModel({
    required this.id,
    required this.customerName,
    required this.customerPhone,
    required this.vehicleName,
    required this.serviceType,
    required this.serviceDetail,
    required this.scheduledTime,
    required this.scheduledDayLabel,
    required this.bayLabel,
    required this.price,
    required this.status,
    this.badgeTag,
    this.diagnosticNotes,
    this.scheduledDate,
  });

  bool get isScanner =>
      serviceType == FirebaseConstants.serviceScannerDiagnosis;
  bool get isCompleted => status == FirebaseConstants.statusCompleted;
  bool get isPending => status == FirebaseConstants.statusPending;
  bool get isUpcoming =>
      status == FirebaseConstants.statusConfirmed ||
      status == FirebaseConstants.statusInProgress;

  Map<String, dynamic> toMap() {
    return {
      FirebaseConstants.fieldId: id,
      'customer_name': customerName,
      'customer_phone': customerPhone,
      'vehicle_name': vehicleName,
      'service_type': serviceType,
      'service_detail': serviceDetail,
      'scheduled_time': scheduledTime,
      'scheduled_day_label': scheduledDayLabel,
      'bay_label': bayLabel,
      FirebaseConstants.fieldPrice: price,
      'status': status,
      'badge_tag': badgeTag,
      'diagnostic_notes': diagnosticNotes,
      'scheduled_date': scheduledDate?.toIso8601String(),
    };
  }

  factory GarageAppointmentModel.fromMap(
    Map<String, dynamic> map,
    String docId,
  ) {
    final vehicleMap = map['vehicle'] is Map
        ? Map<String, dynamic>.from(map['vehicle'] as Map)
        : null;
    final resolvedCustomerName =
        (map['customer_name'] as String?)?.trim().isNotEmpty == true
            ? map['customer_name'] as String
            : (map['client_name'] as String?)?.trim().isNotEmpty == true
                ? map['client_name'] as String
                : 'Customer';
    final resolvedPhone =
        (map['customer_phone'] as String?)?.trim().isNotEmpty == true
            ? map['customer_phone'] as String
            : (map['client_phone'] as String?) ?? '';
    final resolvedVehicle =
        (map['vehicle_name'] as String?)?.trim().isNotEmpty == true
            ? map['vehicle_name'] as String
            : (vehicleMap?['model'] as String?) ?? '';
    final resolvedDetail =
        (map['service_detail'] as String?)?.trim().isNotEmpty == true
            ? map['service_detail'] as String
            : (map['notes'] as String?) ?? '';
    final resolvedTime =
        (map['scheduled_time'] as String?)?.trim().isNotEmpty == true
            ? map['scheduled_time'] as String
            : (map['time_slot'] as String?) ?? '10:00 AM';
    final rawDate = map['scheduled_date'] ?? map['scheduled_at'];
    DateTime? parsedDate;
    if (rawDate is Timestamp) {
      parsedDate = rawDate.toDate();
    } else if (rawDate is String) {
      parsedDate = DateTime.tryParse(rawDate);
    }

    return GarageAppointmentModel(
      id: docId,
      customerName: resolvedCustomerName,
      customerPhone: resolvedPhone,
      vehicleName: resolvedVehicle,
      serviceType:
          map['service_type'] as String? ?? FirebaseConstants.serviceOilChange,
      serviceDetail: resolvedDetail,
      scheduledTime: resolvedTime,
      scheduledDayLabel: map['scheduled_day_label'] as String? ?? 'Today',
      bayLabel: map['bay_label'] as String? ?? 'BAY 01',
      price: (map[FirebaseConstants.fieldPrice] as num?)?.toDouble() ?? 0.0,
      status: map['status'] as String? ?? FirebaseConstants.statusPending,
      badgeTag: map['badge_tag'] as String?,
      diagnosticNotes: map['diagnostic_notes'] as String?,
      scheduledDate: parsedDate,
    );
  }

  GarageAppointmentModel copyWith({
    String? id,
    String? customerName,
    String? customerPhone,
    String? vehicleName,
    String? serviceType,
    String? serviceDetail,
    String? scheduledTime,
    String? scheduledDayLabel,
    String? bayLabel,
    double? price,
    String? status,
    String? badgeTag,
    String? diagnosticNotes,
    DateTime? scheduledDate,
  }) {
    return GarageAppointmentModel(
      id: id ?? this.id,
      customerName: customerName ?? this.customerName,
      customerPhone: customerPhone ?? this.customerPhone,
      vehicleName: vehicleName ?? this.vehicleName,
      serviceType: serviceType ?? this.serviceType,
      serviceDetail: serviceDetail ?? this.serviceDetail,
      scheduledTime: scheduledTime ?? this.scheduledTime,
      scheduledDayLabel: scheduledDayLabel ?? this.scheduledDayLabel,
      bayLabel: bayLabel ?? this.bayLabel,
      price: price ?? this.price,
      status: status ?? this.status,
      badgeTag: badgeTag ?? this.badgeTag,
      diagnosticNotes: diagnosticNotes ?? this.diagnosticNotes,
      scheduledDate: scheduledDate ?? this.scheduledDate,
    );
  }
}

class GarageOilItemModel {
  final String id;
  final String brand;
  final String specBadge;
  final String title;
  final String viscosity;
  final String approvals;
  final double price;
  final String priceNote;
  final bool isEnabled;

  const GarageOilItemModel({
    required this.id,
    required this.brand,
    required this.specBadge,
    required this.title,
    required this.viscosity,
    required this.approvals,
    required this.price,
    required this.priceNote,
    required this.isEnabled,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'brand': brand,
      'spec_badge': specBadge,
      'title': title,
      'viscosity': viscosity,
      'approvals': approvals,
      'price': price,
      'price_note': priceNote,
      'is_enabled': isEnabled,
    };
  }

  factory GarageOilItemModel.fromMap(Map<String, dynamic> map, String docId) {
    return GarageOilItemModel(
      id: docId,
      brand: map['brand'] as String? ?? 'MOBIL 1',
      specBadge: map['spec_badge'] as String? ?? 'Euro Spec',
      title: map['title'] as String? ?? '',
      viscosity: map['viscosity'] as String? ?? '5W-30',
      approvals: map['approvals'] as String? ?? '',
      price: (map['price'] as num?)?.toDouble() ?? 89.0,
      priceNote: map['price_note'] as String? ?? 'incl. filter',
      isEnabled: map['is_enabled'] as bool? ?? true,
    );
  }

  GarageOilItemModel copyWith({
    String? id,
    String? brand,
    String? specBadge,
    String? title,
    String? viscosity,
    String? approvals,
    double? price,
    String? priceNote,
    bool? isEnabled,
  }) {
    return GarageOilItemModel(
      id: id ?? this.id,
      brand: brand ?? this.brand,
      specBadge: specBadge ?? this.specBadge,
      title: title ?? this.title,
      viscosity: viscosity ?? this.viscosity,
      approvals: approvals ?? this.approvals,
      price: price ?? this.price,
      priceNote: priceNote ?? this.priceNote,
      isEnabled: isEnabled ?? this.isEnabled,
    );
  }
}

class GarageScannerItemModel {
  final String id;
  final String brand;
  final String specBadge;
  final String title;
  final String protocols;
  final String capabilities;
  final double price;
  final String priceNote;
  final bool isEnabled;

  const GarageScannerItemModel({
    required this.id,
    required this.brand,
    required this.specBadge,
    required this.title,
    required this.protocols,
    required this.capabilities,
    required this.price,
    required this.priceNote,
    required this.isEnabled,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'brand': brand,
      'spec_badge': specBadge,
      'title': title,
      'protocols': protocols,
      'capabilities': capabilities,
      'price': price,
      'price_note': priceNote,
      'is_enabled': isEnabled,
    };
  }

  factory GarageScannerItemModel.fromMap(
      Map<String, dynamic> map, String docId) {
    return GarageScannerItemModel(
      id: docId,
      brand: map['brand'] as String? ?? 'AUTEL',
      specBadge: map['spec_badge'] as String? ?? 'OEM Bi-Directional',
      title: map['title'] as String? ?? '',
      protocols: map['protocols'] as String? ?? 'CAN-FD',
      capabilities: map['capabilities'] as String? ?? '',
      price: (map['price'] as num?)?.toDouble() ?? 65.0,
      priceNote: map['price_note'] as String? ?? 'incl. report',
      isEnabled: map['is_enabled'] as bool? ?? true,
    );
  }

  GarageScannerItemModel copyWith({
    String? id,
    String? brand,
    String? specBadge,
    String? title,
    String? protocols,
    String? capabilities,
    double? price,
    String? priceNote,
    bool? isEnabled,
  }) {
    return GarageScannerItemModel(
      id: id ?? this.id,
      brand: brand ?? this.brand,
      specBadge: specBadge ?? this.specBadge,
      title: title ?? this.title,
      protocols: protocols ?? this.protocols,
      capabilities: capabilities ?? this.capabilities,
      price: price ?? this.price,
      priceNote: priceNote ?? this.priceNote,
      isEnabled: isEnabled ?? this.isEnabled,
    );
  }
}
