import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/firebase_constants.dart';
import '../../../dashboard/presentation/screens/dashboard_screen.dart';
import '../../../client/presentation/screens/client_home_shell.dart';
import '../../../parts_shop/presentation/screens/parts_shop_settings_screen.dart';
import '../../../garages/presentation/screens/garages_home_shell.dart';
import 'login_screen.dart';

class PendingApprovalScreen extends StatefulWidget {
  final String userId;
  final String email;
  final String fullName;
  final String role;
  final String? applicationId;

  const PendingApprovalScreen({
    super.key,
    required this.userId,
    required this.email,
    required this.fullName,
    required this.role,
    this.applicationId,
  });

  @override
  State<PendingApprovalScreen> createState() => _PendingApprovalScreenState();
}

class _PendingApprovalScreenState extends State<PendingApprovalScreen> {
  bool _isChecking = false;
  String? _statusMessage;

  String get _roleDisplayName {
    switch (widget.role) {
      case FirebaseConstants.roleOilChangeGarage:
        return 'Oil Change Certified Facility';
      case FirebaseConstants.roleScannerGarage:
        return 'Scanner Diagnostic Specialist';
      case FirebaseConstants.roleSparePartsDealer:
        return 'Spare Parts Distributor / Dealer';
      default:
        return 'Certified Network Partner';
    }
  }

  Future<void> _checkApprovalStatus() async {
    setState(() {
      _isChecking = true;
      _statusMessage = null;
    });

    try {
      final doc = await FirebaseFirestore.instance
          .collection(FirebaseConstants.colUsers)
          .doc(widget.userId)
          .get();

      if (!mounted) return;

      if (doc.exists) {
        final data = doc.data() ?? {};
        final isActive = data[FirebaseConstants.fieldIsActive] == true;
        final status = data['status'] as String? ?? 'pending';

        if (isActive || status == 'approved') {
          // Approved!
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              backgroundColor: AppColors.primaryOrange,
              content: Text('Congratulations! Your account has been approved by admin.'),
            ),
          );
          final nr = widget.role.trim().toLowerCase();
          Widget target;
          if (nr == FirebaseConstants.roleAdmin) {
            target = const DashboardScreen();
          } else if (nr == FirebaseConstants.roleSparePartsDealer) {
            target = const PartsShopSettingsScreen();
          } else if (nr == FirebaseConstants.roleScannerGarage || nr.contains('scanner')) {
            target = const GaragesHomeShell(isScannerMode: true);
          } else if (nr == FirebaseConstants.roleOilChangeGarage || nr.contains('garage') || nr.contains('oil')) {
            target = const GaragesHomeShell();
          } else {
            target = const ClientHomeShell();
          }
          Navigator.of(context).pushReplacement(
            MaterialPageRoute(builder: (_) => target),
          );
          return;
        } else if (status == 'rejected') {
          setState(() {
            _isChecking = false;
            _statusMessage =
                'Your partner application was not accepted at this time. Please contact admin@carfix.io.';
          });
          return;
        }
      }

      setState(() {
        _isChecking = false;
        _statusMessage =
            'Application is still awaiting review by CARfix administration.';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isChecking = false;
        _statusMessage =
            'Status check completed. Account is currently pending review.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 24.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // Top Glowing Hourglass / Shield Badge
                Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    color: AppColors.primaryOrange.withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: AppColors.primaryOrange.withValues(alpha: 0.5),
                      width: 1.5,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primaryOrange.withValues(alpha: 0.3),
                        blurRadius: 28,
                        spreadRadius: 2,
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.hourglass_top,
                    color: AppColors.primaryOrange,
                    size: 40,
                  ),
                ),
                const SizedBox(height: 20),

                // Status Chip
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.primaryOrange.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: AppColors.primaryOrange.withValues(alpha: 0.4),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 7,
                        height: 7,
                        decoration: const BoxDecoration(
                          color: AppColors.primaryOrange,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 6),
                      const Text(
                        'STATUS: PENDING ADMIN CONFIRMATION',
                        style: TextStyle(
                          color: AppColors.primaryOrange,
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.8,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                const Text(
                  'Application Under Review',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),

                const Text(
                  'Your facility partner registration has been recorded and submitted to CARfix administrative review.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 13,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 24),

                // Application Summary Card
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceContainer,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: AppColors.borderSlate.withValues(alpha: 0.5),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.35),
                        blurRadius: 14,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      _summaryRow('Applicant Name', widget.fullName),
                      const Divider(color: AppColors.borderSlate, height: 18),
                      _summaryRow('Registered Role', _roleDisplayName),
                      const Divider(color: AppColors.borderSlate, height: 18),
                      _summaryRow('Account Email', widget.email),
                      const Divider(color: AppColors.borderSlate, height: 18),
                      _summaryRow(
                        'Reference ID',
                        widget.applicationId ??
                            'CFX-${widget.userId.substring(0, widget.userId.length > 8 ? 8 : widget.userId.length).toUpperCase()}',
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Explanatory security callout
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: AppColors.borderSlate.withValues(alpha: 0.4),
                    ),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: const [
                      Icon(Icons.shield_outlined,
                          color: AppColors.primaryOrange, size: 18),
                      SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Driver accounts are activated instantly. Garage and parts supplier accounts undergo verification to ensure OEM compliance and telemetry standards.',
                          style: TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 11.5,
                            height: 1.35,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                if (_statusMessage != null) ...[
                  const SizedBox(height: 14),
                  Text(
                    _statusMessage!,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: AppColors.primaryTint,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],

                const SizedBox(height: 24),

                // Check Status Button
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primaryOrange,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      elevation: 4,
                      shadowColor: AppColors.primaryOrange.withValues(alpha: 0.4),
                    ),
                    onPressed: _isChecking ? null : _checkApprovalStatus,
                    child: _isChecking
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: const [
                              Icon(Icons.refresh, size: 18),
                              SizedBox(width: 8),
                              Text(
                                'CHECK APPROVAL STATUS',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                  letterSpacing: 0.8,
                                ),
                              ),
                            ],
                          ),
                  ),
                ),
                const SizedBox(height: 12),

                // Return to Sign In
                TextButton(
                  onPressed: () {
                    Navigator.of(context).pushReplacement(
                      MaterialPageRoute(builder: (_) => const LoginScreen()),
                    );
                  },
                  child: const Text(
                    'Return to Sign In',
                    style: TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 13,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _summaryRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(color: AppColors.textMuted, fontSize: 12),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.end,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}
