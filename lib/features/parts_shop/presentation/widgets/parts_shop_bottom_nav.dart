import 'package:flutter/material.dart';
import 'package:carfix/core/constants/app_colors.dart';
import 'package:carfix/features/parts_shop/data/services/part_holds_service.dart';
import 'package:carfix/features/parts_shop/presentation/screens/my_parts_screen.dart';
import 'package:carfix/features/parts_shop/presentation/screens/parts_shop_settings_screen.dart';
import 'package:carfix/features/parts_shop/presentation/screens/pickups_screen.dart';
import 'package:carfix/features/parts_shop/presentation/screens/requests_screen.dart';

class PartsShopBottomNav extends StatelessWidget {
  final int currentIndex;
  final int? pendingRequestsCount;
  final ValueChanged<int>? onTabSelected;

  const PartsShopBottomNav({
    super.key,
    required this.currentIndex,
    this.pendingRequestsCount,
    this.onTabSelected,
  });

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<int>(
      stream: PartHoldsService().getPendingCountStream(),
      initialData: pendingRequestsCount ?? 0,
      builder: (context, snapshot) {
        final liveCount = snapshot.hasData
            ? snapshot.data!
            : (pendingRequestsCount ?? 0);

        return Container(
          decoration: BoxDecoration(
            color: AppColors.surface.withValues(alpha: 0.95),
            border: Border(
              top: BorderSide(
                  color: AppColors.borderSlate.withValues(alpha: 0.6)),
            ),
          ),
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _buildItem(
                      context, 0, Icons.shopping_bag_outlined, 'Pickups'),
                  _buildItem(
                    context,
                    1,
                    Icons.assignment_turned_in_outlined,
                    'Requests',
                    badgeCount: liveCount,
                  ),
                  _buildItem(
                      context, 2, Icons.inventory_2_outlined, 'My Parts'),
                  _buildItem(context, 3, Icons.storefront, 'Settings'),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildItem(
    BuildContext context,
    int index,
    IconData icon,
    String label, {
    int badgeCount = 0,
  }) {
    final isSelected = currentIndex == index;
    final color = isSelected ? AppColors.primaryOrange : AppColors.textMuted;

    return Expanded(
      child: InkWell(
        onTap: () {
          if (index == currentIndex) return;
          if (onTabSelected != null) {
            onTabSelected!(index);
          } else if (index == 0) {
            Navigator.of(context).pushReplacement(
              MaterialPageRoute(builder: (_) => const PickupsScreen()),
            );
          } else if (index == 1) {
            Navigator.of(context).pushReplacement(
              MaterialPageRoute(builder: (_) => const RequestsScreen()),
            );
          } else if (index == 2) {
            Navigator.of(context).pushReplacement(
              MaterialPageRoute(builder: (_) => const MyPartsScreen()),
            );
          } else if (index == 3) {
            Navigator.of(context).pushReplacement(
              MaterialPageRoute(
                  builder: (_) => const PartsShopSettingsScreen()),
            );
          }
        },
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Icon(icon, color: color, size: 22),
                  if (badgeCount > 0)
                    Positioned(
                      top: -5,
                      right: -10,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 5, vertical: 1),
                        decoration: BoxDecoration(
                          color: AppColors.primaryOrange,
                          borderRadius: BorderRadius.circular(10),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.primaryOrange
                                  .withValues(alpha: 0.5),
                              blurRadius: 6,
                            ),
                          ],
                        ),
                        child: Text(
                          badgeCount.toString(),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 9.5,
                            fontWeight: FontWeight.bold,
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
                  fontSize: 10.5,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                ),
              ),
              if (isSelected) ...[
                const SizedBox(height: 3),
                Container(
                  width: 4,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.primaryOrange,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primaryOrange.withValues(alpha: 0.9),
                        blurRadius: 6,
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
