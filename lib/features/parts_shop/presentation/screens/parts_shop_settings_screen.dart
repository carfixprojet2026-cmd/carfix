import 'package:flutter/material.dart';
import 'package:carfix/core/constants/app_colors.dart';
import 'package:carfix/core/widgets/partner_settings_widgets.dart';
import 'package:carfix/features/client/presentation/screens/client_profile_screen.dart';
import 'package:carfix/features/parts_shop/data/models/parts_shop_model.dart';
import 'package:carfix/features/parts_shop/data/services/parts_shop_service.dart';
import 'package:carfix/features/parts_shop/presentation/widgets/parts_shop_bottom_nav.dart';

class PartsShopSettingsScreen extends StatefulWidget {
  const PartsShopSettingsScreen({super.key});

  @override
  State<PartsShopSettingsScreen> createState() =>
      _PartsShopSettingsScreenState();
}

class _PartsShopSettingsScreenState extends State<PartsShopSettingsScreen> {
  final PartsShopService _shopService = PartsShopService();

  final _addressController = TextEditingController();
  final _landmarkController = TextEditingController();
  String _operatingHours = 'Sat - Thu: 8:00 AM - 6:00 PM';

  int _holdBays = 8;
  bool _hasSeededForm = false;
  bool _isSavingInfo = false;
  bool _isTogglingStatus = false;

  @override
  void initState() {
    super.initState();
    _shopService.seedDefaultShopIfEmpty();
  }

  @override
  void dispose() {
    _addressController.dispose();
    _landmarkController.dispose();
    super.dispose();
  }

  void _syncControllersIfInitial(PartsShopModel shop) {
    if (_hasSeededForm) return;
    if (shop.id.isEmpty) return;
    _addressController.text = shop.address;
    _landmarkController.text = shop.landmark;
    _operatingHours = shop.operatingHours;
    _holdBays = shop.holdShelfBays.clamp(1, 32);
    _hasSeededForm = true;
  }

  Future<void> _saveCoreInfo(PartsShopModel shop) async {
    setState(() => _isSavingInfo = true);
    try {
      await _shopService.updateCoreInfo(
        shopName: shop.shopName,
        phone: shop.phone,
        address: _addressController.text.trim(),
        landmark: _landmarkController.text.trim(),
        operatingHours: _operatingHours,
        holdShelfBays: _holdBays,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            backgroundColor: AppColors.surfaceContainerHighest,
            content: Row(
              children: [
                Icon(Icons.check_circle,
                    color: AppColors.primaryOrange, size: 18),
                SizedBox(width: 8),
                Text(
                  'Shop profile & capacity saved to Firebase.',
                  style: TextStyle(color: AppColors.onSurface),
                ),
              ],
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to save shop info: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isSavingInfo = false);
    }
  }

  Future<void> _toggleStoreStatus(bool newValue) async {
    setState(() => _isTogglingStatus = true);
    try {
      await _shopService.toggleOnlineStatus(isOnline: newValue);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to update status: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isTogglingStatus = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<PartsShopModel>(
      stream: _shopService.getShopStream(),
      initialData: PartsShopModel.defaultSeed(),
      builder: (context, snapshot) {
        final shop = snapshot.data ?? PartsShopModel.defaultSeed();
        _syncControllersIfInitial(shop);

        return Scaffold(
          backgroundColor: AppColors.surface,
          appBar: _buildAppBar(shop),
          body: SingleChildScrollView(
            padding:
                const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Subheader Telemetry
                Row(
                  children: [
                    const Text(
                      'STORE TELEMETRY',
                      style: TextStyle(
                        color: AppColors.primaryTint,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.2,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: AppColors.primaryOrange.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 5,
                            height: 5,
                            decoration: const BoxDecoration(
                              color: AppColors.primaryOrange,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            shop.partnerTier,
                            style: const TextStyle(
                              color: AppColors.primaryOrange,
                              fontSize: 9.5,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 0.6,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                const Text(
                  'Parts Shop Profile & Settings',
                  style: TextStyle(
                    color: AppColors.onSurface,
                    fontSize: 22,
                    fontWeight: FontWeight.w600,
                    letterSpacing: -0.3,
                  ),
                ),
                const SizedBox(height: 16),

                // Store Status Card (Unified)
                PartnerStatusCard(
                  isOnline: shop.isOnline,
                  isLoading: _isTogglingStatus,
                  onlineTitle: 'Online & Receiving Part Holds',
                  offlineTitle: 'Offline • Holds Paused',
                  onlineSubtitle:
                      'Drivers can browse your inventory & reserve parts for pickup',
                  offlineSubtitle:
                      'Your parts shop is temporarily paused from new holds',
                  onToggle: _toggleStoreStatus,
                ),
                const SizedBox(height: 16),

                // Store Operational Settings (distinct from Profile Page)
                PartnerSectionCard(
                  icon: Icons.storefront_outlined,
                  title: 'Store & Pickup Capacity',
                  badge: 'OPERATIONS',
                  children: [
                    PartnerLabeledField(
                      label: 'STORE LOCATION & ADDRESS',
                      controller: _addressController,
                      icon: Icons.location_on_outlined,
                      hintText: 'Enter store street address',
                      maxLines: 2,
                    ),
                    const SizedBox(height: 12),
                    PartnerLabeledField(
                      label: 'SIMPLE DIRECTIONS / LANDMARK (FOR DRIVERS)',
                      controller: _landmarkController,
                      icon: Icons.explore_outlined,
                      hintText:
                          'e.g. Next to Uno Supermarket, opposite main mosque',
                      maxLines: 2,
                    ),
                    const SizedBox(height: 12),
                    PartnerOperatingHoursPicker(
                      label: 'STORE OPERATING HOURS',
                      initialValue: _operatingHours,
                      onChanged: (val) => _operatingHours = val,
                    ),
                    const SizedBox(height: 14),
                    PartnerStepperRow(
                      headerLabel: 'RESERVED HOLD SHELF BAYS',
                      valueLabel: '$_holdBays Hold Shelf Bays',
                      icon: Icons.inventory_2_outlined,
                      count: _holdBays,
                      min: 1,
                      max: 32,
                      onDecrement: () => setState(() => _holdBays--),
                      onIncrement: () => setState(() => _holdBays++),
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      height: 46,
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primaryOrange,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(11),
                          ),
                        ),
                        onPressed:
                            _isSavingInfo ? null : () => _saveCoreInfo(shop),
                        icon: _isSavingInfo
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(Icons.save_outlined, size: 18),
                        label: Text(
                          _isSavingInfo ? 'Saving...' : 'Save Settings',
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 14,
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
                const SizedBox(height: 20),
              ],
            ),
          ),
          bottomNavigationBar: PartsShopBottomNav(
            currentIndex: 3,
            pendingRequestsCount: shop.pendingRequestsCount,
          ),
        );
      },
    );
  }

  PreferredSizeWidget _buildAppBar(PartsShopModel shop) {
    return AppBar(
      backgroundColor: AppColors.surface.withValues(alpha: 0.95),
      elevation: 0,
      scrolledUnderElevation: 0,
      automaticallyImplyLeading: false,
      titleSpacing: 16,
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Flexible(
                child: Text(
                  'CAR FIX / PARTS SHOP',
                  style: TextStyle(
                    color: AppColors.primaryTint,
                    fontSize: 10.5,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0.9,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (shop.isVerified) ...[
                const SizedBox(width: 6),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
                  decoration: BoxDecoration(
                    color: AppColors.primaryOrange.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(3),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 5,
                        height: 5,
                        decoration: const BoxDecoration(
                          color: AppColors.primaryOrange,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 4),
                      const Text(
                        'VERIFIED SHOP',
                        style: TextStyle(
                          color: AppColors.primaryOrange,
                          fontSize: 9.5,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 2),
          const Text(
            'Settings',
            style: TextStyle(
              color: AppColors.onSurface,
              fontSize: 19,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
      actions: [
        // Notifications Bell
        IconButton(
          onPressed: () {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                    'You have ${shop.pendingRequestsCount} pending part hold requests.'),
              ),
            );
          },
          icon: Stack(
            clipBehavior: Clip.none,
            children: [
              const Icon(Icons.notifications_outlined,
                  color: AppColors.textSecondary, size: 22),
              if (shop.pendingRequestsCount > 0)
                Positioned(
                  top: 0,
                  right: 0,
                  child: Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: AppColors.primaryOrange,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.primaryOrange.withValues(alpha: 0.8),
                          blurRadius: 6,
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
        // Shop Profile Avatar
        Padding(
          padding: const EdgeInsets.only(right: 16.0, left: 4.0),
          child: InkWell(
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => const ClientProfileScreen(),
                ),
              );
            },
            borderRadius: BorderRadius.circular(18),
            child: Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: AppColors.surfaceContainerHigh,
                shape: BoxShape.circle,
                border: Border.all(
                  color: AppColors.primaryOrange.withValues(alpha: 0.4),
                ),
              ),
              clipBehavior: Clip.antiAlias,
              child: shop.logoUrl != null
                  ? Image.network(
                      shop.logoUrl!,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) => const Icon(
                          Icons.storefront,
                          color: AppColors.primaryOrange,
                          size: 18),
                    )
                  : const Icon(Icons.storefront,
                      color: AppColors.primaryOrange, size: 18),
            ),
          ),
        ),
      ],
    );
  }
}
