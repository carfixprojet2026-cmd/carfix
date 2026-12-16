import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/firebase_constants.dart';
import '../../../../core/screens/notifications_screen.dart';
import '../../../../core/services/cloudinary_service.dart';
import '../../../../core/services/user_session.dart';
import '../../data/booking_availability_service.dart';
import '../../data/client_firestore_service.dart';
import '../../data/client_sample_data.dart';
import '../../data/models/client_models.dart';
import '../widgets/safe_avatar.dart';
import 'active_bookings_screen.dart';
import 'client_profile_screen.dart';
import 'maintenance_history_screen.dart';

class GarageScreen extends StatelessWidget {
  final VoidCallback? onNavigateToOilChange;
  final VoidCallback? onNavigateToScanner;
  final VoidCallback? onNavigateToFindParts;

  const GarageScreen({
    super.key,
    this.onNavigateToOilChange,
    this.onNavigateToScanner,
    this.onNavigateToFindParts,
  });

  @override
  Widget build(BuildContext context) {
    final session = UserSession.instance;

    return AnimatedBuilder(
      animation: session,
      builder: (context, _) {
        return Scaffold(
          backgroundColor: AppColors.surface,
          body: SafeArea(
            bottom: false,
            child: Column(
              children: [
                // Custom Top Bar matching HTML header
                _buildTopHeader(context, session),

                // Scrollable Home Content
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // 1. Hero Vehicle Card (or Add Vehicle prompt when none)
                        _buildHeroVehicleCard(context, session),
                        const SizedBox(height: 22),

                        // 2. Active Booking Section
                        _buildActiveBookingSection(context),
                        const SizedBox(height: 24),

                        // 3. Part Orders & Pickups Status Section
                        _buildPartOrdersSection(context),
                        const SizedBox(height: 24),

                        // 4. Maintenance History Section
                        _buildMaintenanceHistorySection(context),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // ---------------------------------------------------------------------------
  // TOP HEADER (CAR FIX • / Vehicle Picker only if > 1 car / Bell / Avatar)
  // ---------------------------------------------------------------------------
  Widget _buildTopHeader(
    BuildContext context,
    UserSession session,
  ) {
    final active = session.activeVehicle;
    final shortPlate = active != null && active.plate.isNotEmpty
        ? (active.plate.contains('•')
            ? active.plate.split('•').last.trim()
            : active.plate)
        : '';
    final shortModel = active != null
        ? active.displayName.replaceAll(' Carrera 4S', '')
        : '';
    final showCarPicker = session.vehicles.length > 1;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.surface.withValues(alpha: 0.92),
        border: Border(
          bottom: BorderSide(
            color: AppColors.borderSlate.withValues(alpha: 0.35),
          ),
        ),
      ),
      child: Row(
        children: [
          // Left Orange Badge
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AppColors.primaryOrange,
              borderRadius: BorderRadius.circular(8),
              boxShadow: [
                BoxShadow(
                  color: AppColors.primaryOrange.withValues(alpha: 0.35),
                  blurRadius: 14,
                ),
              ],
            ),
            child: const Icon(
              Icons.build_circle_outlined,
              color: Colors.white,
              size: 20,
            ),
          ),
          const SizedBox(width: 10),

          // Brand Title & Subtitle
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Text(
                      'CAR FIX',
                      style: TextStyle(
                        color: AppColors.onSurface,
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.3,
                      ),
                    ),
                    const SizedBox(width: 5),
                    Container(
                      width: 6,
                      height: 6,
                      decoration: const BoxDecoration(
                        color: AppColors.primaryOrange,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ],
                ),
                const Text(
                  'INSPECTION, OIL & PARTS FINDER',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 9,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.7,
                  ),
                ),
              ],
            ),
          ),

          // Compact Vehicle Picker Pill (ONLY shown when user has 2+ cars)
          if (showCarPicker)
            InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: () => _showVehicleSwitcherSheet(context, session),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
                decoration: BoxDecoration(
                  color: AppColors.surfaceContainer,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: AppColors.borderSlate.withValues(alpha: 0.6),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 6,
                      height: 6,
                      decoration: const BoxDecoration(
                        color: AppColors.primaryOrange,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 6),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 92),
                      child: Text(
                        shortPlate.isNotEmpty
                            ? '$shortModel ($shortPlate)'
                            : shortModel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.onSurface,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(width: 2),
                    const Icon(
                      Icons.expand_more,
                      color: AppColors.primaryTint,
                      size: 14,
                    ),
                  ],
                ),
              ),
            ),

          // Notification Bell
          IconButton(
            constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
            padding: const EdgeInsets.symmetric(horizontal: 4),
            icon: const Icon(
              Icons.notifications_none_rounded,
              color: AppColors.onSurface,
              size: 21,
            ),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const NotificationsScreen()),
              );
            },
          ),

          // Profile Avatar (opens full Profile Page)
          AnimatedBuilder(
            animation: session,
            builder: (context, _) => SafeAvatar(
              size: 32,
              initials: session.initials,
              imageUrl: session.avatarUrl,
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const ClientProfileScreen()),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // HERO VEHICLE CARD (or Add Car Prompt if user has 0 cars)
  // ---------------------------------------------------------------------------
  Widget _buildHeroVehicleCard(
    BuildContext context,
    UserSession session,
  ) {
    final active = session.activeVehicle;

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: AppColors.surfaceContainer,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: AppColors.borderSlate.withValues(alpha: 0.55),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.4),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          // Top-right warm orange glow
          Positioned(
            top: -55,
            right: -55,
            child: IgnorePointer(
              child: Container(
                width: 170,
                height: 170,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      AppColors.primaryOrange.withValues(alpha: 0.22),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ),
          ),
          // Bottom-left warm tint glow
          Positioned(
            bottom: -45,
            left: -45,
            child: IgnorePointer(
              child: Container(
                width: 150,
                height: 150,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      AppColors.primaryTint.withValues(alpha: 0.12),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ),
          ),

          if (active == null)
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'NO VEHICLE REGISTERED',
                    style: TextStyle(
                      color: AppColors.primaryTint,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                      fontFamily: 'monospace',
                      letterSpacing: 1.0,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Add Your Car Information',
                    style: TextStyle(
                      color: AppColors.onSurface,
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.3,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Register your make, model, year, and plate to book oil changes, diagnostics, and OEM parts.',
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 12.5,
                    ),
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    height: 44,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primaryOrange,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      onPressed: () => _showAddVehicleSheet(context, session),
                      icon: const Icon(Icons.add_circle_outline, size: 18),
                      label: const Text(
                        'ADD YOUR VEHICLE',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.8,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            )
          else
            Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        active.plate.isNotEmpty
                            ? '${active.year} • ${active.plate}'
                            : '${active.year} • ${active.generation} GEN',
                        style: const TextStyle(
                          color: AppColors.primaryTint,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          fontFamily: 'monospace',
                          letterSpacing: 1.0,
                        ),
                      ),
                      InkWell(
                        borderRadius: BorderRadius.circular(14),
                        onTap: () => _showAddVehicleSheet(context, session),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: AppColors.surfaceContainerLow,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: AppColors.borderSlate.withValues(alpha: 0.5),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: const [
                              Icon(Icons.add,
                                  color: AppColors.primaryOrange, size: 13),
                              SizedBox(width: 3),
                              Text(
                                'Add Car',
                                style: TextStyle(
                                  color: AppColors.textSecondary,
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: Text(
                          active.displayName,
                          style: const TextStyle(
                            color: AppColors.onSurface,
                            fontSize: 28,
                            fontWeight: FontWeight.w700,
                            height: 1.15,
                            letterSpacing: -0.5,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: () => _pickVehiclePhotoForExisting(
                          context,
                          session,
                          session.selectedVehicleIndex,
                        ),
                        child: Container(
                          width: 72,
                          height: 54,
                          decoration: BoxDecoration(
                            color: AppColors.surfaceContainerLow,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: AppColors.primaryOrange
                                  .withValues(alpha: 0.45),
                            ),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: active.imageUrl != null &&
                                  active.imageUrl!.isNotEmpty
                              ? Stack(
                                  fit: StackFit.expand,
                                  children: [
                                    Image.network(
                                      active.imageUrl!,
                                      fit: BoxFit.cover,
                                      errorBuilder: (_, __, ___) => const Icon(
                                        Icons.add_a_photo_outlined,
                                        color: AppColors.primaryOrange,
                                        size: 20,
                                      ),
                                    ),
                                    Positioned(
                                      right: 4,
                                      bottom: 4,
                                      child: Container(
                                        padding: const EdgeInsets.all(3),
                                        decoration: BoxDecoration(
                                          color: Colors.black
                                              .withValues(alpha: 0.65),
                                          borderRadius:
                                              BorderRadius.circular(6),
                                        ),
                                        child: const Icon(
                                          Icons.camera_alt_outlined,
                                          color: Colors.white,
                                          size: 11,
                                        ),
                                      ),
                                    ),
                                  ],
                                )
                              : const Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      Icons.add_a_photo_outlined,
                                      color: AppColors.primaryOrange,
                                      size: 18,
                                    ),
                                    SizedBox(height: 2),
                                    Text(
                                      'Photo',
                                      style: TextStyle(
                                        color: AppColors.textMuted,
                                        fontSize: 9.5,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // ACTIVE BOOKING SECTION (Real-time Firestore stream, 2 closest + View All)
  // ---------------------------------------------------------------------------
  Widget _buildActiveBookingSection(BuildContext context) {
    final session = UserSession.instance;
    final isDemo = session.userId == 'client_porsche_demo';

    return StreamBuilder<List<AppointmentBooking>>(
      stream: ClientFirestoreService.instance.streamActiveBookings(session.userId),
      builder: (context, snapshot) {
        final remoteBookings = snapshot.data ?? const <AppointmentBooking>[];
        final rawBookings = remoteBookings.isNotEmpty
            ? remoteBookings
            : (isDemo
                ? BookingAvailabilityService.instance.activeBookingsNotifier.value
                : const <AppointmentBooking>[]);
        final selectedCarName =
            session.activeVehicle?.displayName.trim().toLowerCase() ?? '';
        final allBookings = selectedCarName.isEmpty
            ? const <AppointmentBooking>[]
            : rawBookings.where((b) {
                final bCar = b.vehicleName.trim().toLowerCase();
                return bCar == selectedCarName ||
                    bCar.contains(selectedCarName) ||
                    selectedCarName.contains(bCar);
              }).toList();
        final closestTwo = allBookings.take(2).toList();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Section Title + CONFIRMED Badge + View All
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: const [
                    Icon(
                      Icons.event_available,
                      color: AppColors.primaryOrange,
                      size: 20,
                    ),
                    SizedBox(width: 8),
                    Text(
                      'Active Booking',
                      style: TextStyle(
                        color: AppColors.onSurface,
                        fontSize: 19,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.2,
                      ),
                    ),
                  ],
                ),
                Row(
                  children: [
                    if (allBookings.length > 2)
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(6),
                          onTap: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => const ActiveBookingsScreen(),
                              ),
                            );
                          },
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 4, vertical: 2),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  'VIEW ALL (${allBookings.length})',
                                  style: const TextStyle(
                                    color: AppColors.primaryTint,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 0.7,
                                  ),
                                ),
                                const SizedBox(width: 4),
                                const Icon(
                                  Icons.arrow_forward,
                                  color: AppColors.primaryTint,
                                  size: 13,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppColors.primaryOrange.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(5),
                        border: Border.all(
                          color: AppColors.primaryOrange.withValues(alpha: 0.4),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 6,
                            height: 6,
                            decoration: const BoxDecoration(
                              color: AppColors.primaryOrange,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 5),
                          const Text(
                            'CONFIRMED',
                            style: TextStyle(
                              color: AppColors.primaryTint,
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.8,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 10),

            if (closestTwo.isEmpty)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: AppColors.surfaceContainer,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: AppColors.borderSlate.withValues(alpha: 0.4),
                  ),
                ),
                child: const Text(
                  'No active bookings scheduled.',
                  style: TextStyle(color: AppColors.textMuted, fontSize: 13),
                ),
              )
            else
              Column(
                children: List.generate(closestTwo.length, (i) {
                  final b = closestTwo[i];
                  return Padding(
                    padding: EdgeInsets.only(
                        bottom: i < closestTwo.length - 1 ? 12 : 0),
                    child: _buildActiveBookingCard(context, b),
                  );
                }),
              ),
          ],
        );
      },
    );
  }

  Widget _buildActiveBookingCard(
      BuildContext context, AppointmentBooking booking) {
    final title = booking.title.isNotEmpty
        ? booking.title
        : (booking.serviceType == FirebaseConstants.serviceOilChange
            ? 'Synthetic Oil & Filter Service'
            : 'OEM Diagnostic Inspection');
    final subtitle = booking.subtitle.isNotEmpty
        ? booking.subtitle
        : '${booking.garageName} • Confirmed Slot';

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainer,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: AppColors.borderSlate.withValues(alpha: 0.5),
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
                        const Icon(
                          Icons.schedule,
                          color: AppColors.primaryOrange,
                          size: 15,
                        ),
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
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      title,
                      style: const TextStyle(
                        color: AppColors.onSurface,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        height: 1.2,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 13,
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
          const SizedBox(height: 14),

          // Specialist + Live Cam Ready Bar
          InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: () {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                      '${booking.bayLabel} Live Telemetry Stream is standing by.'),
                  duration: const Duration(seconds: 2),
                ),
              );
            },
            child: Container(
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
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: AppColors.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(
                      Icons.engineering,
                      color: AppColors.primaryOrange,
                      size: 20,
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
                        const SizedBox(height: 1),
                        Text(
                          booking.specialistRole,
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: const [
                      Icon(
                        Icons.videocam_outlined,
                        color: AppColors.primaryOrange,
                        size: 16,
                      ),
                      SizedBox(width: 4),
                      Text(
                        'Live Cam\nReady',
                        textAlign: TextAlign.right,
                        style: TextStyle(
                          color: AppColors.primaryTint,
                          fontSize: 10.5,
                          fontFamily: 'monospace',
                          fontWeight: FontWeight.w600,
                          height: 1.15,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // PART ORDERS & PICKUPS STATUS SECTION (Real-time Firestore stream)
  // ---------------------------------------------------------------------------
  Widget _buildPartOrdersSection(BuildContext context) {
    final session = UserSession.instance;
    return StreamBuilder<List<PartOrderItem>>(
      stream: ClientFirestoreService.instance.streamClientPartOrders(session.userId),
      builder: (context, snapshot) {
        final orders = snapshot.data ?? const <PartOrderItem>[];
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Row(
                  children: [
                    Icon(
                      Icons.inventory_2_outlined,
                      color: AppColors.primaryOrange,
                      size: 20,
                    ),
                    SizedBox(width: 8),
                    Text(
                      'My Part Orders',
                      style: TextStyle(
                        color: AppColors.onSurface,
                        fontSize: 19,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.2,
                      ),
                    ),
                  ],
                ),
                if (orders.isNotEmpty)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: AppColors.primaryOrange.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      '${orders.length} ${orders.length == 1 ? 'ORDER' : 'ORDERS'}',
                      style: const TextStyle(
                        color: AppColors.primaryOrange,
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            if (orders.isEmpty)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: AppColors.borderSlate.withValues(alpha: 0.4),
                  ),
                ),
                child: const Text(
                  'No part orders yet. Reserve spare parts from Find Parts to track pickup status here.',
                  style: TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 12.5,
                  ),
                ),
              )
            else
              ...orders.take(5).map((order) {
                late final String statusLabel;
                late final Color statusColor;
                switch (order.status) {
                  case 'held':
                    statusLabel = 'READY FOR PICKUP';
                    statusColor = AppColors.primaryOrange;
                    break;
                  case 'picked_up':
                    statusLabel = 'PICKED UP';
                    statusColor = AppColors.accentEmerald;
                    break;
                  case 'declined':
                    statusLabel = 'DECLINED';
                    statusColor = AppColors.error;
                    break;
                  default:
                    statusLabel = 'PENDING SHOP';
                    statusColor = AppColors.primaryTint;
                }
                return Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceContainer,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: statusColor.withValues(alpha: 0.4),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: statusColor.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              statusLabel,
                              style: TextStyle(
                                color: statusColor,
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.6,
                              ),
                            ),
                          ),
                          Text(
                            '${order.price.toStringAsFixed(0)} DZD',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 13.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        order.partName,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              order.shopName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: 12,
                              ),
                            ),
                          ),
                          if (order.pickupCode.isNotEmpty)
                            Text(
                              order.pickupCode,
                              style: const TextStyle(
                                color: AppColors.primaryTint,
                                fontSize: 11,
                                fontFamily: 'monospace',
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                );
              }),
          ],
        );
      },
    );
  }

  // ---------------------------------------------------------------------------
  // MAINTENANCE HISTORY SECTION (Real-time Firestore stream)
  // ---------------------------------------------------------------------------
  Widget _buildMaintenanceHistorySection(BuildContext context) {
    final session = UserSession.instance;
    final isDemo = session.userId == 'client_porsche_demo';

    return StreamBuilder<List<MaintenanceRecordItem>>(
      stream: ClientFirestoreService.instance
          .streamMaintenanceHistory(session.userId),
      builder: (context, snapshot) {
        final remoteHistory =
            snapshot.data ?? const <MaintenanceRecordItem>[];
        final rawHistory = remoteHistory.isNotEmpty
            ? remoteHistory
            : (isDemo
                ? ClientSampleData.maintenanceHistory
                : const <MaintenanceRecordItem>[]);
        final selectedCarName =
            session.activeVehicle?.displayName.trim().toLowerCase() ?? '';
        final allHistory = selectedCarName.isEmpty
            ? const <MaintenanceRecordItem>[]
            : rawHistory.where((h) {
                final hCar = h.vehicleName.trim().toLowerCase();
                if (hCar.isEmpty) return true;
                return hCar == selectedCarName ||
                    hCar.contains(selectedCarName) ||
                    selectedCarName.contains(hCar);
              }).toList();
        final recentTwo = allHistory.take(2).toList();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Section Header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: const [
                    Icon(
                      Icons.history,
                      color: AppColors.primaryOrange,
                      size: 20,
                    ),
                    SizedBox(width: 8),
                    Text(
                      'Maintenance History',
                      style: TextStyle(
                        color: AppColors.onSurface,
                        fontSize: 19,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.2,
                      ),
                    ),
                  ],
                ),
                if (allHistory.isNotEmpty)
                  InkWell(
                    borderRadius: BorderRadius.circular(6),
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const MaintenanceHistoryScreen(),
                        ),
                      );
                    },
                    child: Padding(
                      padding:
                          const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'VIEW ALL (${allHistory.length})',
                            style: const TextStyle(
                              color: AppColors.primaryTint,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.7,
                            ),
                          ),
                          const SizedBox(width: 4),
                          const Icon(
                            Icons.arrow_forward,
                            color: AppColors.primaryTint,
                            size: 13,
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 10),

            if (recentTwo.isEmpty)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: AppColors.surfaceContainer,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: AppColors.borderSlate.withValues(alpha: 0.4),
                  ),
                ),
                child: const Text(
                  'No completed services yet.',
                  style: TextStyle(color: AppColors.textMuted, fontSize: 13),
                ),
              )
            else
              ...List.generate(recentTwo.length, (i) {
                final item = recentTwo[i];
                return Padding(
                  padding: EdgeInsets.only(
                      bottom: i < recentTwo.length - 1 ? 12 : 0),
                  child: _historyCard(
                    context: context,
                    title: item.title,
                    subtitle: '${item.dateLabel} • ${item.invoiceId}',
                    price: '${item.price.toStringAsFixed(0)} DZD',
                    leftTag: item.leftTag,
                    rightTag: item.rightTag,
                  ),
                );
              }),
          ],
        );
      },
    );
  }

  Widget _historyCard({
    required BuildContext context,
    required String title,
    required String subtitle,
    required String price,
    required String leftTag,
    required String rightTag,
  }) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainer,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: AppColors.borderSlate.withValues(alpha: 0.4),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.28),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppColors.primaryOrange.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.check_circle_outline,
                  color: AppColors.primaryOrange,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        color: AppColors.onSurface,
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                        height: 1.25,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 11.5,
                        fontFamily: 'monospace',
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Text(
                price,
                style: const TextStyle(
                  color: AppColors.onSurface,
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  fontFamily: 'monospace',
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    _tagChip(leftTag, highlighted: true),
                    _tagChip(rightTag, highlighted: false),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              InkWell(
                borderRadius: BorderRadius.circular(6),
                onTap: () => _showReceiptDialog(
                  context,
                  title: title,
                  invoice: subtitle,
                  amount: price,
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: const [
                      Text(
                        'Receipt',
                        style: TextStyle(
                          color: AppColors.primaryTint,
                          fontSize: 11,
                          fontFamily: 'monospace',
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      SizedBox(width: 3),
                      Icon(
                        Icons.open_in_new,
                        color: AppColors.primaryTint,
                        size: 13,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _tagChip(String label, {required bool highlighted}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(5),
        border: Border.all(
          color: AppColors.borderSlate.withValues(alpha: 0.45),
        ),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: highlighted ? AppColors.primaryTint : AppColors.textSecondary,
          fontSize: 10.5,
          fontFamily: 'monospace',
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // MODALS / SHEETS
  // ---------------------------------------------------------------------------
  void _showReceiptDialog(
    BuildContext context, {
    required String title,
    required String invoice,
    required String amount,
  }) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surfaceContainer,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: AppColors.primaryOrange.withValues(alpha: 0.5)),
        ),
        title: Text(
          title,
          style: const TextStyle(color: Colors.white, fontSize: 16),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              invoice,
              style: const TextStyle(color: AppColors.textSecondary, fontSize: 12.5),
            ),
            const SizedBox(height: 10),
            Text(
              'Total Paid: $amount',
              style: const TextStyle(
                color: AppColors.primaryOrange,
                fontSize: 15,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text(
              'CLOSE',
              style: TextStyle(color: AppColors.primaryOrange),
            ),
          ),
        ],
      ),
    );
  }

  void _showVehicleSwitcherSheet(
    BuildContext context,
    UserSession session,
  ) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        decoration: BoxDecoration(
          color: AppColors.surfaceContainer,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
          border: Border.all(color: AppColors.borderSlate.withValues(alpha: 0.5)),
        ),
        padding: const EdgeInsets.all(20),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'SWITCH VEHICLE',
                style: TextStyle(
                  color: AppColors.primaryOrange,
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.0,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Select Active Car',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 14),
              ...List.generate(session.vehicles.length, (i) {
                final car = session.vehicles[i];
                final isSelected = i == session.selectedVehicleIndex;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () {
                      session.selectVehicle(i);
                      Navigator.pop(ctx);
                    },
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? AppColors.primaryOrange.withValues(alpha: 0.1)
                            : AppColors.surfaceContainerLow,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: isSelected
                              ? AppColors.primaryOrange
                              : AppColors.borderSlate.withValues(alpha: 0.5),
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.directions_car_filled,
                            color: isSelected
                                ? AppColors.primaryOrange
                                : AppColors.textSecondary,
                            size: 22,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  car.displayName,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                Text(
                                  car.plate.isNotEmpty
                                      ? '${car.year} • ${car.plate}'
                                      : car.year,
                                  style: const TextStyle(
                                    color: AppColors.textMuted,
                                    fontSize: 11.5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (isSelected)
                            const Icon(
                              Icons.check_circle,
                              color: AppColors.primaryOrange,
                              size: 20,
                            ),
                        ],
                      ),
                    ),
                  ),
                );
              }),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                height: 44,
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.primaryOrange,
                    side: BorderSide(
                      color: AppColors.primaryOrange.withValues(alpha: 0.6),
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  onPressed: () {
                    Navigator.pop(ctx);
                    _showAddVehicleSheet(context, session);
                  },
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text(
                    'ADD ANOTHER VEHICLE',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.7,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _pickVehiclePhotoForExisting(
    BuildContext context,
    UserSession session,
    int vehicleIndex,
  ) async {
    final picker = ImagePicker();
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      backgroundColor: AppColors.surfaceContainerHigh,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.photo_library_outlined,
                    color: AppColors.primaryOrange),
                title: const Text('Choose from Gallery',
                    style: TextStyle(color: Colors.white)),
                onTap: () => Navigator.pop(ctx, ImageSource.gallery),
              ),
              ListTile(
                leading: const Icon(Icons.camera_alt_outlined,
                    color: AppColors.primaryOrange),
                title: const Text('Take a Photo',
                    style: TextStyle(color: Colors.white)),
                onTap: () => Navigator.pop(ctx, ImageSource.camera),
              ),
            ],
          ),
        ),
      ),
    );
    if (source == null) return;

    final picked = await picker.pickImage(
      source: source,
      imageQuality: 80,
      maxWidth: 1000,
    );
    if (picked == null) return;

    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Uploading car photo...'),
          duration: Duration(seconds: 2),
        ),
      );
    }

    final url = await CloudinaryService.uploadImage(
      File(picked.path),
      folder: 'vehicles',
    );
    if (url != null && url.isNotEmpty) {
      await session.updateVehicleImage(vehicleIndex, url);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            backgroundColor: AppColors.accentEmerald,
            content: Text('Car photo updated.'),
          ),
        );
      }
    } else if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: AppColors.error,
          content: Text('Could not upload car photo. Try again.'),
        ),
      );
    }
  }

  void _showAddVehicleSheet(BuildContext context, UserSession session) {
    final makeCtrl = TextEditingController();
    final modelCtrl = TextEditingController();
    final yearCtrl = TextEditingController(text: '2023');
    final plateCtrl = TextEditingController();
    final vinCtrl = TextEditingController();
    final picker = ImagePicker();
    File? selectedPhoto;
    bool isSaving = false;

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(ctx).viewInsets.bottom,
          ),
          child: Container(
            decoration: BoxDecoration(
              color: AppColors.surfaceContainer,
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(20)),
              border: Border.all(
                  color: AppColors.borderSlate.withValues(alpha: 0.5)),
            ),
            padding: const EdgeInsets.all(20),
            child: SafeArea(
              top: false,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'GARAGE REGISTRATION',
                      style: TextStyle(
                        color: AppColors.primaryOrange,
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.0,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Add Car Information',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 14),
                    InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: isSaving
                          ? null
                          : () async {
                              final picked = await picker.pickImage(
                                source: ImageSource.gallery,
                                imageQuality: 80,
                                maxWidth: 1000,
                              );
                              if (picked != null) {
                                setSheetState(
                                    () => selectedPhoto = File(picked.path));
                              }
                            },
                      child: Container(
                        height: 110,
                        width: double.infinity,
                        decoration: BoxDecoration(
                          color: AppColors.surfaceContainerLowest,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: AppColors.primaryOrange
                                .withValues(alpha: 0.4),
                          ),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: selectedPhoto != null
                            ? Stack(
                                fit: StackFit.expand,
                                children: [
                                  Image.file(selectedPhoto!, fit: BoxFit.cover),
                                  Positioned(
                                    right: 8,
                                    top: 8,
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 8, vertical: 4),
                                      decoration: BoxDecoration(
                                        color: Colors.black
                                            .withValues(alpha: 0.7),
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: const Text(
                                        'Change Photo',
                                        style: TextStyle(
                                            color: Colors.white, fontSize: 10.5),
                                      ),
                                    ),
                                  ),
                                ],
                              )
                            : const Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    Icons.add_a_photo_outlined,
                                    color: AppColors.primaryOrange,
                                    size: 26,
                                  ),
                                  SizedBox(height: 6),
                                  Text(
                                    'Add Car Picture (Optional)',
                                    style: TextStyle(
                                      color: AppColors.textSecondary,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: _vehicleInput(
                            controller: makeCtrl,
                            label: 'Make',
                            hint: 'e.g. Renault',
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _vehicleInput(
                            controller: yearCtrl,
                            label: 'Year',
                            hint: 'e.g. 2023',
                            keyboardType: TextInputType.number,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    _vehicleInput(
                      controller: modelCtrl,
                      label: 'Model',
                      hint: 'e.g. Symbol 1.6',
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: _vehicleInput(
                            controller: plateCtrl,
                            label: 'License Plate',
                            hint: 'e.g. 01234-123-16',
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _vehicleInput(
                            controller: vinCtrl,
                            label: 'VIN (Optional)',
                            hint: '17-char VIN',
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primaryOrange,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        onPressed: isSaving
                            ? null
                            : () async {
                                final make = makeCtrl.text.trim();
                                final model = modelCtrl.text.trim();
                                if (make.isEmpty && model.isEmpty) {
                                  ScaffoldMessenger.of(ctx).showSnackBar(
                                    const SnackBar(
                                      content: Text(
                                          'Please enter your car make or model.'),
                                    ),
                                  );
                                  return;
                                }
                                setSheetState(() => isSaving = true);
                                String? uploadedUrl;
                                if (selectedPhoto != null) {
                                  uploadedUrl =
                                      await CloudinaryService.uploadImage(
                                    selectedPhoto!,
                                    folder: 'vehicles',
                                  );
                                }
                                final year = yearCtrl.text.trim().isNotEmpty
                                    ? yearCtrl.text.trim()
                                    : '2023';
                                final plate =
                                    plateCtrl.text.trim().toUpperCase();
                                final vin = vinCtrl.text.trim().toUpperCase();

                                await session.addVehicle(
                                  UserVehicle(
                                    id: 'veh_${DateTime.now().millisecondsSinceEpoch}',
                                    make: make,
                                    model: model.isNotEmpty ? model : make,
                                    year: year,
                                    generation: year,
                                    plate: plate,
                                    vin: vin,
                                    imageUrl: uploadedUrl,
                                  ),
                                );
                                if (ctx.mounted) Navigator.pop(ctx);
                              },
                        child: isSaving
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Text(
                                'SAVE CAR TO GARAGE',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.8,
                                ),
                              ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _vehicleInput({
    required TextEditingController controller,
    required String label,
    required String hint,
    TextInputType keyboardType = TextInputType.text,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label.toUpperCase(),
          style: const TextStyle(
            color: AppColors.textMuted,
            fontSize: 10,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.8,
          ),
        ),
        const SizedBox(height: 5),
        Container(
          decoration: BoxDecoration(
            color: AppColors.surfaceContainerLowest,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: AppColors.borderSlate.withValues(alpha: 0.5),
            ),
          ),
          child: TextField(
            controller: controller,
            keyboardType: keyboardType,
            style: const TextStyle(color: Colors.white, fontSize: 13.5),
            decoration: InputDecoration(
              hintText: hint,
              hintStyle: TextStyle(
                color: AppColors.textMuted.withValues(alpha: 0.55),
                fontSize: 12.5,
              ),
              border: InputBorder.none,
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
            ),
          ),
        ),
      ],
    );
  }
}
