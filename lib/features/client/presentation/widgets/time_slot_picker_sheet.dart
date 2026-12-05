import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../data/booking_availability_service.dart';

class TimeSlotPickerSheet extends StatefulWidget {
  final String garageId;
  final String garageName;
  final DateTime initialDate;
  final String selectedTime;
  final ValueChanged<String> onTimeSelected;
  final ValueChanged<String>? onDateSelected;
  final void Function(DateTime date, String time)? onConfirmed;

  const TimeSlotPickerSheet({
    super.key,
    required this.garageId,
    required this.garageName,
    required this.initialDate,
    required this.selectedTime,
    required this.onTimeSelected,
    this.onDateSelected,
    this.onConfirmed,
  });

  static Future<void> show({
    required BuildContext context,
    String garageId = 'o1',
    String garageName = 'Certified Garage',
    DateTime? initialDate,
    required String selectedTime,
    String? selectedDate,
    required ValueChanged<String> onTimeSelected,
    ValueChanged<String>? onDateSelected,
    void Function(DateTime date, String time)? onConfirmed,
  }) {
    final startDay = initialDate ??
        BookingAvailabilityService.instance.firstAvailableDay(garageId);

    return showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => TimeSlotPickerSheet(
        garageId: garageId,
        garageName: garageName,
        initialDate: startDay,
        selectedTime: selectedTime,
        onTimeSelected: onTimeSelected,
        onDateSelected: onDateSelected,
        onConfirmed: onConfirmed,
      ),
    );
  }

  @override
  State<TimeSlotPickerSheet> createState() => _TimeSlotPickerSheetState();
}

class _TimeSlotPickerSheetState extends State<TimeSlotPickerSheet> {
  final _availability = BookingAvailabilityService.instance;

  late DateTime _displayedMonth;
  late DateTime _currentDay;
  late String _currentTime;
  bool _isSyncing = true;

  @override
  void initState() {
    super.initState();
    _currentDay = DateTime(
      widget.initialDate.year,
      widget.initialDate.month,
      widget.initialDate.day,
    );
    _displayedMonth = DateTime(_currentDay.year, _currentDay.month, 1);

    // Ensure initial selected time is valid for the day
    if (_availability.isSlotBooked(widget.garageId, _currentDay, widget.selectedTime)) {
      _currentTime =
          _availability.firstAvailableSlot(widget.garageId, _currentDay) ??
              BookingAvailabilityService.allTimeSlots.first;
    } else {
      _currentTime = widget.selectedTime;
    }

    _syncRemoteBookings();
  }

  Future<void> _syncRemoteBookings() async {
    await _availability.syncFromFirestore(
      garageId: widget.garageId,
      garageName: widget.garageName,
    );
    if (!mounted) return;
    setState(() {
      _isSyncing = false;
      if (_availability.isDayFull(widget.garageId, _currentDay)) {
        _currentDay = _availability.firstAvailableDay(widget.garageId);
        _displayedMonth = DateTime(_currentDay.year, _currentDay.month, 1);
      }
      if (_availability.isSlotBooked(widget.garageId, _currentDay, _currentTime)) {
        _currentTime =
            _availability.firstAvailableSlot(widget.garageId, _currentDay) ??
                BookingAvailabilityService.allTimeSlots.first;
      }
    });
  }

  void _changeMonth(int delta) {
    final next = DateTime(_displayedMonth.year, _displayedMonth.month + delta, 1);
    final now = DateTime.now();
    final currentMonth = DateTime(now.year, now.month, 1);
    if (next.isBefore(currentMonth)) return;
    setState(() => _displayedMonth = next);
  }

  void _selectDay(DateTime day) {
    if (_availability.isDayPast(day) || _availability.isDayFull(widget.garageId, day)) {
      return;
    }
    setState(() {
      _currentDay = day;
      if (_availability.isSlotBooked(widget.garageId, _currentDay, _currentTime)) {
        _currentTime =
            _availability.firstAvailableSlot(widget.garageId, _currentDay) ??
                _currentTime;
      }
    });
  }

  String _monthTitle(DateTime month) {
    const months = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December'
    ];
    return '${months[month.month - 1]} ${month.year}';
  }

  @override
  Widget build(BuildContext context) {
    final maxH = MediaQuery.of(context).size.height * 0.88;
    final bookedSlots = _availability.getBookedSlotsForDay(widget.garageId, _currentDay);
    final remaining = _availability.remainingSlots(widget.garageId, _currentDay);
    final parsedTime = BookingAvailabilityService.parseTimeSlot(_currentTime);
    final canConfirm =
        !_availability.isDayFull(widget.garageId, _currentDay) &&
            !bookedSlots.contains(_currentTime);

    return Container(
      constraints: BoxConstraints(maxHeight: maxH),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainer,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
        border: Border.all(color: AppColors.borderSlate.withValues(alpha: 0.6)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.7),
            blurRadius: 30,
            offset: const Offset(0, -5),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Drag Handle & Header
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 12, 8),
              child: Column(
                children: [
                  Container(
                    width: 38,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.textMuted.withValues(alpha: 0.35),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const Text(
                                  'TELEMETRY SCHEDULE',
                                  style: TextStyle(
                                    color: AppColors.primaryOrange,
                                    fontSize: 10,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 1.0,
                                  ),
                                ),
                                if (_isSyncing) ...[
                                  const SizedBox(width: 8),
                                  const SizedBox(
                                    width: 10,
                                    height: 10,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 1.5,
                                      color: AppColors.primaryOrange,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                            const SizedBox(height: 2),
                            const Text(
                              'Select Date & Time',
                              style: TextStyle(
                                color: AppColors.onSurface,
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close,
                            color: AppColors.textMuted, size: 20),
                        onPressed: () => Navigator.pop(context),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // Scrollable Calendar + Clock
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // -------------------------------------------------------
                    // 1. INTERACTIVE CALENDAR
                    // -------------------------------------------------------
                    _buildCalendarCard(),
                    const SizedBox(height: 16),

                    // -------------------------------------------------------
                    // 2. ANALOG CLOCK + BOOKABLE HOURS
                    // -------------------------------------------------------
                    _buildClockAndTimeSection(
                      parsedTime: parsedTime,
                      bookedSlots: bookedSlots,
                      remaining: remaining,
                    ),
                    const SizedBox(height: 18),
                  ],
                ),
              ),
            ),

            // Confirm Button Footer
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 6, 20, 18),
              child: SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryOrange,
                    disabledBackgroundColor: AppColors.surfaceContainerHigh,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    elevation: 4,
                    shadowColor: AppColors.primaryOrange.withValues(alpha: 0.45),
                  ),
                  onPressed: canConfirm
                      ? () {
                          final formattedDate =
                              BookingAvailabilityService.formatShortDate(
                                  _currentDay);
                          widget.onDateSelected?.call(formattedDate);
                          widget.onTimeSelected(_currentTime);
                          widget.onConfirmed?.call(_currentDay, _currentTime);
                          Navigator.pop(context);
                        }
                      : null,
                  child: Text(
                    canConfirm
                        ? 'CONFIRM ${BookingAvailabilityService.formatShortDate(_currentDay).toUpperCase()} • $_currentTime'
                        : 'SELECT AN AVAILABLE SLOT',
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.7,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // CALENDAR WIDGET
  // ---------------------------------------------------------------------------
  Widget _buildCalendarCard() {
    final daysInMonth =
        DateUtils.getDaysInMonth(_displayedMonth.year, _displayedMonth.month);
    final firstWeekdayOffset = _displayedMonth.weekday - 1; // 0 = Mon .. 6 = Sun
    final totalCells = firstWeekdayOffset + daysInMonth;
    final rows = (totalCells / 7).ceil();

    final now = DateTime.now();
    final canGoPrev = DateTime(_displayedMonth.year, _displayedMonth.month, 1)
        .isAfter(DateTime(now.year, now.month, 1));

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: AppColors.borderSlate.withValues(alpha: 0.5),
        ),
      ),
      child: Column(
        children: [
          // Month Navigation Row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  const Icon(Icons.calendar_month,
                      color: AppColors.primaryOrange, size: 17),
                  const SizedBox(width: 8),
                  Text(
                    _monthTitle(_displayedMonth),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 14.5,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              Row(
                children: [
                  _monthNavButton(
                    icon: Icons.chevron_left,
                    enabled: canGoPrev,
                    onTap: () => _changeMonth(-1),
                  ),
                  const SizedBox(width: 6),
                  _monthNavButton(
                    icon: Icons.chevron_right,
                    enabled: true,
                    onTap: () => _changeMonth(1),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Weekday Headers
          Row(
            children: const ['MO', 'TU', 'WE', 'TH', 'FR', 'SA', 'SU']
                .map(
                  (d) => Expanded(
                    child: Center(
                      child: Text(
                        d,
                        style: TextStyle(
                          color: AppColors.textMuted,
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.6,
                        ),
                      ),
                    ),
                  ),
                )
                .toList(),
          ),
          const SizedBox(height: 8),

          // Calendar Grid
          Column(
            children: List.generate(rows, (row) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(
                  children: List.generate(7, (col) {
                    final cellIndex = row * 7 + col;
                    final dayNum = cellIndex - firstWeekdayOffset + 1;
                    if (dayNum < 1 || dayNum > daysInMonth) {
                      return const Expanded(child: SizedBox(height: 38));
                    }

                    final day = DateTime(
                      _displayedMonth.year,
                      _displayedMonth.month,
                      dayNum,
                    );
                    final isPast = _availability.isDayPast(day);
                    final isFull =
                        !isPast && _availability.isDayFull(widget.garageId, day);
                    final isSelected = day.year == _currentDay.year &&
                        day.month == _currentDay.month &&
                        day.day == _currentDay.day;
                    final isDisabled = isPast || isFull;
                    final hasSomeBooked = !isDisabled &&
                        _availability
                            .getBookedSlotsForDay(widget.garageId, day)
                            .isNotEmpty;

                    return Expanded(
                      child: GestureDetector(
                        onTap: isDisabled ? null : () => _selectDay(day),
                        child: Container(
                          height: 38,
                          margin: const EdgeInsets.symmetric(horizontal: 2),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? AppColors.primaryOrange
                                : isFull
                                    ? AppColors.surfaceContainerHigh
                                        .withValues(alpha: 0.45)
                                    : isPast
                                        ? Colors.transparent
                                        : AppColors.surfaceContainer,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: isSelected
                                  ? AppColors.primaryOrange
                                  : isFull
                                      ? AppColors.borderSlate
                                          .withValues(alpha: 0.25)
                                      : AppColors.borderSlate
                                          .withValues(alpha: isPast ? 0.15 : 0.45),
                            ),
                            boxShadow: isSelected
                                ? [
                                    BoxShadow(
                                      color: AppColors.primaryOrange
                                          .withValues(alpha: 0.4),
                                      blurRadius: 8,
                                    ),
                                  ]
                                : null,
                          ),
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              Text(
                                '$dayNum',
                                style: TextStyle(
                                  color: isSelected
                                      ? Colors.white
                                      : isDisabled
                                          ? AppColors.textMuted
                                              .withValues(alpha: 0.35)
                                          : Colors.white,
                                  fontSize: 12.5,
                                  fontWeight: isSelected
                                      ? FontWeight.w800
                                      : FontWeight.w600,
                                  decoration: isFull
                                      ? TextDecoration.lineThrough
                                      : null,
                                  decorationColor:
                                      AppColors.textMuted.withValues(alpha: 0.5),
                                ),
                              ),
                              if (isFull)
                                Positioned(
                                  bottom: 2,
                                  child: Text(
                                    'FULL',
                                    style: TextStyle(
                                      color: AppColors.textMuted
                                          .withValues(alpha: 0.55),
                                      fontSize: 6.5,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 0.4,
                                    ),
                                  ),
                                )
                              else if (hasSomeBooked && !isSelected)
                                Positioned(
                                  bottom: 4,
                                  child: Container(
                                    width: 4,
                                    height: 4,
                                    decoration: const BoxDecoration(
                                      color: AppColors.primaryOrange,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }),
                ),
              );
            }),
          ),

          const SizedBox(height: 6),
          // Calendar Legend
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _legendDot(AppColors.primaryOrange, 'Selected'),
              const SizedBox(width: 14),
              _legendDot(AppColors.surfaceContainer, 'Open',
                  borderColor: AppColors.borderSlate),
              const SizedBox(width: 14),
              _legendDot(
                AppColors.surfaceContainerHigh.withValues(alpha: 0.45),
                'Full / Maxed',
                isStrikethrough: true,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _monthNavButton({
    required IconData icon,
    required bool enabled,
    required VoidCallback onTap,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(6),
      onTap: enabled ? onTap : null,
      child: Container(
        width: 28,
        height: 28,
        decoration: BoxDecoration(
          color: AppColors.surfaceContainer,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(
            color: AppColors.borderSlate.withValues(alpha: enabled ? 0.5 : 0.2),
          ),
        ),
        child: Icon(
          icon,
          size: 18,
          color: enabled
              ? Colors.white
              : AppColors.textMuted.withValues(alpha: 0.3),
        ),
      ),
    );
  }

  Widget _legendDot(
    Color color,
    String label, {
    Color? borderColor,
    bool isStrikethrough = false,
  }) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(3),
            border: borderColor != null
                ? Border.all(color: borderColor.withValues(alpha: 0.6))
                : null,
          ),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: TextStyle(
            color: AppColors.textMuted,
            fontSize: 10,
            decoration: isStrikethrough ? TextDecoration.lineThrough : null,
          ),
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // CLOCK DIAL + HOUR SLOTS
  // ---------------------------------------------------------------------------
  Widget _buildClockAndTimeSection({
    required ({int hour24, int minute}) parsedTime,
    required Set<String> bookedSlots,
    required int remaining,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: AppColors.borderSlate.withValues(alpha: 0.5),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: const [
                  Icon(Icons.schedule, color: AppColors.primaryOrange, size: 17),
                  SizedBox(width: 8),
                  Text(
                    'SELECT CHECK-IN TIME',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.7,
                    ),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.primaryOrange.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '$remaining open',
                  style: const TextStyle(
                    color: AppColors.primaryOrange,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Analog Clock Dial + Selected Time Readout
          Row(
            children: [
              SizedBox(
                width: 116,
                height: 116,
                child: CustomPaint(
                  painter: _TelemetryClockPainter(
                    hour24: parsedTime.hour24,
                    minute: parsedTime.minute,
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'SELECTED SLOT',
                      style: TextStyle(
                        color: AppColors.textMuted,
                        fontSize: 9.5,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.8,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _currentTime,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -0.4,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      BookingAvailabilityService.formatShortDate(_currentDay),
                      style: const TextStyle(
                        color: AppColors.primaryTint,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Grayed hours are already booked',
                      style: TextStyle(
                        color: AppColors.textMuted.withValues(alpha: 0.8),
                        fontSize: 10,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Hourly Slots Grid (Booked Hours Grayed Out)
          GridView.count(
            crossAxisCount: 3,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisSpacing: 8,
            mainAxisSpacing: 8,
            childAspectRatio: 2.35,
            children: BookingAvailabilityService.allTimeSlots.map((slot) {
              final isBooked = bookedSlots.contains(slot);
              final isSelected = !isBooked && slot == _currentTime;

              return InkWell(
                borderRadius: BorderRadius.circular(8),
                onTap: isBooked
                    ? null
                    : () => setState(() => _currentTime = slot),
                child: Container(
                  decoration: BoxDecoration(
                    color: isSelected
                        ? AppColors.primaryOrange
                        : isBooked
                            ? AppColors.surfaceContainerLowest
                                .withValues(alpha: 0.7)
                            : AppColors.surfaceContainerHigh,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: isSelected
                          ? AppColors.primaryOrange
                          : isBooked
                              ? AppColors.borderSlate.withValues(alpha: 0.2)
                              : AppColors.borderSlate.withValues(alpha: 0.45),
                    ),
                    boxShadow: isSelected
                        ? [
                            BoxShadow(
                              color: AppColors.primaryOrange.withValues(alpha: 0.35),
                              blurRadius: 8,
                            ),
                          ]
                        : null,
                  ),
                  alignment: Alignment.center,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        slot,
                        style: TextStyle(
                          color: isSelected
                              ? Colors.white
                              : isBooked
                                  ? AppColors.textMuted.withValues(alpha: 0.4)
                                  : AppColors.onSurface,
                          fontSize: 11.5,
                          fontWeight:
                              isSelected ? FontWeight.w800 : FontWeight.w600,
                          decoration:
                              isBooked ? TextDecoration.lineThrough : null,
                          decorationColor:
                              AppColors.textMuted.withValues(alpha: 0.5),
                        ),
                      ),
                      if (isBooked)
                        Text(
                          'BOOKED',
                          style: TextStyle(
                            color: AppColors.textMuted.withValues(alpha: 0.45),
                            fontSize: 7.5,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.5,
                          ),
                        ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}

class _TelemetryClockPainter extends CustomPainter {
  final int hour24;
  final int minute;

  const _TelemetryClockPainter({
    required this.hour24,
    required this.minute,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 4;

    // Outer dial background
    final bgPaint = Paint()
      ..color = AppColors.surfaceContainerLowest
      ..style = PaintingStyle.fill;
    canvas.drawCircle(center, radius, bgPaint);

    // Outer orange-tinted bezel
    final ringPaint = Paint()
      ..color = AppColors.borderSlate
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;
    canvas.drawCircle(center, radius, ringPaint);

    // 12 hour tick marks
    for (int i = 0; i < 12; i++) {
      final angle = (i * 30 - 90) * math.pi / 180;
      final isMajor = i % 3 == 0;
      final p1 = Offset(
        center.dx + (radius - (isMajor ? 10 : 6)) * math.cos(angle),
        center.dy + (radius - (isMajor ? 10 : 6)) * math.sin(angle),
      );
      final p2 = Offset(
        center.dx + (radius - 2) * math.cos(angle),
        center.dy + (radius - 2) * math.sin(angle),
      );
      final tickPaint = Paint()
        ..color = isMajor ? AppColors.primaryOrange : Colors.white30
        ..strokeWidth = isMajor ? 2.0 : 1.2
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(p1, p2, tickPaint);
    }

    // Hour hand (electric orange)
    final hour12 = (hour24 % 12) + (minute / 60.0);
    final hourAngle = (hour12 * 30 - 90) * math.pi / 180;
    final hourHandEnd = Offset(
      center.dx + (radius * 0.54) * math.cos(hourAngle),
      center.dy + (radius * 0.54) * math.sin(hourAngle),
    );
    final hourPaint = Paint()
      ..color = AppColors.primaryOrange
      ..strokeWidth = 3.2
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(center, hourHandEnd, hourPaint);

    // Minute hand
    final minAngle = (minute * 6 - 90) * math.pi / 180;
    final minHandEnd = Offset(
      center.dx + (radius * 0.74) * math.cos(minAngle),
      center.dy + (radius * 0.74) * math.sin(minAngle),
    );
    final minPaint = Paint()
      ..color = Colors.white70
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(center, minHandEnd, minPaint);

    // Center hub
    canvas.drawCircle(center, 4.5, Paint()..color = AppColors.primaryOrange);
    canvas.drawCircle(center, 2.0, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(covariant _TelemetryClockPainter oldDelegate) =>
      oldDelegate.hour24 != hour24 || oldDelegate.minute != minute;
}
