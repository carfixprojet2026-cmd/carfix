import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/firebase_constants.dart';
import '../../../../core/services/user_session.dart';
import '../../../dashboard/presentation/screens/dashboard_screen.dart';
import '../../../garages/presentation/screens/garages_home_shell.dart';
import '../../../parts_shop/presentation/screens/parts_shop_settings_screen.dart';
import 'login_screen.dart';

class PendingApprovalScreen extends StatefulWidget {
  final String userId;
  final String email;
  final String fullName;
  final String role;
  final String? applicationId;
  final String initialStatus;

  const PendingApprovalScreen({
    super.key,
    required this.userId,
    required this.email,
    required this.fullName,
    required this.role,
    this.applicationId,
    this.initialStatus = 'pending',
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

  Widget _portalForRole() {
    switch (widget.role) {
      case FirebaseConstants.roleSparePartsDealer:
        return const PartsShopSettingsScreen();
      case FirebaseConstants.roleOilChangeGarage:
        return const GaragesHomeShell();
      case FirebaseConstants.roleScannerGarage:
        return const GaragesHomeShell(isScannerMode: true);
      default:
        return const DashboardScreen();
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
        final status =
            (data['status'] as String? ?? 'pending').toLowerCase();

        if (isActive || status == 'approved') {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              backgroundColor: AppColors.primaryOrange,
              content:
                  Text('Congratulations! Your account has been approved by admin.'),
            ),
          );
          Navigator.of(context).pushReplacement(
            MaterialPageRoute(builder: (_) => _portalForRole()),
          );
          return;
        } else if (status == 'rejected') {
          setState(() {
            _isChecking = false;
            _statusMessage =
                'Your partner application was rejected by admin.';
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
            'Status check completed. Please try again in a moment.';
      });
    }
  }

  Future<void> _signOutToLogin() async {
    try {
      await FirebaseAuth.instance.signOut();
    } catch (_) {}
    await UserSession.instance.clear();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      body: SafeArea(
        child: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
          stream: FirebaseFirestore.instance
              .collection(FirebaseConstants.colUsers)
              .doc(widget.userId)
              .snapshots(),
          builder: (context, snapshot) {
            final data = snapshot.data?.data();
            final isActive = data?[FirebaseConstants.fieldIsActive] == true;
            final status =
                (data?['status'] as String? ?? widget.initialStatus)
                    .toLowerCase();
            final isRejected = status == 'rejected';
            final isApproved = isActive || status == 'approved';

            final accentColor = isRejected
                ? AppColors.error
                : (isApproved ? AppColors.accentEmerald : AppColors.primaryOrange);

            final badgeIcon = isRejected
                ? Icons.cancel_rounded
                : (isApproved ? Icons.verified_rounded : Icons.hourglass_top);

            final statusLabel = isRejected
                ? 'STATUS: APPLICATION REJECTED'
                : (isApproved
                    ? 'STATUS: APPLICATION APPROVED'
                    : 'STATUS: PENDING ADMIN CONFIRMATION');

            final headline = isRejected
                ? 'Application Rejected'
                : (isApproved
                    ? 'Application Approved'
                    : 'Application Under Review');

            final subtitle = isRejected
                ? 'Unfortunately, your partner application was rejected by CARfix administration.'
                : (isApproved
                    ? 'Your partner facility has been verified. You can now enter your portal.'
                    : 'Your facility partner registration has been recorded and submitted to CARfix administrative review.');

            return Center(
              child: SingleChildScrollView(
                padding:
                    const EdgeInsets.symmetric(horizontal: 24.0, vertical: 24.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    // Top Status Badge
                    Container(
                      width: 80,
                      height: 80,
                      decoration: BoxDecoration(
                        color: accentColor.withValues(alpha: 0.12),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: accentColor.withValues(alpha: 0.5),
                          width: 1.5,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: accentColor.withValues(alpha: 0.3),
                            blurRadius: 28,
                            spreadRadius: 2,
                          ),
                        ],
                      ),
                      child: Icon(
                        badgeIcon,
                        color: accentColor,
                        size: 40,
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Status Chip
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 4),
                      decoration: BoxDecoration(
                        color: accentColor.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: accentColor.withValues(alpha: 0.4),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 7,
                            height: 7,
                            decoration: BoxDecoration(
                              color: accentColor,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            statusLabel,
                            style: TextStyle(
                              color: accentColor,
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.8,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),

                    Text(
                      headline,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),

                    Text(
                      subtitle,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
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

                    // Explanatory callout
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: isRejected
                            ? AppColors.error.withValues(alpha: 0.08)
                            : AppColors.surfaceContainerLow,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: isRejected
                              ? AppColors.error.withValues(alpha: 0.35)
                              : AppColors.borderSlate.withValues(alpha: 0.4),
                        ),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            isRejected
                                ? Icons.info_outline_rounded
                                : Icons.shield_outlined,
                            color: accentColor,
                            size: 18,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              isRejected
                                  ? 'Your facility did not pass administrative verification. Please contact support or sign out to submit a new application with updated details.'
                                  : 'Garage and parts supplier accounts undergo verification to ensure OEM compliance and service quality standards.',
                              style: const TextStyle(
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
                        style: TextStyle(
                          color: isRejected
                              ? AppColors.error
                              : AppColors.primaryTint,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],

                    const SizedBox(height: 24),

                    if (isApproved)
                      SizedBox(
                        width: double.infinity,
                        height: 48,
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.accentEmerald,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                          onPressed: () {
                            Navigator.of(context).pushReplacement(
                              MaterialPageRoute(
                                  builder: (_) => _portalForRole()),
                            );
                          },
                          icon: const Icon(Icons.arrow_forward_rounded,
                              size: 18),
                          label: const Text(
                            'ENTER PARTNER PORTAL',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 0.8,
                            ),
                          ),
                        ),
                      )
                    else
                      SizedBox(
                        width: double.infinity,
                        height: 48,
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: isRejected
                                ? AppColors.surfaceContainerHigh
                                : AppColors.primaryOrange,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                            elevation: isRejected ? 0 : 4,
                            shadowColor:
                                AppColors.primaryOrange.withValues(alpha: 0.4),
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

                    // Sign Out / Return to Sign In
                    TextButton(
                      onPressed: _signOutToLogin,
                      child: const Text(
                        'Sign Out & Return to Sign In',
                        style: TextStyle(
                          color: AppColors.textMuted,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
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
