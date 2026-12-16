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
          vehicleName: (data['vehicle_name'] as String?) ?? '',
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

  Future<String> _resolveWilayaFallback(
      String docId, Map<String, dynamic> data) async {
    final direct = data[FirebaseConstants.fieldWilaya] as String?;
    if (direct != null && direct.trim().isNotEmpty) return direct.trim();
    try {
      final userDoc =
          await _db.collection(FirebaseConstants.colUsers).doc(docId).get();
      final userWilaya = userDoc.data()?[FirebaseConstants.fieldWilaya] as String?;
      if (userWilaya != null && userWilaya.trim().isNotEmpty) {
        return userWilaya.trim();
      }
    } catch (_) {}
    return data[FirebaseConstants.fieldCity] as String? ??
        data[FirebaseConstants.fieldAddress] as String? ??
        '';
  }

  static const List<String> _algerianDayOrder = [
    'sat',
    'sun',
    'mon',
    'tue',
    'wed',
    'thu',
    'fri',
  ];

  bool _isCurrentlyOpen(Map<String, dynamic> data, [DateTime? nowOverride]) {
    if (data['is_online'] == false) return false;

    final raw = (data['operating_hours'] as String? ??
            data[FirebaseConstants.fieldOpeningHours] as String? ??
            '')
        .trim();
    if (raw.isEmpty) return true;

    final now = nowOverride ?? DateTime.now();

    // Check day range e.g. "Sat - Thu"
    final dayMatches = RegExp(
      r'\b(Sat|Sun|Mon|Tue|Wed|Thu|Fri)\b',
      caseSensitive: false,
    ).allMatches(raw).toList();
    if (dayMatches.length >= 2) {
      final fromIdx =
          _algerianDayOrder.indexOf(dayMatches[0].group(1)!.toLowerCase());
      final toIdx =
          _algerianDayOrder.indexOf(dayMatches[1].group(1)!.toLowerCase());
      // DateTime.weekday: Mon=1..Fri=5, Sat=6, Sun=7 -> map to 0=Sat..6=Fri
      final currentIdx = (now.weekday + 1) % 7;
      if (fromIdx != -1 && toIdx != -1) {
        final inDayRange = fromIdx <= toIdx
            ? (currentIdx >= fromIdx && currentIdx <= toIdx)
            : (currentIdx >= fromIdx || currentIdx <= toIdx);
        if (!inDayRange) return false;
      }
    }

    // Check time range e.g. "8:00 AM - 6:00 PM"
    final timeMatches = RegExp(
      r'(\d{1,2}):(\d{2})\s*(AM|PM)',
      caseSensitive: false,
    ).allMatches(raw).toList();
    if (timeMatches.length >= 2) {
      int toMinutes(RegExpMatch m) {
        var h = int.tryParse(m.group(1) ?? '8') ?? 8;
        final min = int.tryParse(m.group(2) ?? '0') ?? 0;
        final ampm = (m.group(3) ?? 'AM').toUpperCase();
        if (ampm == 'PM' && h != 12) h += 12;
        if (ampm == 'AM' && h == 12) h = 0;
        return (h.clamp(0, 23) * 60) + min.clamp(0, 59);
      }

      final startMins = toMinutes(timeMatches[0]);
      final endMins = toMinutes(timeMatches[1]);
      final nowMins = now.hour * 60 + now.minute;
      final inTimeRange = startMins <= endMins
          ? (nowMins >= startMins && nowMins < endMins)
          : (nowMins >= startMins || nowMins < endMins);
      if (!inTimeRange) return false;
    }

    return true;
  }

  // ---------------------------------------------------------------------------
  // GARAGES (Oil Change & Scanner)
  // ---------------------------------------------------------------------------
  Stream<List<ClientGarageShop>> streamGaragesForOil({
    required String oilId,
    required String oilName,
    List<String> garageTypes = const ['oil_change', 'oil_and_scanner', 'both'],
    double defaultPrice = 0.0,
    String defaultSpecialty = 'CERTIFIED OIL SPECIALIST',
  }) {
    final normalizedOilName = oilName.trim().toLowerCase();
    return _db
        .collection(FirebaseConstants.colGarages)
        .where(FirebaseConstants.fieldGarageType, whereIn: garageTypes)
        .snapshots()
        .asyncMap((snap) async {
      final results = <ClientGarageShop>[];
      for (final doc in snap.docs) {
        final data = doc.data();
        if (!_isCurrentlyOpen(data)) continue;

        final oilsSnap = await doc.reference.collection('oils').get();
        Map<String, dynamic>? matchedOil;
        for (final oilDoc in oilsSnap.docs) {
          final oData = oilDoc.data();
          final isEnabled = oData['is_enabled'] as bool? ?? true;
          if (!isEnabled) continue;

          final oTitle = (oData['title'] as String? ?? '').trim().toLowerCase();
          if (oilDoc.id == oilId ||
              (normalizedOilName.isNotEmpty && oTitle == normalizedOilName)) {
            matchedOil = oData;
            break;
          }
        }
        if (matchedOil == null) continue;

        final name =
            data[FirebaseConstants.fieldGarageName] as String? ?? 'Garage';
        final address = data[FirebaseConstants.fieldAddress] as String? ??
            data[FirebaseConstants.fieldCity] as String? ??
            'Verified Location';
        final landmark = data['landmark'] as String? ??
            data['simple_address'] as String? ??
            '';
        final wilaya = await _resolveWilayaFallback(doc.id, data);
        final phone = data[FirebaseConstants.fieldPhoneNumber] as String? ??
            data['phone'] as String? ??
            'Not listed';
        final oilPriceRaw = matchedOil['price'];
        final priceRaw = oilPriceRaw ??
            data[FirebaseConstants.fieldPrice] ??
            data['oil_change_price'];
        final price = priceRaw is num ? priceRaw.toDouble() : defaultPrice;
        final ratingRaw = data[FirebaseConstants.fieldRating];
        final rating = ratingRaw is num ? ratingRaw.toDouble() : 4.8;

        results.add(ClientGarageShop(
          id: doc.id,
          name: name,
          address: address,
          landmark: landmark,
          wilaya: wilaya,
          phone: phone,
          price: price,
          rating: rating,
          specialty: defaultSpecialty,
        ));
      }
      return results;
    });
  }

  Stream<List<ClientGarageShop>> streamGarages({
    required List<String> garageTypes,
    double defaultPrice = 0.0,
    String defaultSpecialty = 'CERTIFIED SPECIALIST',
  }) {
    return _db
        .collection(FirebaseConstants.colGarages)
        .where(FirebaseConstants.fieldGarageType, whereIn: garageTypes)
        .snapshots()
        .asyncMap((snap) async {
      final results = <ClientGarageShop>[];
      for (final doc in snap.docs) {
        final data = doc.data();
        if (!_isCurrentlyOpen(data)) continue;
        final name =
            data[FirebaseConstants.fieldGarageName] as String? ?? 'Garage';
        final address = data[FirebaseConstants.fieldAddress] as String? ??
            data[FirebaseConstants.fieldCity] as String? ??
            'Verified Location';
        final landmark = data['landmark'] as String? ??
            data['simple_address'] as String? ??
            '';
        final wilaya = await _resolveWilayaFallback(doc.id, data);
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

        results.add(ClientGarageShop(
          id: doc.id,
          name: name,
          address: address,
          landmark: landmark,
          wilaya: wilaya,
          phone: phone,
          price: price,
          rating: rating,
          specialty: defaultSpecialty,
        ));
      }
      return results;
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

  Stream<List<ClientGarageShop>> streamPartsShopsForPart({
    required String partId,
    double fallbackPrice = 0,
  }) {
    return _db
        .collection(FirebaseConstants.colShopInventory)
        .where('master_part_id', isEqualTo: partId)
        .snapshots()
        .asyncMap((invSnap) async {
      final results = <ClientGarageShop>[];
      final seenShopIds = <String>{};

      for (final invDoc in invSnap.docs) {
        final invData = invDoc.data();
        final isInStock = invData['is_in_stock'] as bool? ?? true;
        if (!isInStock) continue;

        final shopId = invData['shop_id'] as String? ?? '';
        if (shopId.isEmpty || !seenShopIds.add(shopId)) continue;

        final shopDoc = await _db
            .collection(FirebaseConstants.colPartsShops)
            .doc(shopId)
            .get();
        if (!shopDoc.exists) continue;
        final data = shopDoc.data() ?? {};
        if (!_isCurrentlyOpen(data)) continue;

        final retailRaw = invData['retail_price'] ?? invData['price'];
        final price = retailRaw is num ? retailRaw.toDouble() : fallbackPrice;

        final wilaya = await _resolveWilayaFallback(shopDoc.id, data);
        results.add(ClientGarageShop(
          id: shopDoc.id,
          name: data['shop_name'] as String? ??
              data['business_name'] as String? ??
              'Parts Shop',
          address: data['address'] as String? ??
              data['city'] as String? ??
              'Verified Parts Counter',
          landmark: data['landmark'] as String? ??
              data['simple_address'] as String? ??
              '',
          wilaya: wilaya,
          phone: data['phone'] as String? ??
              data['phone_number'] as String? ??
              'Not listed',
          price: price,
          rating: (data['rating'] as num?)?.toDouble() ?? 4.8,
          specialty: 'PARTS DEALER',
        ));
      }
      return results;
    });
  }

  Stream<List<ClientGarageShop>> streamPartsShops({double fallbackPrice = 0}) {
    return _db
        .collection(FirebaseConstants.colPartsShops)
        .snapshots()
        .asyncMap((snap) async {
      final results = <ClientGarageShop>[];
      for (final doc in snap.docs) {
        final data = doc.data();
        if (!_isCurrentlyOpen(data)) continue;
        final wilaya = await _resolveWilayaFallback(doc.id, data);
        results.add(ClientGarageShop(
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
          wilaya: wilaya,
          phone: data['phone'] as String? ??
              data['phone_number'] as String? ??
              'Not listed',
          price: fallbackPrice,
          rating: (data['rating'] as num?)?.toDouble() ?? 4.8,
          specialty: 'PARTS DEALER',
        ));
      }
      return results;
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

  Stream<List<PartOrderItem>> streamClientPartOrders(String? clientId) {
    if (clientId == null || clientId.isEmpty) {
      return Stream.value(const []);
    }
    return _db
        .collection(FirebaseConstants.colPartHolds)
        .where('client_id', isEqualTo: clientId)
        .snapshots()
        .map((snap) {
      final list = snap.docs.map((doc) {
        final data = doc.data();
        final createdAt = _parseDateTime(data['created_at']);
        return PartOrderItem(
          id: doc.id,
          shopId: data['shop_id'] as String? ?? '',
          shopName: data['shop_name'] as String? ?? 'Parts Shop',
          partName: data['part_name'] as String? ?? 'Spare Part',
          partNumber: data['part_number'] as String? ?? '',
          pickupCode: data['pickup_code'] as String? ?? '',
          price: (data['total_amount'] as num?)?.toDouble() ??
              (data['price'] as num?)?.toDouble() ??
              0.0,
          status: (data['status'] as String? ?? 'pending').toLowerCase(),
          createdAt: createdAt,
        );
      }).toList();
      list.sort((a, b) {
        final da = a.createdAt ?? DateTime(2000);
        final db = b.createdAt ?? DateTime(2000);
        return db.compareTo(da);
      });
      return list;
    });
  }
}
