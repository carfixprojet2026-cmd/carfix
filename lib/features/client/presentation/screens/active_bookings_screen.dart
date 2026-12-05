import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/firebase_constants.dart';
import '../../../../core/services/user_session.dart';
import '../../data/booking_availability_service.dart';
import '../../data/client_firestore_service.dart';
import '../../data/models/client_models.dart';
import '../widgets/client_app_bar.dart';

class ActiveBookingsScreen extends StatefulWidget {
  const ActiveBookingsScreen({super.key});

  @override
  State<ActiveBookingsScreen> createState() => _ActiveBookingsScreenState();
}

class _ActiveBookingsScreenState extends State<ActiveBookingsScreen> {
  int _filterIndex = 0; // 0 = All, 1 = Oil Change, 2 = Diagnostics

  List<AppointmentBooking> _applyFilter(List<AppointmentBooking> bookings) {
    if (_filterIndex == 1) {
      return bookings
          .where((b) => b.serviceType == FirebaseConstants.serviceOilChange)
          .toList();
    }
    if (_filterIndex == 2) {
      return bookings
          .where((b) => b.serviceType == FirebaseConstants.serviceScannerDiagnosis)
          .toList();
    }
    return bookings;
  }

  void _confirmCancel(AppointmentBooking booking) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surfaceContainer,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: AppColors.borderSlate.withValues(alpha: 0.6)),
        ),
        title: const Text(
          'Cancel Appointment?',
          style: TextStyle(color: Colors.white, fontSize: 16),
        ),
        content: Text(
          'Release ${booking.date} at ${booking.time} at ${booking.garageName}?',
          style: const TextStyle(color: AppColors.textSecondary, fontSize: 13),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('KEEP', style: TextStyle(color: AppColors.textMuted)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.error,
              foregroundColor: Colors.black,
            ),
            onPressed: () async {
              Navigator.pop(ctx);
              try {
                await ClientFirestoreService.instance
                    .cancelAppointment(booking.id);
              } catch (_) {}
              BookingAvailabilityService.instance.cancelBooking(booking.id);
              if (!mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Appointment cancelled and slot released.'),
                  duration: Duration(seconds: 2),
                ),
              );
            },
            child: const Text('CANCEL SLOT',
                style: TextStyle(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final session = UserSession.instance;

    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: ClientAppBar(
        title: 'Active Bookings',
        subtitle: session.vehicleModel,
        onBack: () => Navigator.of(context).pop(),
      ),
      body: StreamBuilder<List<AppointmentBooking>>(
        stream: ClientFirestoreService.instance
            .streamActiveBookings(session.userId),
        builder: (context, snapshot) {
          final isDemo = session.userId == 'client_porsche_demo';
          final remote = snapshot.data ?? const <AppointmentBooking>[];
          final allBookings = remote.isNotEmpty
              ? remote
              : (isDemo
                  ? BookingAvailabilityService
                      .instance.activeBookingsNotifier.value
                  : const <AppointmentBooking>[]);
          final bookings = _applyFilter(allBookings);

          return SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header & Count
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: const [
                        Text(
                          'All Scheduled Bookings',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Sorted by closest upcoming appointment',
                          style: TextStyle(
                            color: AppColors.textMuted,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: AppColors.primaryOrange.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: AppColors.primaryOrange.withValues(alpha: 0.35),
                        ),
                      ),
                      child: Text(
                        '${allBookings.length} Active',
                        style: const TextStyle(
                          color: AppColors.primaryTint,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                // Filter Chips
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _filterChip('All (${allBookings.length})', 0),
                      const SizedBox(width: 8),
                      _filterChip('Oil Change', 1),
                      const SizedBox(width: 8),
                      _filterChip('Diagnostics', 2),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                if (bookings.isEmpty)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 42),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceContainer,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: AppColors.borderSlate.withValues(alpha: 0.4),
                      ),
                    ),
                    child: Column(
                      children: const [
                        Icon(Icons.event_busy,
                            color: AppColors.textMuted, size: 36),
                        SizedBox(height: 10),
                        Text(
                          'No bookings in this category',
                          style: TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  )
                else
                  ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: bookings.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 14),
                    itemBuilder: (context, index) {
                      final booking = bookings[index];
                      return _buildBookingCard(booking, isClosest: index == 0);
                    },
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _filterChip(String label, int index) {
    final isSelected = _filterIndex == index;
    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: () => setState(() => _filterIndex = index),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color:
              isSelected ? AppColors.primaryOrange : AppColors.surfaceContainer,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isSelected
                ? AppColors.primaryOrange
                : AppColors.borderSlate.withValues(alpha: 0.5),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? Colors.white : AppColors.textSecondary,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }

  Widget _buildBookingCard(AppointmentBooking booking,
      {required bool isClosest}) {
    final displayTitle = booking.title.isNotEmpty
        ? booking.title
        : (booking.serviceType == FirebaseConstants.serviceOilChange
            ? 'Synthetic Oil & Filter Service'
            : 'OEM Diagnostic Inspection');
    final displaySubtitle = booking.subtitle.isNotEmpty
        ? booking.subtitle
        : '${booking.garageName} • Confirmed Slot';

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainer,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isClosest
              ? AppColors.primaryOrange.withValues(alpha: 0.45)
              : AppColors.borderSlate.withValues(alpha: 0.5),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.3),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.schedule,
                            color: AppColors.primaryOrange, size: 15),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            '${booking.date} • ${booking.time}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppColors.primaryTint,
                              fontSize: 12,
                              fontFamily: 'monospace',
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        if (isClosest) ...[
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: AppColors.primaryOrange
                                  .withValues(alpha: 0.18),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: const Text(
                              'NEXT UP',
                              style: TextStyle(
                                color: AppColors.primaryOrange,
                                fontSize: 8.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      displayTitle,
                      style: const TextStyle(
                        color: AppColors.onSurface,
                        fontSize: 16.5,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      displaySubtitle,
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12.5,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: AppColors.surfaceContainerHigh,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(
                    color: AppColors.borderSlate.withValues(alpha: 0.45),
                  ),
                ),
                child: Column(
                  children: [
                    Text(
                      booking.bayLabel,
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 9.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      booking.bayName,
                      style: const TextStyle(
                        color: AppColors.onSurface,
                        fontSize: 11.5,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Specialist Bar
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: AppColors.surfaceContainerLow,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: AppColors.borderSlate.withValues(alpha: 0.35),
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: AppColors.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(
                    Icons.engineering,
                    color: AppColors.primaryOrange,
                    size: 18,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        booking.specialistName,
                        style: const TextStyle(
                          color: AppColors.onSurface,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        '${booking.garageName} • Ref ${booking.bookingRef}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
                Text(
                  '${booking.price.toStringAsFixed(0)} DZD',
                  style: const TextStyle(
                    color: AppColors.primaryOrange,
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    fontFamily: 'monospace',
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),

          // Footer Actions
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFF10B981).withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  booking.status.toUpperCase(),
                  style: const TextStyle(
                    color: Color(0xFF10B981),
                    fontSize: 9.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.6,
                  ),
                ),
              ),
              TextButton.icon(
                onPressed: () => _confirmCancel(booking),
                icon: const Icon(Icons.close, size: 15, color: AppColors.error),
                label: const Text(
                  'Cancel Slot',
                  style: TextStyle(color: AppColors.error, fontSize: 12),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
