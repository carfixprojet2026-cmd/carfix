import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../../../../core/constants/firebase_constants.dart';
import '../../../../core/services/push_notification_service.dart';
import '../../../../core/services/user_session.dart';
import 'models/client_models.dart';

/// Tracks booked time slots and daily capacity per garage, combining
/// live Firestore `appointments` with instant in-memory demo availability.
class BookingAvailabilityService {
  BookingAvailabilityService._internal() {
    _seedDemoAvailability();
  }

  static final BookingAvailabilityService instance =
      BookingAvailabilityService._internal();

  /// Standard operating hours for garages (12-hour display labels).
  static const List<String> allTimeSlots = [
    '08:00 AM',
    '09:00 AM',
    '10:00 AM',
    '11:00 AM',
    '01:00 PM',
    '02:00 PM',
    '03:00 PM',
    '04:00 PM',
    '05:00 PM',
  ];

  /// Maximum bookings allowed per garage per day before the whole day closes.
  static const int maxDailyBookings = 6;

  /// Map of `garageKey|YYYY-MM-DD` -> set of booked time slot strings.
  final Map<String, Set<String>> _bookedSlots = {};

  /// Map of `garageKey|YYYY-MM-DD` -> total booking count (for max capacity checks).
  final Map<String, int> _dailyCounts = {};

  /// Per-garage max daily bookings configured in Firestore `garages/{id}.max_daily_capacity`.
  final Map<String, int> _garageDailyCapacities = {};

  int getMaxDailyCapacity(String garageId) =>
      _garageDailyCapacities[garageId] ?? maxDailyBookings;

  /// Live notifier holding all active bookings sorted closest-first.
  final ValueNotifier<List<AppointmentBooking>> activeBookingsNotifier =
      ValueNotifier<List<AppointmentBooking>>([]);

  void _seedDemoAvailability() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final tomorrow = today.add(const Duration(days: 1));
    final dayPlus2 = today.add(const Duration(days: 2));
    final fullDay = today.add(const Duration(days: 3));
    final dayPlus4 = today.add(const Duration(days: 4));
    final dayPlus5 = today.add(const Duration(days: 5));

    // Seed initial active bookings (sorted closest upcoming first)
    activeBookingsNotifier.value = _sortBookings([
      AppointmentBooking(
        id: 'bk_1',
        serviceType: FirebaseConstants.serviceOilChange,
        title: 'Full Inspection & Synthetic Oil Change',
        subtitle: '150-Point Digital Diagnostic Scan & Mobil 1 Oil Service',
        vehicleName: UserSession.instance.vehicleModel,
        garageName: 'Apex Precision AutoCare',
        garageAddress: '9482 Wilshire Blvd, Beverly Hills, CA',
        garagePhone: '(310) 555-0192',
        date: formatShortDate(tomorrow),
        time: '09:00 AM',
        scheduledAt: DateTime(tomorrow.year, tomorrow.month, tomorrow.day, 9, 0),
        price: 89.00,
        bookingRef: 'CF-8841',
        bayLabel: 'BAY #03',
        bayName: 'Apex Bay',
        specialistName: 'Marcus Vance (Master L1)',
        specialistRole: 'Certified Diagnostic & Inspection Specialist',
      ),
      AppointmentBooking(
        id: 'bk_2',
        serviceType: FirebaseConstants.serviceScannerDiagnosis,
        title: 'OEM PIWIS Computer Diagnostic',
        subtitle: 'Full ECU Telemetry Sweep & Multi-Point Check',
        vehicleName: UserSession.instance.vehicleModel,
        garageName: 'Silverstone Garage',
        garageAddress: '11824 Santa Monica Blvd, West LA, CA',
        garagePhone: '(310) 555-0148',
        date: formatShortDate(dayPlus2),
        time: '11:00 AM',
        scheduledAt: DateTime(dayPlus2.year, dayPlus2.month, dayPlus2.day, 11, 0),
        price: 65.00,
        bookingRef: 'CF-8854',
        bayLabel: 'BAY #01',
        bayName: 'PIWIS Lab',
        specialistName: 'Elena Rostova (Diag L2)',
        specialistRole: 'Porsche Telemetry & ECU Specialist',
      ),
      AppointmentBooking(
        id: 'bk_3',
        serviceType: FirebaseConstants.serviceGeneralCheckup,
        title: 'Ceramic Brake & Suspension Check',
        subtitle: 'Pre-Track Pad Thickness & Alignment Verification',
        vehicleName: UserSession.instance.vehicleModel,
        garageName: 'EuroTech Hub',
        garageAddress: '2410 Olympic Blvd, Santa Monica, CA',
        garagePhone: '(310) 555-0177',
        date: formatShortDate(dayPlus4),
        time: '02:00 PM',
        scheduledAt: DateTime(dayPlus4.year, dayPlus4.month, dayPlus4.day, 14, 0),
        price: 94.00,
        bookingRef: 'CF-8890',
        bayLabel: 'BAY #05',
        bayName: 'EuroTech',
        specialistName: 'Liam Thorne (Chassis Tech)',
        specialistRole: 'Track Alignment & Brake Specialist',
      ),
    ]);

    // Seed sample booked slots across all sample garages so users immediately
    // see grayed-out booked hours and grayed-out full days.
    const garageIds = ['o1', 'o2', 'o3', 'o4', 'g1', 'g2', 'g3', 'g4'];
    for (final gid in garageIds) {
      _markLocal(gid, today, {'09:00 AM', '11:00 AM', '03:00 PM'});
      _markLocal(gid, tomorrow, {'10:00 AM', '02:00 PM', '04:00 PM'});
      _markLocal(gid, dayPlus2, {'08:00 AM', '01:00 PM'});

      // Full day: reached maxDailyBookings (6/6) -> entire day grayed out
      _markLocal(gid, fullDay, {
        '08:00 AM',
        '09:00 AM',
        '10:00 AM',
        '11:00 AM',
        '01:00 PM',
        '02:00 PM',
      });

      // Another full day
      _markLocal(gid, dayPlus5, {
        '09:00 AM',
        '10:00 AM',
        '11:00 AM',
        '02:00 PM',
        '03:00 PM',
        '04:00 PM',
      });
    }
  }

  void _markLocal(String garageId, DateTime day, Set<String> slots) {
    final key = _key(garageId, day);
    final existing = _bookedSlots.putIfAbsent(key, () => <String>{});
    existing.addAll(slots);
    _dailyCounts[key] = existing.length;
  }

  static String dateKey(DateTime day) {
    final y = day.year.toString().padLeft(4, '0');
    final m = day.month.toString().padLeft(2, '0');
    final d = day.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  String _key(String garageId, DateTime day) => '$garageId|${dateKey(day)}';

  /// Formats a DateTime into a concise label like `Sat, Dec 6`.
  static String formatShortDate(DateTime day) {
    const weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec'
    ];
    final wd = weekdays[day.weekday - 1];
    final mo = months[day.month - 1];
    return '$wd, $mo ${day.day}';
  }

  /// Parses `'09:00 AM'` / `'02:00 PM'` into `(hour24, minute)`.
  static ({int hour24, int minute}) parseTimeSlot(String slot) {
    final parts = slot.trim().split(' ');
    final hm = parts[0].split(':');
    var hour = int.tryParse(hm[0]) ?? 9;
    final minute = int.tryParse(hm.length > 1 ? hm[1] : '0') ?? 0;
    final isPm = parts.length > 1 && parts[1].toUpperCase() == 'PM';
    if (isPm && hour != 12) hour += 12;
    if (!isPm && hour == 12) hour = 0;
    return (hour24: hour, minute: minute);
  }

  static String formatHour24ToSlot(int hour24, int minute) {
    final isPm = hour24 >= 12;
    var h12 = hour24 % 12;
    if (h12 == 0) h12 = 12;
    final hStr = h12.toString().padLeft(2, '0');
    final mStr = minute.toString().padLeft(2, '0');
    return '$hStr:$mStr ${isPm ? 'PM' : 'AM'}';
  }

  /// Syncs bookings from Firestore `appointments` and `max_daily_capacity` for the given garage.
  Future<void> syncFromFirestore({
    required String garageId,
    required String garageName,
  }) async {
    try {
      final garageDoc = await FirebaseFirestore.instance
          .collection(FirebaseConstants.colGarages)
          .doc(garageId)
          .get();
      if (garageDoc.exists) {
        final cap = (garageDoc.data()?['max_daily_capacity'] as num?)?.toInt();
        if (cap != null && cap > 0) {
          _garageDailyCapacities[garageId] = cap;
        }
      }

      final snap = await FirebaseFirestore.instance
          .collection(FirebaseConstants.colAppointments)
          .where('garage_id', isEqualTo: garageId)
          .limit(200)
          .get();

      final dayCounts = <String, int>{};
      final daySlots = <String, Set<String>>{};

      for (final doc in snap.docs) {
        final data = doc.data();
        final status = (data['status'] as String? ?? 'pending').toLowerCase();
        if (status == 'cancelled' || status == 'rejected') continue;

        final scheduledRaw = data['scheduled_at'];
        DateTime? dt;
        if (scheduledRaw is Timestamp) {
          dt = scheduledRaw.toDate();
        } else if (scheduledRaw is String) {
          dt = DateTime.tryParse(scheduledRaw);
        }
        if (dt == null) continue;

        final day = DateTime(dt.year, dt.month, dt.day);
        final slot = data['time_slot'] as String? ??
            formatHour24ToSlot(dt.hour, dt.minute);
        final k = _key(garageId, day);
        dayCounts[k] = (dayCounts[k] ?? 0) + 1;
        daySlots.putIfAbsent(k, () => <String>{}).add(slot);
      }

      for (final entry in daySlots.entries) {
        _bookedSlots[entry.key] = entry.value;
      }
      for (final entry in dayCounts.entries) {
        _dailyCounts[entry.key] = entry.value;
      }
    } catch (e) {
      debugPrint('Availability sync note: $e');
    }
  }

  bool isDayPast(DateTime day) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    return day.isBefore(today);
  }

  Set<String> getBookedSlotsForDay(String garageId, DateTime day) {
    return Set.unmodifiable(_bookedSlots[_key(garageId, day)] ?? <String>{});
  }

  bool isSlotBooked(String garageId, DateTime day, String slot) {
    return _bookedSlots[_key(garageId, day)]?.contains(slot) ?? false;
  }

  /// True when every slot is taken OR the garage reached its daily capacity.
  /// Existing bookings above a newly lowered capacity are never affected.
  bool isDayFull(String garageId, DateTime day) {
    final key = _key(garageId, day);
    final count = _dailyCounts[key] ?? 0;
    if (count >= getMaxDailyCapacity(garageId)) return true;
    final booked = _bookedSlots[key] ?? <String>{};
    return allTimeSlots.every((s) => booked.contains(s));
  }

  int remainingSlots(String garageId, DateTime day) {
    if (isDayFull(garageId, day)) return 0;
    final booked = getBookedSlotsForDay(garageId, day);
    final openByHours =
        allTimeSlots.where((s) => !booked.contains(s)).length;
    final openByCap =
        getMaxDailyCapacity(garageId) - (_dailyCounts[_key(garageId, day)] ?? 0);
    if (openByCap <= 0) return 0;
    return openByHours < openByCap ? openByHours : openByCap;
  }

  /// Returns the first open time slot for [day], or null if the day is full.
  String? firstAvailableSlot(String garageId, DateTime day) {
    if (isDayFull(garageId, day)) return null;
    final booked = getBookedSlotsForDay(garageId, day);
    for (final slot in allTimeSlots) {
      if (!booked.contains(slot)) return slot;
    }
    return null;
  }

  /// Finds the nearest upcoming open day (starting from today).
  DateTime firstAvailableDay(String garageId) {
    final now = DateTime.now();
    var cursor = DateTime(now.year, now.month, now.day);
    for (int i = 0; i < 60; i++) {
      if (!isDayFull(garageId, cursor)) return cursor;
      cursor = cursor.add(const Duration(days: 1));
    }
    return cursor;
  }

  List<AppointmentBooking> _sortBookings(List<AppointmentBooking> list) {
    final copy = List<AppointmentBooking>.from(list);
    copy.sort((a, b) {
      final da = a.scheduledAt ?? DateTime(2099);
      final db = b.scheduledAt ?? DateTime(2099);
      return da.compareTo(db);
    });
    return copy;
  }

  void cancelBooking(String bookingId) {
    activeBookingsNotifier.value = activeBookingsNotifier.value
        .where((b) => b.id != bookingId)
        .toList();
  }

  /// Records a confirmed booking locally and in Firestore `appointments`.
  Future<void> recordBooking({
    required String garageId,
    required String garageName,
    required String serviceType,
    required DateTime day,
    required String timeSlot,
    required double price,
    String? notes,
  }) async {
    _markLocal(garageId, day, {timeSlot});

    final session = UserSession.instance;
    final parsed = parseTimeSlot(timeSlot);
    final scheduledDt = DateTime(
      day.year,
      day.month,
      day.day,
      parsed.hour24,
      parsed.minute,
    );

    final isOil = serviceType == FirebaseConstants.serviceOilChange;
    final newBooking = AppointmentBooking(
      id: 'bk_${DateTime.now().millisecondsSinceEpoch}',
      serviceType: serviceType,
      title: isOil
          ? 'Synthetic Oil & Filter Service'
          : 'OEM Diagnostic Inspection',
      subtitle: notes != null && notes.isNotEmpty
          ? '$garageName • $notes'
          : '$garageName • Confirmed Slot',
      vehicleName: session.vehicleModel,
      garageName: garageName,
      garageAddress: '',
      garagePhone: '',
      date: formatShortDate(day),
      time: timeSlot,
      scheduledAt: scheduledDt,
      price: price,
      bookingRef:
          'CF-${DateTime.now().millisecondsSinceEpoch.toString().substring(9)}',
      bayLabel: isOil ? 'BAY #03' : 'BAY #02',
      bayName: garageName.split(' ').first,
      specialistName: isOil
          ? 'Marcus Vance (Master L1)'
          : 'Elena Rostova (Diag L2)',
      specialistRole: isOil
          ? 'Certified Lubrication & Inspection Specialist'
          : 'Certified Diagnostic & Telemetry Specialist',
    );

    activeBookingsNotifier.value =
        _sortBookings([...activeBookingsNotifier.value, newBooking]);

    try {

      await FirebaseFirestore.instance
          .collection(FirebaseConstants.colAppointments)
          .add({
        'client_id': session.userId ?? 'guest_driver',
        'client_name': session.displayName,
        'customer_name': session.displayName,
        'client_phone': session.phone ?? '',
        'customer_phone': session.phone ?? '',
        'garage_id': garageId,
        'garage_name': garageName,
        'service_type': serviceType,
        'service_detail': notes != null && notes.isNotEmpty
            ? notes
            : (isOil
                ? 'Synthetic Oil & Filter Service'
                : 'OEM Diagnostic Inspection'),
        'scheduled_at': scheduledDt.toIso8601String(),
        'scheduled_date': scheduledDt.toIso8601String(),
        'scheduled_day_label': formatShortDate(day),
        'scheduled_time': timeSlot,
        'time_slot': timeSlot,
        'price': price,
        'vehicle_name': session.vehicleModel,
        'vehicle': {
          'make': session.vehicleModel.split(' ').first,
          'model': session.vehicleModel,
          'year': int.tryParse(session.vehicleYear) ?? 2022,
          'license_plate': session.vehiclePlate,
        },
        'status': FirebaseConstants.statusPending,
        'notes': notes ?? '',
        FirebaseConstants.fieldCreatedAt: FieldValue.serverTimestamp(),
        FirebaseConstants.fieldUpdatedAt: FieldValue.serverTimestamp(),
      });
      unawaited(PushNotificationService.instance.sendPush(
        targetUserId: garageId,
        title: 'New Service Booking',
        body:
            '${session.displayName} booked ${formatShortDate(day)} at $timeSlot.',
      ));
    } catch (e) {
      debugPrint('Appointment Firestore write note: $e');
    }
  }
}
