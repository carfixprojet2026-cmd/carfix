import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import 'garage_screen.dart';
import 'oil_change_garage_selection_screen.dart';
import 'scanner_garage_selection_screen.dart';
import 'find_parts_category_screen.dart';

class ClientHomeShell extends StatefulWidget {
  final int initialTabIndex;

  const ClientHomeShell({
    super.key,
    this.initialTabIndex = 0,
  });

  @override
  State<ClientHomeShell> createState() => _ClientHomeShellState();
}

class _ClientHomeShellState extends State<ClientHomeShell> {
  late int _currentIndex;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialTabIndex;
  }

  void _switchTab(int index) {
    setState(() => _currentIndex = index);
  }

  @override
  Widget build(BuildContext context) {
    final screens = [
      GarageScreen(
        onNavigateToOilChange: () => _switchTab(1),
        onNavigateToScanner: () => _switchTab(2),
        onNavigateToFindParts: () => _switchTab(3),
      ),
      OilChangeGarageSelectionScreen(
        onBack: () => _switchTab(0),
      ),
      ScannerGarageSelectionScreen(
        onBack: () => _switchTab(0),
      ),
      FindPartsCategoryScreen(
        onBack: () => _switchTab(0),
      ),
    ];

    return Scaffold(
      backgroundColor: AppColors.surface,
      body: IndexedStack(
        index: _currentIndex,
        children: screens,
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: AppColors.surfaceContainerLowest.withValues(alpha: 0.95),
          border: Border(
            top: BorderSide(
              color: AppColors.borderSlate.withValues(alpha: 0.5),
              width: 1,
            ),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.5),
              blurRadius: 20,
              offset: const Offset(0, -4),
            ),
          ],
        ),
        child: SafeArea(
          top: false,
          child: SizedBox(
            height: 64,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _navItem(
                  index: 0,
                  label: 'Garage',
                  icon: Icons.garage_outlined,
                  activeIcon: Icons.garage,
                ),
                _navItem(
                  index: 1,
                  label: 'Oil Change',
                  icon: Icons.water_drop_outlined,
                  activeIcon: Icons.water_drop,
                ),
                _navItem(
                  index: 2,
                  label: 'Scanner',
                  icon: Icons.document_scanner_outlined,
                  activeIcon: Icons.document_scanner,
                ),
                _navItem(
                  index: 3,
                  label: 'Find Parts',
                  icon: Icons.build_circle_outlined,
                  activeIcon: Icons.build_circle,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _navItem({
    required int index,
    required String label,
    required IconData icon,
    required IconData activeIcon,
  }) {
    final isSelected = _currentIndex == index;

    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () => _switchTab(index),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              isSelected ? activeIcon : icon,
              color: isSelected ? AppColors.primaryOrange : AppColors.textMuted,
              size: 24,
            ),
            const SizedBox(height: 3),
            Text(
              label.toUpperCase(),
              style: TextStyle(
                color: isSelected ? AppColors.primaryOrange : AppColors.textMuted,
                fontSize: 10,
                fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                letterSpacing: 0.6,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

