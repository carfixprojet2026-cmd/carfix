import 'package:flutter/material.dart';
import 'package:carfix/core/constants/app_colors.dart';
import 'package:carfix/core/constants/firebase_constants.dart';
import 'package:carfix/core/services/user_session.dart';
import 'package:carfix/core/widgets/partner_settings_widgets.dart';
import 'package:carfix/features/garages/data/services/garage_service.dart';

class GarageSettingsScreen extends StatefulWidget {
  const GarageSettingsScreen({super.key});

  @override
  State<GarageSettingsScreen> createState() => _GarageSettingsScreenState();
}

class _GarageSettingsScreenState extends State<GarageSettingsScreen> {
  final _addressCtrl = TextEditingController();
  final _landmarkCtrl = TextEditingController();
  final _scannerRateCtrl = TextEditingController();
  String _operatingHours = 'Sat - Thu: 8:00 AM - 6:00 PM';
  int _activeBays = 2;
  int _maxDailyCapacity = 10;
  bool _seeded = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _syncFromService();
  }

  void _syncFromService() {
    if (_seeded) return;
    final service = GarageService.instance;
    if (!service.hasSyncedFirestore) return;
    final p = service.profile;
    _operatingHours = p.operatingHours;
    _activeBays = p.activeBays;
    _maxDailyCapacity = p.maxDailyCapacity;
    _seeded = true;
  }

  @override
  void dispose() {
    _addressCtrl.dispose();
    _landmarkCtrl.dispose();
    _scannerRateCtrl.dispose();
    super.dispose();
  }

  Future<void> _saveInfo() async {
    setState(() => _saving = true);
    try {
      final current = GarageService.instance.profile;
      final newAddress = _addressCtrl.text.trim();
      final newLandmark = _landmarkCtrl.text.trim();
      final rate = double.tryParse(_scannerRateCtrl.text.trim());

      await GarageService.instance.updateWorkshopProfile(
        address: newAddress.isNotEmpty ? newAddress : current.address,
        landmark: newLandmark.isNotEmpty ? newLandmark : current.landmark,
        operatingHours: _operatingHours,
        activeBays: _activeBays,
        maxDailyCapacity: _maxDailyCapacity,
        scannerDiagnosticRate: rate ?? current.scannerDiagnosticRate,
      );
      if (!mounted) return;
      _addressCtrl.clear();
      _landmarkCtrl.clear();
      _scannerRateCtrl.clear();
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: AppColors.surfaceContainerHigh,
          content: Text(
            'Workshop settings saved.',
            style: TextStyle(color: Colors.white),
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppColors.error,
          content: Text(
            'Failed to save workshop settings: $e',
            style: const TextStyle(color: Colors.white),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final service = GarageService.instance;
    final isScanner =
        UserSession.instance.role == FirebaseConstants.roleScannerGarage;

    return AnimatedBuilder(
      animation: service,
      builder: (context, _) {
        _syncFromService();
        final profile = service.profile;

        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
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
                          Container(
                            width: 6,
                            height: 6,
                            decoration: const BoxDecoration(
                              color: AppColors.primaryOrange,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 6),
                          const Text(
                            'WORKSHOP OPERATIONS',
                            style: TextStyle(
                              color: AppColors.primaryTint,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1.0,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        isScanner
                            ? 'Diagnostic Garage\nSettings'
                            : 'Oil Change Garage\nSettings',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          height: 1.15,
                          letterSpacing: -0.3,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: AppColors.borderSlate.withValues(alpha: 0.7),
                    ),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.verified_rounded,
                        color: AppColors.primaryTint,
                        size: 14,
                      ),
                      SizedBox(width: 5),
                      Text(
                        'PARTNER\nPRO',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 9.5,
                          fontWeight: FontWeight.w800,
                          height: 1.1,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),

            const SizedBox(height: 16),

            // Operational Status Toggle
            PartnerStatusCard(
              isOnline: profile.isOnline,
              onlineTitle: isScanner
                  ? 'Online & Receiving Diagnostic Visits'
                  : 'Online & Receiving Bookings',
              offlineTitle: 'Paused • Offline',
              onlineSubtitle: isScanner
                  ? 'Drivers can see your diagnostic garage & walk-in hours'
                  : 'Drivers can book oil change slots in real time',
              offlineSubtitle:
                  'Your garage is temporarily hidden from new requests',
              onToggle: (v) => service.toggleOnlineStatus(v),
            ),

            const SizedBox(height: 16),

            // Operational Details (distinct from Profile Page)
            PartnerSectionCard(
              icon: Icons.tune_rounded,
              title: 'Facility & Capacity',
              badge: 'OPERATIONS',
              children: [
                PartnerLabeledField(
                  label: 'FACILITY ADDRESS',
                  controller: _addressCtrl,
                  icon: Icons.location_on_outlined,
                  hintText: profile.address.isNotEmpty
                      ? profile.address
                      : 'Enter street / workshop address',
                  maxLines: 2,
                ),
                const SizedBox(height: 12),
                PartnerLabeledField(
                  label: 'SIMPLE DIRECTIONS / LANDMARK (SHOWN TO DRIVERS)',
                  controller: _landmarkCtrl,
                  icon: Icons.explore_outlined,
                  hintText: profile.landmark.isNotEmpty
                      ? profile.landmark
                      : 'e.g. Next to Uno Supermarket, behind gas station',
                  maxLines: 2,
                ),
                const SizedBox(height: 12),
                PartnerOperatingHoursPicker(
                  label: 'SERVICE OPERATING HOURS',
                  initialValue: _operatingHours,
                  onChanged: (val) => _operatingHours = val,
                ),
                if (isScanner) ...[
                  const SizedBox(height: 12),
                  PartnerLabeledField(
                    label: 'DIAGNOSTIC SCAN PRICE (DZD)',
                    controller: _scannerRateCtrl,
                    icon: Icons.payments_outlined,
                    hintText: profile.scannerDiagnosticRate > 0
                        ? '${profile.scannerDiagnosticRate.toStringAsFixed(0)} DZD'
                        : 'e.g. 2500',
                    keyboardType: TextInputType.number,
                  ),
                ],
                const SizedBox(height: 14),
                PartnerStepperRow(
                  headerLabel: isScanner
                      ? 'ACTIVE DIAGNOSTIC BAYS'
                      : 'ACTIVE OIL SERVICE BAYS',
                  valueLabel: isScanner
                      ? '$_activeBays Diagnostic Bays'
                      : '$_activeBays Oil Service Bays',
                  icon: isScanner
                      ? Icons.document_scanner_outlined
                      : Icons.oil_barrel_outlined,
                  count: _activeBays,
                  min: 1,
                  max: 16,
                  onDecrement: () => setState(() => _activeBays--),
                  onIncrement: () => setState(() => _activeBays++),
                ),
                if (!isScanner) ...[
                  const SizedBox(height: 14),
                  PartnerStepperRow(
                    headerLabel: 'MAX BOOKINGS PER DAY (NEXT ORDERS)',
                    valueLabel: '$_maxDailyCapacity bookings / day',
                    icon: Icons.speed_rounded,
                    count: _maxDailyCapacity,
                    min: 1,
                    max: 100,
                    onDecrement: () => setState(() => _maxDailyCapacity--),
                    onIncrement: () => setState(() => _maxDailyCapacity++),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Applies only to new incoming bookings; existing booked days remain unaffected.',
                    style: TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 11,
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  height: 46,
                  child: ElevatedButton.icon(
                    onPressed: _saving ? null : _saveInfo,
                    icon: const Icon(Icons.save_outlined, size: 18),
                    label: Text(
                      _saving ? 'Saving...' : 'Save Settings',
                      style: const TextStyle(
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
              ],
            ),

            const SizedBox(height: 14),
            const Center(
              child: Text(
                'Name, phone, photo, password & sign out are in your Profile.',
                style: TextStyle(
                  color: AppColors.textMuted,
                  fontSize: 11,
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
