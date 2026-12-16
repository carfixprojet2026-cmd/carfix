import 'package:flutter/material.dart';
import 'package:carfix/core/constants/app_colors.dart';
import 'package:carfix/core/utils/phone_launcher.dart';
import 'package:carfix/features/garages/data/models/garage_models.dart';
import 'package:carfix/features/garages/data/services/garage_service.dart';

class GarageScheduleScreen extends StatefulWidget {
  final bool isScannerMode;

  const GarageScheduleScreen({
    super.key,
    this.isScannerMode = false,
  });

  @override
  State<GarageScheduleScreen> createState() => _GarageScheduleScreenState();
}

class _GarageScheduleScreenState extends State<GarageScheduleScreen> {
  // 'all' | 'upcoming' | 'completed'
  String _filter = 'all';
  DateTime? _selectedDate;
  final Map<String, TextEditingController> _scanNotesControllers = {};
  final Set<String> _notesErrors = {}; // appointment ids with a missing summary

  static const List<String> _months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];

  @override
  void dispose() {
    for (final ctrl in _scanNotesControllers.values) {
      ctrl.dispose();
    }
    super.dispose();
  }

  TextEditingController _notesControllerFor(String id) {
    return _scanNotesControllers.putIfAbsent(id, () => TextEditingController());
  }

 String _formatHeaderDate(DateTime? date) {
  final now = DateTime.now();
  final todayStart = DateTime(now.year, now.month, now.day);
  final yesterdayStart = DateTime(now.year, now.month, now.day - 1);
  final tomorrowStart = DateTime(now.year, now.month, now.day + 1);

  final target = date == null ? todayStart : date.toLocal();
  final targetDay = DateTime(target.year, target.month, target.day);

  final monthName = _months[target.month - 1];
  final monthDay = '$monthName ${target.day}';

  if (targetDay == todayStart) {
    return 'Today, $monthDay';
  }
  if (targetDay == yesterdayStart) {
    return 'Yesterday, $monthDay';
  }
  if (targetDay == tomorrowStart) {
    return 'Tomorrow, $monthDay';
  }
  return '$monthDay, ${target.year}';
}

  bool _matchesSelectedDate(GarageAppointmentModel apt) {
    if (_selectedDate == null) return true;
    final d = apt.scheduledDate ?? DateTime.now();
    return d.year == _selectedDate!.year &&
        d.month == _selectedDate!.month &&
        d.day == _selectedDate!.day;
  }

  @override
  Widget build(BuildContext context) {
    final service = GarageService.instance;
    return AnimatedBuilder(
      animation: service,
      builder: (context, _) {
        final upcoming = service.upcomingQueue.where(_matchesSelectedDate).toList();
        final completed = service.completedShifts.where(_matchesSelectedDate).toList();
        final totalBookings = upcoming.length + completed.length;

        final showUpcoming = _filter == 'all' || _filter == 'upcoming';
        final showCompleted = _filter == 'all' || _filter == 'completed';

        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
          children: [
            // Date & Calendar Header
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            _formatHeaderDate(_selectedDate),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.3,
                            ),
                          ),
                          const SizedBox(width: 7),
                          Container(
                            width: 7,
                            height: 7,
                            decoration: const BoxDecoration(
                              color: AppColors.primaryOrange,
                              shape: BoxShape.circle,
                            ),
                          ),
                          if (_selectedDate != null) ...[
                            const SizedBox(width: 10),
                            GestureDetector(
                              onTap: () => setState(() => _selectedDate = null),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.surfaceContainerHigh,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: const Text(
                                  'Show All',
                                  style: TextStyle(
                                    color: AppColors.primaryTint,
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(
                        'Bay Schedule • $totalBookings Bookings',
                        style: const TextStyle(
                          color: AppColors.textMuted,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
                InkWell(
                  onTap: () => _openReservationsCalendar(context, service),
                  borderRadius: BorderRadius.circular(10),
                  child: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: AppColors.surfaceContainerLow,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: AppColors.borderSlate.withValues(alpha: 0.7),
                      ),
                    ),
                    child: const Icon(
                      Icons.calendar_today_outlined,
                      color: AppColors.primaryTint,
                      size: 18,
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 14),

            // Filter Pills
            Row(
              children: [
                _buildFilterPill(
                  label: '${upcoming.length} Upcoming / In-Bay',
                  dotColor: AppColors.primaryOrange,
                  isSelected: _filter == 'upcoming',
                  onTap: () => setState(() {
                    _filter = _filter == 'upcoming' ? 'all' : 'upcoming';
                  }),
                ),
                const SizedBox(width: 10),
                _buildFilterPill(
                  label: '${completed.length} Completed',
                  dotColor: AppColors.textMuted,
                  isSelected: _filter == 'completed',
                  onTap: () => setState(() {
                    _filter = _filter == 'completed' ? 'all' : 'completed';
                  }),
                ),
              ],
            ),

            if (showUpcoming) ...[
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: const [
                  Text(
                    'ACTIVE BAY QUEUE',
                    style: TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.1,
                    ),
                  ),
                  Text(
                    'NEXT UP',
                    style: TextStyle(
                      color: AppColors.primaryOrange,
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.9,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              if (upcoming.isEmpty)
                _buildEmptyBox('No active bay appointments for this date.')
              else
                ...upcoming.map(
                  (apt) => Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: _buildActiveBayCard(context, apt),
                  ),
                ),
            ],

            if (showCompleted) ...[
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'COMPLETED SHIFTS',
                    style: TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.1,
                    ),
                  ),
                  Text(
                    '${completed.length} VEHICLES',
                    style: const TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.8,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              if (completed.isEmpty)
                _buildEmptyBox('No completed shifts yet.')
              else
                ...completed.map(
                  (apt) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _buildCompletedCard(context, apt),
                  ),
                ),
            ],
          ],
        );
      },
    );
  }

  void _openReservationsCalendar(BuildContext context, GarageService service) {
    DateTime focusedDay = _selectedDate ?? DateTime.now();
    bool showAllUpcoming = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surfaceContainerLow,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          final allUpcoming = service.appointments
              .where((a) => !a.isCompleted)
              .toList();
          final forDate = service.appointmentsForDate(focusedDay);
          final displayed = showAllUpcoming ? allUpcoming : forDate;

          return SafeArea(
            child: DraggableScrollableSheet(
              expand: false,
              initialChildSize: 0.82,
              minChildSize: 0.55,
              maxChildSize: 0.94,
              builder: (_, scrollCtrl) => Column(
                children: [
                  const SizedBox(height: 10),
                  Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.borderSlate,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.calendar_month_rounded,
                          color: AppColors.primaryOrange,
                          size: 20,
                        ),
                        const SizedBox(width: 8),
                        const Expanded(
                          child: Text(
                            'Reservations Calendar',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        TextButton(
                          onPressed: () async {
                            setState(() => _selectedDate = null);
                            Navigator.pop(ctx);
                          },
                          child: const Text(
                            'Reset',
                            style: TextStyle(
                              color: AppColors.primaryTint,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Theme(
                    data: Theme.of(context).copyWith(
                      colorScheme: const ColorScheme.dark(
                        primary: AppColors.primaryOrange,
                        onPrimary: Colors.white,
                        surface: AppColors.surfaceContainerLow,
                        onSurface: Colors.white,
                      ),
                    ),
                    child: CalendarDatePicker(
                      initialDate: focusedDay,
                      firstDate: DateTime.now().subtract(const Duration(days: 7)),
                      lastDate: DateTime.now().add(const Duration(days: 365)),
                      onDateChanged: (newDate) {
                        setModalState(() {
                          focusedDay = newDate;
                          showAllUpcoming = false;
                        });
                      },
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Row(
                      children: [
                        Expanded(
                          child: SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: Row(
                              children: [
                                ChoiceChip(
                                  label: Text(
                                    '${_months[focusedDay.month - 1]} ${focusedDay.day} (${forDate.length})',
                                  ),
                                  selected: !showAllUpcoming,
                                  onSelected: (_) =>
                                      setModalState(() => showAllUpcoming = false),
                                  selectedColor: AppColors.primaryOrange,
                                  backgroundColor: AppColors.surfaceContainer,
                                  labelStyle: TextStyle(
                                    color: !showAllUpcoming
                                        ? Colors.white
                                        : AppColors.textSecondary,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                ChoiceChip(
                                  label: Text(
                                    'All Future Months (${allUpcoming.length})',
                                  ),
                                  selected: showAllUpcoming,
                                  onSelected: (_) =>
                                      setModalState(() => showAllUpcoming = true),
                                  selectedColor: AppColors.primaryOrange,
                                  backgroundColor: AppColors.surfaceContainer,
                                  labelStyle: TextStyle(
                                    color: showAllUpcoming
                                        ? Colors.white
                                        : AppColors.textSecondary,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        TextButton(
                          onPressed: () async {
                            setState(() => _selectedDate = focusedDay);
                            Navigator.pop(ctx);
                          },
                          child: const Text(
                            'Filter',
                            style: TextStyle(
                              color: AppColors.primaryOrange,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Divider(color: AppColors.borderSlate, height: 16),
                  Expanded(
                    child: displayed.isEmpty
                        ? const Center(
                            child: Text(
                              'No reservations scheduled on this date.',
                              style: TextStyle(
                                color: AppColors.textMuted,
                                fontSize: 13,
                              ),
                            ),
                          )
                        : ListView.builder(
                            controller: scrollCtrl,
                            padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
                            itemCount: displayed.length,
                            itemBuilder: (_, i) {
                              final item = displayed[i];
                              return Container(
                                margin: const EdgeInsets.only(bottom: 10),
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: AppColors.surfaceCharcoal,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: AppColors.borderSlate
                                        .withValues(alpha: 0.6),
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Container(
                                      width: 38,
                                      height: 38,
                                      decoration: BoxDecoration(
                                        color: AppColors.primaryOrange
                                            .withValues(alpha: 0.15),
                                        borderRadius: BorderRadius.circular(9),
                                      ),
                                      child: Icon(
                                        item.isScanner
                                            ? Icons.qr_code_scanner_rounded
                                            : Icons.oil_barrel_outlined,
                                        color: AppColors.primaryOrange,
                                        size: 18,
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            '${item.customerName} • ${item.vehicleName}',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 13,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            '${item.scheduledDayLabel} • ${item.serviceDetail}',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              color: AppColors.textMuted,
                                              fontSize: 11.5,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      '${item.price.toStringAsFixed(0)} DZD',
                                      style: const TextStyle(
                                        color: AppColors.primaryTint,
                                        fontSize: 14,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildFilterPill({
    required String label,
    required Color dotColor,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.primaryOrange.withValues(alpha: 0.14)
              : AppColors.surfaceContainerLow,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected
                ? AppColors.primaryOrange.withValues(alpha: 0.6)
                : AppColors.borderSlate.withValues(alpha: 0.7),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(
                color: dotColor,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 7),
            Text(
              label,
              style: TextStyle(
                color: isSelected ? Colors.white : AppColors.textSecondary,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActiveBayCard(BuildContext context, GarageAppointmentModel apt) {
    final whole = apt.price.round().toString();
    final showScanSummaryBox = widget.isScannerMode || apt.isScanner;
    final notesCtrl = showScanSummaryBox ? _notesControllerFor(apt.id) : null;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.borderSlate.withValues(alpha: 0.7)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top row: time + bay + price
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.surfaceContainerHigh,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            apt.scheduledTime,
                            style: const TextStyle(
                              color: AppColors.primaryTint,
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          apt.bayLabel,
                          style: const TextStyle(
                            color: AppColors.textMuted,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.6,
                          ),
                        ),
                        if (apt.isScanner) ...[
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.accentEmerald
                                  .withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(5),
                            ),
                            child: const Text(
                              'SCANNER',
                              style: TextStyle(
                                color: AppColors.accentEmerald,
                                fontSize: 9.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      apt.customerName,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      apt.customerPhone,
                      style: const TextStyle(
                        color: AppColors.textMuted,
                        fontSize: 12.5,
                      ),
                    ),
                  ],
                ),
              ),
              RichText(
                text: TextSpan(
                  children: [
                    TextSpan(
                      text: whole,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 26,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const TextSpan(
                      text: ' DZD',
                      style: TextStyle(
                        color: AppColors.textMuted,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 14),

          // Inner Vehicle & Service Detail Box
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.surfaceCharcoal,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: AppColors.borderSlate.withValues(alpha: 0.45),
              ),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.directions_car_filled_outlined,
                      color: AppColors.primaryTint,
                      size: 16,
                    ),
                    const SizedBox(width: 9),
                    Expanded(
                      child: Text(
                        apt.vehicleName,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 7),
                Row(
                  children: [
                    Icon(
                      apt.isScanner
                          ? Icons.qr_code_scanner_rounded
                          : Icons.oil_barrel_outlined,
                      color: AppColors.textMuted,
                      size: 16,
                    ),
                    const SizedBox(width: 9),
                    Expanded(
                      child: Text(
                        apt.serviceDetail,
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          if (showScanSummaryBox && notesCtrl != null) ...[
            const SizedBox(height: 12),
            const Text(
              'SCAN DIAGNOSTIC SUMMARY *',
              style: TextStyle(
                color: AppColors.textMuted,
                fontSize: 10,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.8,
              ),
            ),
            const SizedBox(height: 6),
            TextField(
              controller: notesCtrl,
              maxLines: 3,
              minLines: 2,
              onChanged: (value) {
                if (_notesErrors.contains(apt.id) && value.trim().isNotEmpty) {
                  setState(() => _notesErrors.remove(apt.id));
                }
              },
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12.5,
                height: 1.35,
              ),
              decoration: InputDecoration(
                hintText:
                    'Write how the scan went (DTC codes, ECU health, findings)...',
                hintStyle: TextStyle(
                  color: AppColors.textMuted.withValues(alpha: 0.7),
                  fontSize: 12,
                ),
                errorText: _notesErrors.contains(apt.id)
                    ? 'Summary is required to mark this scan as done'
                    : null,
                filled: true,
                fillColor: AppColors.surfaceCharcoal,
                contentPadding: const EdgeInsets.all(12),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(11),
                  borderSide: BorderSide(
                    color: AppColors.borderSlate.withValues(alpha: 0.55),
                  ),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(11),
                  borderSide: const BorderSide(color: AppColors.primaryOrange),
                ),
                errorBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(11),
                  borderSide: const BorderSide(color: Colors.redAccent),
                ),
                focusedErrorBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(11),
                  borderSide: const BorderSide(color: Colors.redAccent),
                ),
              ),
            ),
          ],

          const SizedBox(height: 14),

          // Action Row
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 44,
                  child: ElevatedButton.icon(
                    onPressed: () async {
                      final notes = notesCtrl?.text.trim() ?? '';

                      // Scan summary is mandatory when the summary box is shown
                      if (showScanSummaryBox && notes.isEmpty) {
                        setState(() => _notesErrors.add(apt.id));
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            backgroundColor: Colors.redAccent,
                            content: Text(
                              'Please write the scan diagnostic summary first.',
                              style: TextStyle(color: Colors.white),
                            ),
                          ),
                        );
                        return;
                      }

                      final confirmed = await showDialog<bool>(
                        context: context,
                        builder: (ctx) => AlertDialog(
                          backgroundColor: AppColors.surfaceContainerLow,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                          title: const Text(
                            'Confirm Completion',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          content: Text(
                            'Mark ${apt.customerName}\'s service as completed? This action cannot be undone.',
                            style: const TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 13,
                            ),
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(ctx, false),
                              child: const Text(
                                'Cancel',
                                style: TextStyle(color: AppColors.textMuted),
                              ),
                            ),
                            ElevatedButton(
                              onPressed: () => Navigator.pop(ctx, true),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.primaryOrange,
                                foregroundColor: Colors.white,
                              ),
                              child: const Text('Confirm Done'),
                            ),
                          ],
                        ),
                      );
                      if (confirmed != true || !context.mounted) return;

                      GarageService.instance.markAppointmentDone(
                        apt.id,
                        diagnosticNotes: notes.isEmpty ? null : notes,
                      );
                      setState(() => _notesErrors.remove(apt.id));

                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          backgroundColor: AppColors.surfaceContainerHigh,
                          content: Text(
                            notes.isNotEmpty
                                ? '${apt.customerName} completed & scan report saved.'
                                : '${apt.customerName} marked as completed.',
                            style: const TextStyle(color: Colors.white),
                          ),
                        ),
                      );
                    },
                    icon: const Icon(Icons.check_rounded, size: 18),
                    label: const Text(
                      'Mark as Done',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primaryOrange,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(11),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              InkWell(
                onTap: () => _showCallFeedback(context, apt),
                borderRadius: BorderRadius.circular(11),
                child: Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: AppColors.surfaceContainer,
                    borderRadius: BorderRadius.circular(11),
                    border: Border.all(
                      color: AppColors.borderSlate.withValues(alpha: 0.7),
                    ),
                  ),
                  child: const Icon(
                    Icons.phone_outlined,
                    color: AppColors.primaryTint,
                    size: 18,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCompletedCard(
    BuildContext context,
    GarageAppointmentModel apt,
  ) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLow.withValues(alpha: 0.75),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.borderSlate.withValues(alpha: 0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.surfaceContainerHigh,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.done_all_rounded,
                      color: AppColors.primaryTint,
                      size: 13,
                    ),
                    SizedBox(width: 4),
                    Text(
                      'Completed',
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Text(
                apt.scheduledTime,
                style: const TextStyle(
                  color: AppColors.textMuted,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const Spacer(),
              Text(
                '${apt.price.toStringAsFixed(0)} DZD',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            apt.customerName,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 15,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            apt.vehicleName,
            style: const TextStyle(
              color: AppColors.textMuted,
              fontSize: 12.5,
            ),
          ),
          if (apt.diagnosticNotes != null &&
              apt.diagnosticNotes!.isNotEmpty) ...[
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(9),
              decoration: BoxDecoration(
                color: AppColors.surfaceCharcoal,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                'Scan Notes: ${apt.diagnosticNotes}',
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 11.5,
                  height: 1.35,
                ),
              ),
            ),
          ],
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Text(
                  apt.serviceDetail,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              GestureDetector(
                onTap: () => _showReceiptDialog(context, apt),
                child: const Text(
                  'Receipt',
                  style: TextStyle(
                    color: AppColors.primaryTint,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    decoration: TextDecoration.underline,
                    decorationColor: AppColors.primaryTint,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyBox(String msg) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.borderSlate.withValues(alpha: 0.5)),
      ),
      child: Center(
        child: Text(
          msg,
          style: const TextStyle(color: AppColors.textMuted, fontSize: 13),
        ),
      ),
    );
  }

  void _showCallFeedback(BuildContext context, GarageAppointmentModel apt) {
    launchPhoneDialer(context, apt.customerPhone);
  }

  void _showReceiptDialog(BuildContext context, GarageAppointmentModel apt) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surfaceContainerLow,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text(
          'Service Receipt',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _receiptRow('Customer', apt.customerName),
            _receiptRow('Vehicle', apt.vehicleName),
            _receiptRow('Service', apt.serviceDetail),
            _receiptRow('Bay / Time', '${apt.bayLabel} • ${apt.scheduledTime}'),
            if (apt.diagnosticNotes != null && apt.diagnosticNotes!.isNotEmpty)
              _receiptRow('Scan Notes', apt.diagnosticNotes!),
            const Divider(color: AppColors.borderSlate, height: 20),
            _receiptRow(
              'Total Paid',
              '\$${apt.price.toStringAsFixed(2)}',
              highlight: true,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text(
              'Close',
              style: TextStyle(color: AppColors.primaryOrange),
            ),
          ),
        ],
      ),
    );
  }

  Widget _receiptRow(String label, String value, {bool highlight = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: const TextStyle(color: AppColors.textMuted, fontSize: 12.5),
          ),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: TextStyle(
                color: highlight ? AppColors.primaryOrange : Colors.white,
                fontSize: highlight ? 15 : 12.5,
                fontWeight: highlight ? FontWeight.w800 : FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}