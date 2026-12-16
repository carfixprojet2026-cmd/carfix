import 'package:flutter/material.dart';
import 'package:carfix/core/constants/app_colors.dart';
import 'package:carfix/core/screens/notifications_screen.dart';
import 'package:carfix/core/services/user_session.dart';
import 'package:carfix/features/client/presentation/screens/client_profile_screen.dart';
import 'package:carfix/features/client/presentation/widgets/safe_avatar.dart';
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
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const NotificationsScreen(),
                    ),
                  );
                },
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
              AnimatedBuilder(
                animation: UserSession.instance,
                builder: (context, _) {
                  final session = UserSession.instance;
                  final avatarUrl = (session.avatarUrl != null &&
                          session.avatarUrl!.isNotEmpty)
                      ? session.avatarUrl
                      : profile.logoUrl;
                  return SafeAvatar(
                    size: 36,
                    initials: session.initials,
                    imageUrl: avatarUrl,
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const ClientProfileScreen(),
                        ),
                      );
                    },
                  );
                },
              ),
            ],
          ),
        );
      },
    );
  }
}
