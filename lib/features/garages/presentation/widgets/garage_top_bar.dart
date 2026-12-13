import 'package:flutter/material.dart';
import 'package:carfix/core/constants/app_colors.dart';
import 'package:carfix/features/client/presentation/screens/client_profile_screen.dart';
import 'package:carfix/features/garages/data/services/garage_service.dart';

class GarageTopBar extends StatelessWidget {
  final VoidCallback? onOpenSettings;
  final bool isScannerMode;

  const GarageTopBar({
    super.key,
    this.onOpenSettings,
    this.isScannerMode = false,
  });

  @override
  Widget build(BuildContext context) {
    final service = GarageService.instance;
    return AnimatedBuilder(
      animation: service,
      builder: (context, _) {
        final profile = service.profile;
        final pendingCount = service.pendingRequests.length;

        return Container(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          decoration: BoxDecoration(
            color: AppColors.surface,
            border: Border(
              bottom: BorderSide(
                color: AppColors.borderSlate.withValues(alpha: 0.45),
              ),
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        RichText(
                          text: const TextSpan(
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 0.6,
                            ),
                            children: [
                              TextSpan(
                                text: 'CAR FIX ',
                                style: TextStyle(color: Colors.white),
                              ),
                              TextSpan(
                                text: '/ ',
                                style: TextStyle(color: AppColors.primaryOrange),
                              ),
                              TextSpan(
                                text: 'GARAGE',
                                style: TextStyle(color: Colors.white),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: profile.isOnline
                                ? AppColors.primaryOrange.withValues(alpha: 0.14)
                                : AppColors.surfaceContainerHigh,
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(
                              color: profile.isOnline
                                  ? AppColors.primaryOrange.withValues(alpha: 0.4)
                                  : AppColors.borderSlate,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 5,
                                height: 5,
                                decoration: BoxDecoration(
                                  color: profile.isOnline
                                      ? AppColors.primaryOrange
                                      : AppColors.textMuted,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 4),
                              Text(
                                profile.isOnline ? 'LIVE' : 'PAUSED',
                                style: TextStyle(
                                  color: profile.isOnline
                                      ? AppColors.primaryTint
                                      : AppColors.textMuted,
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.7,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${profile.garageName.toUpperCase()} • ${isScannerMode ? 'SCANNER' : 'OIL'}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.textMuted,
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.8,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              // Notification Bell
              InkWell(
                onTap: () => _showNotificationsSheet(context, pendingCount),
                borderRadius: BorderRadius.circular(10),
                child: Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: AppColors.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: AppColors.borderSlate.withValues(alpha: 0.7),
                    ),
                  ),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      const Icon(
                        Icons.notifications_none_rounded,
                        color: AppColors.onSurface,
                        size: 20,
                      ),
                      if (pendingCount > 0)
                        Positioned(
                          top: 8,
                          right: 9,
                          child: Container(
                            width: 7,
                            height: 7,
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
              const SizedBox(width: 8),
              // Profile Avatar Pill -> opens shared Account Profile screen
              InkWell(
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const ClientProfileScreen(),
                    ),
                  );
                },
                borderRadius: BorderRadius.circular(18),
                child: Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: AppColors.primaryTint.withValues(alpha: 0.9),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: AppColors.primaryOrange.withValues(alpha: 0.45),
                    ),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: profile.logoUrl != null && profile.logoUrl!.isNotEmpty
                      ? Image.network(
                          profile.logoUrl!,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => const Icon(
                            Icons.person_outline_rounded,
                            color: AppColors.surfaceDark,
                            size: 19,
                          ),
                        )
                      : const Icon(
                          Icons.person_outline_rounded,
                          color: AppColors.surfaceDark,
                          size: 19,
                        ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _showNotificationsSheet(BuildContext context, int pendingCount) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surfaceContainerLow,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.notifications_active_rounded,
                    color: AppColors.primaryOrange,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  const Text(
                    'Station Alerts',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    '$pendingCount Pending',
                    style: const TextStyle(
                      color: AppColors.primaryOrange,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              if (GarageService.instance.pendingRequests.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 12),
                  child: Text(
                    'No pending booking requests right now.',
                    style: TextStyle(color: AppColors.textMuted, fontSize: 13),
                  ),
                )
              else
                ...GarageService.instance.pendingRequests.take(3).map(
                  (req) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _alertTile(
                      icon: req.serviceType == 'scanner_diagnosis'
                          ? Icons.qr_code_scanner_rounded
                          : Icons.water_drop_rounded,
                      title: req.serviceDetail,
                      subtitle: '${req.customerName} • ${req.vehicleName}',
                      time: req.scheduledTime,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _alertTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required String time,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainer,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.borderSlate.withValues(alpha: 0.5)),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AppColors.primaryOrange.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(9),
            ),
            child: Icon(icon, color: AppColors.primaryOrange, size: 18),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: const TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 11.5,
                  ),
                ),
              ],
            ),
          ),
          Text(
            time,
            style: const TextStyle(color: AppColors.textMuted, fontSize: 11),
          ),
        ],
      ),
    );
  }
}
