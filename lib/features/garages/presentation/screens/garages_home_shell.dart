import 'package:flutter/material.dart';
import 'package:carfix/core/constants/app_colors.dart';
import 'package:carfix/features/garages/data/services/garage_service.dart';
import 'package:carfix/features/garages/presentation/screens/garage_oils_screen.dart';
import 'package:carfix/features/garages/presentation/screens/garage_requests_screen.dart';
import 'package:carfix/features/garages/presentation/screens/garage_scanners_screen.dart';
import 'package:carfix/features/garages/presentation/screens/garage_schedule_screen.dart';
import 'package:carfix/features/garages/presentation/screens/garage_settings_screen.dart';
import 'package:carfix/features/garages/presentation/widgets/garage_top_bar.dart';

class GaragesHomeShell extends StatefulWidget {
  final int initialTabIndex;
  final bool isScannerMode;

  const GaragesHomeShell({
    super.key,
    this.initialTabIndex = 0,
    this.isScannerMode = false,
  });

  @override
  State<GaragesHomeShell> createState() => _GaragesHomeShellState();
}

class _GaragesHomeShellState extends State<GaragesHomeShell> {
  late int _currentIndex;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialTabIndex;
    GarageService.instance.syncWithFirestore();
  }

  void _selectTab(int index) {
    setState(() => _currentIndex = index);
  }

  @override
  Widget build(BuildContext context) {
    final service = GarageService.instance;

    return Scaffold(
      backgroundColor: AppColors.surface,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            GarageTopBar(
              onOpenSettings: () => _selectTab(3),
              isScannerMode: widget.isScannerMode,
            ),
            Expanded(
              child: IndexedStack(
                index: _currentIndex,
                children: [
                  GarageScheduleScreen(isScannerMode: widget.isScannerMode),
                  const GarageRequestsScreen(),
                  widget.isScannerMode
                      ? GarageScannersScreen(onOpenSettings: () => _selectTab(3))
                      : GarageOilsScreen(onOpenSettings: () => _selectTab(3)),
                  const GarageSettingsScreen(),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: AnimatedBuilder(
        animation: service,
        builder: (context, _) {
          final pendingCount = service.pendingRequests.length;
          return Container(
            decoration: BoxDecoration(
              color: AppColors.surfaceContainerLowest,
              border: Border(
                top: BorderSide(
                  color: AppColors.borderSlate.withValues(alpha: 0.55),
                ),
              ),
            ),
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _buildNavItem(
                      index: 0,
                      icon: Icons.calendar_today_outlined,
                      activeIcon: Icons.calendar_month_rounded,
                      label: 'SCHEDULE',
                    ),
                    _buildNavItem(
                      index: 1,
                      icon: Icons.check_circle_outline_rounded,
                      activeIcon: Icons.check_circle_rounded,
                      label: 'REQUESTS',
                      badgeCount: pendingCount,
                    ),
                    _buildNavItem(
                      index: 2,
                      icon: widget.isScannerMode
                          ? Icons.qr_code_scanner_outlined
                          : Icons.water_drop_outlined,
                      activeIcon: widget.isScannerMode
                          ? Icons.qr_code_scanner_rounded
                          : Icons.water_drop_rounded,
                      label: widget.isScannerMode ? 'SCANNERS' : 'MY OILS',
                    ),
                    _buildNavItem(
                      index: 3,
                      icon: Icons.storefront_outlined,
                      activeIcon: Icons.storefront_rounded,
                      label: 'SETTINGS',
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildNavItem({
    required int index,
    required IconData icon,
    required IconData activeIcon,
    required String label,
    int badgeCount = 0,
  }) {
    final isSelected = _currentIndex == index;
    final color = isSelected ? AppColors.primaryOrange : AppColors.textMuted;

    return Expanded(
      child: InkWell(
        onTap: () => _selectTab(index),
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Icon(
                    isSelected ? activeIcon : icon,
                    color: color,
                    size: 22,
                  ),
                  if (badgeCount > 0)
                    Positioned(
                      top: -5,
                      right: -10,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 5,
                          vertical: 1,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.primaryOrange,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          '$badgeCount',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 9.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                label,
                style: TextStyle(
                  color: color,
                  fontSize: 10,
                  fontWeight: isSelected ? FontWeight.w800 : FontWeight.w700,
                  letterSpacing: 0.4,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
