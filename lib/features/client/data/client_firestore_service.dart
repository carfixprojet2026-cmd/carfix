import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/firebase_constants.dart';
import '../../../../core/services/push_notification_service.dart';
import '../../../../core/services/user_session.dart';
import 'booking_availability_service.dart';
import 'models/client_models.dart';

/// Real-time Firestore data streams for the Client experience.
class ClientFirestoreService {
  ClientFirestoreService._internal();
  static final ClientFirestoreService instance =
      ClientFirestoreService._internal();

  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // ---------------------------------------------------------------------------
  // APPOINTMENTS (Active Bookings & Maintenance History)
  // ---------------------------------------------------------------------------
  Stream<List<AppointmentBooking>> streamActiveBookings(String? clientId) {
    if (clientId == null || clientId.isEmpty) {
      return Stream.value(const []);
    }

    return _db
        .collection(FirebaseConstants.colAppointments)
        .where('client_id', isEqualTo: clientId)
        .snapshots()
        .map((snap) {
      final list = <AppointmentBooking>[];
      for (final doc in snap.docs) {
        final data = doc.data();
        final status = (data['status'] as String? ?? 'pending').toLowerCase();
        if (status == FirebaseConstants.statusCancelled ||
            status == FirebaseConstants.statusRejected ||
            status == FirebaseConstants.statusCompleted) {
          continue;
        }
        list.add(_mapAppointment(doc.id, data));
      }
      list.sort((a, b) {
        final da = a.scheduledAt ?? DateTime(2099);
        final db = b.scheduledAt ?? DateTime(2099);
        return da.compareTo(db);
      });
      return list;
    });
  }

  Stream<List<MaintenanceRecordItem>> streamMaintenanceHistory(
      String? clientId) {
    if (clientId == null || clientId.isEmpty) {
      return Stream.value(const []);
    }

    return _db
        .collection(FirebaseConstants.colAppointments)
        .where('client_id', isEqualTo: clientId)
        .where('status', isEqualTo: FirebaseConstants.statusCompleted)
        .snapshots()
        .map((snap) {
      final list = snap.docs.map((doc) {
        final data = doc.data();
        final serviceType = data['service_type'] as String? ?? 'oil_change';
        final garageName = data['garage_name'] as String? ?? 'Certified Garage';
        final price = (data['price'] as num?)?.toDouble() ?? 89.0;
        final notes = data['notes'] as String? ?? '';
        final dt = _parseDateTime(data['scheduled_at']) ??
            _parseDateTime(data['created_at']) ??
            DateTime.now();

        final isOil = serviceType == FirebaseConstants.serviceOilChange;
        final isScan = serviceType == FirebaseConstants.serviceScannerDiagnosis;

        return MaintenanceRecordItem(
          id: doc.id,
          title: isOil
              ? 'Synthetic Oil & Filter Service'
              : (isScan
                  ? 'OEM Diagnostic Scan & Inspection'
                  : 'Authorized Workshop Service'),
          dateLabel: BookingAvailabilityService.formatShortDate(dt),
          invoiceId:
              'Invoice #CF-${doc.id.substring(0, doc.id.length >= 4 ? 4 : doc.id.length).toUpperCase()}',
          price: price,
          leftTag: notes.isNotEmpty ? notes : garageName,
          rightTag: garageName,
          garageName: garageName,
          category: isOil
              ? 'Oil Service'
              : (isScan ? 'Diagnostics' : 'Inspection'),
        );
      }).toList();

      list.sort((a, b) => b.id.compareTo(a.id));
      return list;
    });
  }

  Future<void> cancelAppointment(String appointmentId) async {
    await _db
        .collection(FirebaseConstants.colAppointments)
        .doc(appointmentId)
        .update({
      'status': FirebaseConstants.statusCancelled,
      FirebaseConstants.fieldUpdatedAt: FieldValue.serverTimestamp(),
    });
  }

  AppointmentBooking _mapAppointment(String id, Map<String, dynamic> data) {
    final serviceType =
        data['service_type'] as String? ?? FirebaseConstants.serviceOilChange;
    final garageName = data['garage_name'] as String? ?? 'Certified Garage';
    final price = (data['price'] as num?)?.toDouble() ?? 89.0;
    final status = data['status'] as String? ?? 'confirmed';
    final notes = data['notes'] as String? ?? '';
    final dt = _parseDateTime(data['scheduled_at']);
    final timeSlot = data['time_slot'] as String? ??
        (dt != null
            ? BookingAvailabilityService.formatHour24ToSlot(dt.hour, dt.minute)
            : '09:00 AM');
    final dateLabel = dt != null
        ? BookingAvailabilityService.formatShortDate(dt)
        : 'Scheduled';
    final vehicleMap = data['vehicle'] as Map<String, dynamic>?;
    final vehicleName = vehicleMap?['model'] as String? ??
        UserSession.instance.vehicleModel;

    final isOil = serviceType == FirebaseConstants.serviceOilChange;
    final isScan = serviceType == FirebaseConstants.serviceScannerDiagnosis;

    return AppointmentBooking(
      id: id,
      serviceType: serviceType,
      title: isOil
          ? 'Synthetic Oil & Filter Service'
          : (isScan
              ? 'OEM Diagnostic Inspection'
              : 'Authorized Vehicle Service'),
      subtitle: notes.isNotEmpty
          ? '$garageName • $notes'
          : '$garageName • Confirmed Slot',
      vehicleName: vehicleName,
      garageName: garageName,
      garageAddress: data['garage_address'] as String? ?? '',
      garagePhone: data['garage_phone'] as String? ?? '',
      date: dateLabel,
      time: timeSlot,
      scheduledAt: dt,
      price: price,
      status: status[0].toUpperCase() + status.substring(1),
      bookingRef:
          'CF-${id.substring(0, id.length >= 5 ? 5 : id.length).toUpperCase()}',
      bayLabel: isOil ? 'BAY #03' : 'BAY #02',
      bayName: garageName.split(' ').first,
      specialistName: isOil
          ? 'Certified Lubrication Tech'
          : 'OEM Diagnostic Specialist',
      specialistRole: garageName,
    );
  }

  DateTime? _parseDateTime(dynamic raw) {
    if (raw is Timestamp) return raw.toDate();
    if (raw is String) return DateTime.tryParse(raw);
    return null;
  }

  // ---------------------------------------------------------------------------
  // OIL BRANDS & FORMULAS
  // ---------------------------------------------------------------------------
  Stream<List<OilBrandItem>> streamOilBrands() {
    return _db
        .collection(FirebaseConstants.colOilBrands)
        .snapshots()
        .map((snap) {
      return snap.docs.map((doc) {
        final data = doc.data();
        final name = data['name'] as String? ?? 'Oil Brand';
        final tier = data['tier'] as String? ?? '';
        final count = (data['oil_count'] as num?)?.toInt() ?? 0;
        final isOem = tier.toLowerCase().contains('oem') ||
            name.toLowerCase().contains('mobil');
        final words = name.trim().split(RegExp(r'\s+'));
        final shortCode = words.length >= 2
            ? '${words[0][0]}${words[1][0]}'.toUpperCase()
            : name
                .substring(0, name.length >= 3 ? 3 : name.length)
                .toUpperCase();

        return OilBrandItem(
          id: doc.id,
          shortCode: shortCode,
          shortLabel: name.toUpperCase(),
          name: name,
          oilsCountLabel: '$count ${count == 1 ? 'Oil' : 'Oils'}',
          isRecommended: isOem,
          accentColor: isOem ? AppColors.primaryOrange : AppColors.primaryTint,
          logoUrl: data['logo_url'] as String? ?? data['image_url'] as String?,
        );
      }).toList();
    });
  }

  Stream<List<OilFormulaItem>> streamOilFormulas(String brandId) {
    return _db
        .collection(FirebaseConstants.colOilFormulas)
        .where('brand_id', isEqualTo: brandId)
        .snapshots()
        .map((snap) {
      return snap.docs.map((doc) {
        final data = doc.data();
        final title = data['title'] as String? ??
            data['name'] as String? ??
            'Synthetic Oil';
        final viscosity = data['viscosity'] as String? ?? '0W-40';
        final tag = data['category_tag'] as String? ?? 'OEM';
        return OilFormulaItem(
          id: doc.id,
          brandId: data['brand_id'] as String? ?? brandId,
          name: title,
          viscosity: viscosity,
          badge: tag.toUpperCase(),
          isOemRecommended: tag.toUpperCase().contains('OEM'),
          imageUrl: data['image_url'] as String? ?? data['logo_url'] as String?,
        );
      }).toList();
    });
  }

  // ---------------------------------------------------------------------------
  // GARAGES (Oil Change & Scanner)
  // ---------------------------------------------------------------------------
  Stream<List<ClientGarageShop>> streamGarages({
    required List<String> garageTypes,
    double defaultPrice = 0.0,
    String defaultSpecialty = 'CERTIFIED SPECIALIST',
  }) {
    return _db
        .collection(FirebaseConstants.colGarages)
        .where(FirebaseConstants.fieldGarageType, whereIn: garageTypes)
        .snapshots()
        .map((snap) {
      return snap.docs.map((doc) {
        final data = doc.data();
        final name =
            data[FirebaseConstants.fieldGarageName] as String? ?? 'Garage';
        final address = data[FirebaseConstants.fieldAddress] as String? ??
            data[FirebaseConstants.fieldCity] as String? ??
            'Verified Location';
        final landmark = data['landmark'] as String? ??
            data['simple_address'] as String? ??
            '';
        final wilaya = data[FirebaseConstants.fieldWilaya] as String? ??
            data[FirebaseConstants.fieldCity] as String? ??
            address;
        final phone = data[FirebaseConstants.fieldPhoneNumber] as String? ??
            data['phone'] as String? ??
            'Not listed';
        final priceRaw = data[FirebaseConstants.fieldPrice] ??
            data['oil_change_price'] ??
            data['scanner_price'] ??
            data['scanner_diagnostic_rate'];
        final price =
            priceRaw is num ? priceRaw.toDouble() : defaultPrice;
        final ratingRaw = data[FirebaseConstants.fieldRating];
        final rating = ratingRaw is num ? ratingRaw.toDouble() : 4.8;

        return ClientGarageShop(
          id: doc.id,
          name: name,
          address: address,
          landmark: landmark,
          wilaya: wilaya,
          phone: phone,
          price: price,
          rating: rating,
          specialty: defaultSpecialty,
        );
      }).toList();
    });
  }

  // ---------------------------------------------------------------------------
  // FIND PARTS (Categories, Spare Parts, Parts Shops)
  // ---------------------------------------------------------------------------
  Stream<List<PartCategoryItem>> streamPartCategories() {
    return _db
        .collection(FirebaseConstants.colCategories)
        .snapshots()
        .map((snap) {
      return snap.docs.map((doc) {
        final data = doc.data();
        final name = data[FirebaseConstants.fieldCategoryName] as String? ??
            doc.id;
        final desc =
            data[FirebaseConstants.fieldCategoryDescription] as String? ??
                'OEM & Performance Components';
        final iconName =
            data[FirebaseConstants.fieldCategoryIcon] as String? ?? '';
        return PartCategoryItem(
          id: doc.id,
          name: name,
          description: desc,
          icon: _mapCategoryIcon(iconName, name),
        );
      }).toList();
    });
  }

  IconData _mapCategoryIcon(String iconName, String name) {
    final key = '${iconName.toLowerCase()} ${name.toLowerCase()}';
    if (key.contains('brake') || key.contains('disc')) return Icons.album;
    if (key.contains('engine')) return Icons.settings_suggest;
    if (key.contains('suspension') || key.contains('steer')) {
      return Icons.alt_route;
    }
    if (key.contains('exhaust')) return Icons.mode_fan_off_outlined;
    if (key.contains('trans') || key.contains('clutch')) return Icons.build;
    if (key.contains('filter')) return Icons.filter_alt;
    if (key.contains('ignit') || key.contains('elect')) return Icons.bolt;
    if (key.contains('fluid') || key.contains('oil')) return Icons.water_drop;
    return Icons.category_outlined;
  }

  Stream<List<PartItem>> streamPartsForCategory(
    String categoryId,
    String categoryName,
  ) {
    return _db
        .collection(FirebaseConstants.colSpareParts)
        .where(FirebaseConstants.fieldCategoryId, isEqualTo: categoryId)
        .snapshots()
        .map((snap) {
      return snap.docs.map((doc) {
        final data = doc.data();
        final name =
            data[FirebaseConstants.fieldPartName] as String? ?? 'OEM Part';
        final partNum = data[FirebaseConstants.fieldPartNumber] as String? ?? '';
        final position = data[FirebaseConstants.fieldPosition] as String? ??
            data[FirebaseConstants.fieldSpecTag] as String? ??
            'OEM Spec';
        final fitment = data[FirebaseConstants.fieldFitment] as String? ??
            'Verified Vehicle Fitment';
        final price =
            (data[FirebaseConstants.fieldPrice] as num?)?.toDouble() ?? 0.0;
        final imageUrl = data[FirebaseConstants.fieldImageUrl] as String? ?? '';

        return PartItem(
          id: doc.id,
          name: name,
          subtitle: partNum.isNotEmpty ? '$position • $partNum' : position,
          price: price,
          category: data[FirebaseConstants.fieldCategory] as String? ??
              categoryName,
          imageUrl: imageUrl,
          fitmentNote: fitment,
        );
      }).toList();
    });
  }

  Stream<List<ClientGarageShop>> streamPartsShops({double fallbackPrice = 0}) {
    return _db
        .collection(FirebaseConstants.colPartsShops)
        .snapshots()
        .map((snap) {
      return snap.docs.map((doc) {
        final data = doc.data();
        return ClientGarageShop(
          id: doc.id,
          name: data['shop_name'] as String? ??
              data['business_name'] as String? ??
              'Parts Shop',
          address: data['address'] as String? ??
              data['city'] as String? ??
              'Verified Parts Counter',
          landmark: data['landmark'] as String? ??
              data['simple_address'] as String? ??
              '',
          wilaya: data[FirebaseConstants.fieldWilaya] as String? ??
              data['city'] as String? ??
              data['address'] as String? ??
              '',
          phone: data['phone'] as String? ??
              data['phone_number'] as String? ??
              'Not listed',
          price: fallbackPrice,
          rating: (data['rating'] as num?)?.toDouble() ?? 4.8,
          specialty: 'PARTS DEALER',
        );
      }).toList();
    });
  }

  Future<String> reservePartPickup({
    required ClientGarageShop shop,
    required PartItem part,
  }) async {
    final session = UserSession.instance;
    final now = DateTime.now();
    final ref = await _db.collection(FirebaseConstants.colPartHolds).add({
      'client_id': session.userId ?? 'guest',
      'client_name': session.displayName,
      'client_phone': session.phone ?? '',
      'shop_id': shop.id,
      'shop_name': shop.name,
      'part_id': part.id,
      'part_name': part.name,
      'part_number': part.subtitle,
      'quantity': 1,
      'total_amount': shop.price,
      'price': shop.price,
      'status': 'pending',
      'created_at': FieldValue.serverTimestamp(),
      'expires_at': Timestamp.fromDate(now.add(const Duration(days: 7))),
    });
    final pickupCode =
        'PICKUP-${ref.id.substring(0, ref.id.length >= 6 ? 6 : ref.id.length).toUpperCase()}';
    await ref.update({'pickup_code': pickupCode});
    unawaited(PushNotificationService.instance.sendPush(
      targetUserId: shop.id,
      title: 'New Part Pickup Reservation',
      body: '${session.displayName} reserved ${part.name}.',
    ));
    return pickupCode;
  }
}
