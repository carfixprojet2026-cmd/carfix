import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../../../../core/constants/firebase_constants.dart';
import '../../../../core/services/user_session.dart';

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

  void _seedDemoAvailability() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final tomorrow = today.add(const Duration(days: 1));
    final dayPlus2 = today.add(const Duration(days: 2));
    final fullDay = today.add(const Duration(days: 3));
    final dayPlus5 = today.add(const Duration(days: 5));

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

  /// Syncs bookings from Firestore `appointments` for the given garage.
  Future<void> syncFromFirestore({
    required String garageId,
    required String garageName,
  }) async {
    try {
      final snap = await FirebaseFirestore.instance
          .collection(FirebaseConstants.colAppointments)
          .where('garage_id', isEqualTo: garageId)
          .limit(100)
          .get();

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
        _markLocal(garageId, day, {slot});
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

  /// True when every slot is taken OR the garage reached `maxDailyBookings`.
  bool isDayFull(String garageId, DateTime day) {
    final key = _key(garageId, day);
    final count = _dailyCounts[key] ?? 0;
    if (count >= maxDailyBookings) return true;
    final booked = _bookedSlots[key] ?? <String>{};
    return allTimeSlots.every((s) => booked.contains(s));
  }

  int remainingSlots(String garageId, DateTime day) {
    if (isDayFull(garageId, day)) return 0;
    final booked = getBookedSlotsForDay(garageId, day);
    final openByHours =
        allTimeSlots.where((s) => !booked.contains(s)).length;
    final openByCap = maxDailyBookings - (_dailyCounts[_key(garageId, day)] ?? 0);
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

    try {
      final session = UserSession.instance;
      final parsed = parseTimeSlot(timeSlot);
      final scheduledDt = DateTime(
        day.year,
        day.month,
        day.day,
        parsed.hour24,
        parsed.minute,
      );

      await FirebaseFirestore.instance
          .collection(FirebaseConstants.colAppointments)
          .add({
        'client_id': session.userId ?? 'guest_driver',
        'client_name': session.displayName,
        'client_phone': session.phone ?? '+1 (310) 555-0100',
        'garage_id': garageId,
        'garage_name': garageName,
        'service_type': serviceType,
        'scheduled_at': scheduledDt.toIso8601String(),
        'time_slot': timeSlot,
        'price': price,
        'vehicle': {
          'make': session.vehicleModel.split(' ').first,
          'model': session.vehicleModel,
          'year': int.tryParse(session.vehicleYear) ?? 2022,
          'license_plate': session.vehiclePlate,
        },
        'status': FirebaseConstants.statusConfirmed,
        'notes': notes ?? '',
        FirebaseConstants.fieldCreatedAt: FieldValue.serverTimestamp(),
        FirebaseConstants.fieldUpdatedAt: FieldValue.serverTimestamp(),
      });
    } catch (e) {
      debugPrint('Appointment Firestore write note: $e');
    }
  }
}
