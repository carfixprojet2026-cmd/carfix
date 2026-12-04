import 'package:material_ui/material_ui.dart';
import 'package:carfix/core/constants/app_colors.dart';
import 'package:carfix/core/theme/theme_controller.dart';
import 'package:carfix/features/auth/presentation/screens/login_screen.dart';
import 'package:carfix/features/parts_shop/data/models/parts_shop_model.dart';
import 'package:carfix/features/parts_shop/data/models/shop_part_listing_model.dart';
import 'package:carfix/features/parts_shop/data/services/parts_shop_service.dart';
import 'package:carfix/features/parts_shop/data/services/shop_inventory_service.dart';
import 'package:carfix/features/parts_shop/presentation/widgets/edit_price_dialog.dart';
import 'package:carfix/features/parts_shop/presentation/widgets/link_master_part_sheet.dart';
import 'package:carfix/features/parts_shop/presentation/widgets/parts_shop_bottom_nav.dart';

class MyPartsScreen extends StatefulWidget {
  const MyPartsScreen({super.key});

  @override
  State<MyPartsScreen> createState() => _MyPartsScreenState();
}

class _MyPartsScreenState extends State<MyPartsScreen> {
  final ShopInventoryService _inventoryService = ShopInventoryService();
  final PartsShopService _shopService = PartsShopService();

  String _stockFilter = 'all'; // 'all' | 'in_stock' | 'out_of_stock'

  String _formatPrice(double value) {
    final fixed = value.toStringAsFixed(2);
    final parts = fixed.split('.');
    final intPart = parts[0].replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
      (match) => '${match[1]},',
    );
    return '\$$intPart.${parts[1]}';
  }

  String _computeAvgMarkup(List<ShopPartListingModel> listings) {
    double totalPct = 0;
    int count = 0;
    for (final item in listings) {
      final msrp = item.msrpPrice;
      if (msrp != null && msrp > 0) {
        totalPct += ((item.retailPrice - msrp) / msrp) * 100.0;
        count++;
      }
    }
    if (count == 0) return '+0%';
    final avg = (totalPct / count).round();
    return avg >= 0 ? '+$avg%' : '$avg%';
  }

  void _cycleFilter() {
    setState(() {
      if (_stockFilter == 'all') {
        _stockFilter = 'in_stock';
      } else if (_stockFilter == 'in_stock') {
        _stockFilter = 'out_of_stock';
      } else {
        _stockFilter = 'all';
      }
    });
    final label = _stockFilter == 'all'
        ? 'Showing All Listed Parts'
        : (_stockFilter == 'in_stock'
            ? 'Showing In-Stock Only'
            : 'Showing Out-of-Stock Only');
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(label),
        duration: const Duration(seconds: 1),
      ),
    );
  }

  void _showShopAvatarMenu(PartsShopModel shop) {
    final themeController = ThemeController.instance;
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surfaceContainerHigh,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.borderSlate,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: AppColors.surfaceContainerLowest,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: AppColors.primaryOrange.withValues(alpha: 0.4),
                      ),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: shop.logoUrl != null
                        ? Image.network(
                            shop.logoUrl!,
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) =>
                                const Icon(Icons.storefront,
                                    color: AppColors.primaryOrange),
                          )
                        : const Icon(Icons.storefront,
                            color: AppColors.primaryOrange),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          shop.shopName,
                          style: const TextStyle(
                            color: AppColors.onSurface,
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          shop.accountEmail,
                          style: const TextStyle(
                            color: AppColors.textMuted,
                            fontSize: 12,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              const Divider(color: AppColors.borderSlate),
              AnimatedBuilder(
                animation: themeController,
                builder: (context, _) {
                  final isDark = themeController.isDarkMode;
                  return ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(
                      isDark
                          ? Icons.dark_mode_outlined
                          : Icons.light_mode_outlined,
                      color: AppColors.primaryOrange,
                    ),
                    title: Text(
                      isDark ? 'Dark Obsidian Theme' : 'Light Precision Theme',
                      style: const TextStyle(
                        color: AppColors.onSurface,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    trailing: Switch(
                      value: isDark,
                      activeThumbColor: AppColors.primaryOrange,
                      activeTrackColor:
                          AppColors.primaryOrange.withValues(alpha: 0.3),
                      onChanged: (val) => themeController.setDarkMode(val),
                    ),
                  );
                },
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    side: BorderSide(
                        color: AppColors.error.withValues(alpha: 0.4)),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10)),
                  ),
                  onPressed: () {
                    Navigator.of(ctx).pop();
                    Navigator.of(context).pushAndRemoveUntil(
                      MaterialPageRoute(builder: (_) => const LoginScreen()),
                      (route) => false,
                    );
                  },
                  icon: const Icon(Icons.logout,
                      color: AppColors.error, size: 18),
                  label: const Text(
                    'Log Out from Parts Portal',
                    style: TextStyle(
                        color: AppColors.error, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<PartsShopModel>(
      stream: _shopService.getShopStream(),
      initialData: PartsShopModel.defaultSeed(),
      builder: (context, shopSnap) {
        final shop = shopSnap.data ?? PartsShopModel.defaultSeed();

        return StreamBuilder<List<ShopPartListingModel>>(
          stream: _inventoryService.getShopListingsStream(),
          builder: (context, listingsSnap) {
            final allListings = listingsSnap.data ?? [];
            final activeCount = allListings.where((l) => l.isInStock).length;
            final avgMarkup = _computeAvgMarkup(allListings);
            final linkedMasterIds =
                allListings.map((l) => l.masterPartId).toSet();

            final visibleListings = allListings.where((item) {
              if (_stockFilter == 'in_stock') return item.isInStock;
              if (_stockFilter == 'out_of_stock') return !item.isInStock;
              return true;
            }).toList();

            return Scaffold(
              backgroundColor: AppColors.surface,
              appBar: _buildAppBar(shop),
              body: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                    horizontal: 16.0, vertical: 12.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Live Sync Bar / Shop Diagnostic Status
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 9),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceContainer,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Row(
                              children: [
                                Container(
                                  width: 8,
                                  height: 8,
                                  decoration: BoxDecoration(
                                    color: AppColors.primaryOrange,
                                    shape: BoxShape.circle,
                                    boxShadow: [
                                      BoxShadow(
                                        color: AppColors.primaryOrange
                                            .withValues(alpha: 0.7),
                                        blurRadius: 6,
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                const Flexible(
                                  child: Text(
                                    'AUTO-SYNCED WITH ADMIN CATALOG',
                                    style: TextStyle(
                                      color: AppColors.onSurface,
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: 0.8,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          const Text(
                            'v4.18 Master DB',
                            style: TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Screen Header Narrative
                    const Text(
                      'My Parts & Pricing',
                      style: TextStyle(
                        color: AppColors.onSurface,
                        fontSize: 22,
                        fontWeight: FontWeight.w600,
                        letterSpacing: -0.3,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Set your shop retail price for parts linked from the admin master catalog.',
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 13,
                        height: 1.35,
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Primary Catalog Action Button
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primaryOrange,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                          elevation: 4,
                          shadowColor:
                              AppColors.primaryOrange.withValues(alpha: 0.35),
                        ),
                        onPressed: () => LinkMasterPartSheet.show(
                          context,
                          service: _inventoryService,
                          alreadyLinkedMasterIds: linkedMasterIds,
                        ),
                        icon: const Icon(Icons.add_circle, size: 20),
                        label: const Text(
                          '+ ADD PART FROM CATALOG',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 0.6,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Metrics Grid (2 Cards)
                    Row(
                      children: [
                        Expanded(
                          child: _buildMetricTile(
                            label: 'ACTIVE SKUS',
                            value: activeCount.toString(),
                            unit: 'In-Stock',
                            unitColor: AppColors.primaryTint,
                            icon: Icons.inventory_outlined,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _buildMetricTile(
                            label: 'AVG MARKUP',
                            value: avgMarkup,
                            unit: 'vs MSRP',
                            unitColor: AppColors.textSecondary,
                            icon: Icons.trending_up,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),

                    // Section Header
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Row(
                            children: [
                              const Flexible(
                                child: Text(
                                  'Currently In Stock & Listed',
                                  style: TextStyle(
                                    color: AppColors.onSurface,
                                    fontSize: 17,
                                    fontWeight: FontWeight.w600,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: AppColors.surfaceContainerHigh,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  '${visibleListings.length} Parts Listed',
                                  style: const TextStyle(
                                    color: AppColors.primaryTint,
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        InkWell(
                          onTap: _cycleFilter,
                          borderRadius: BorderRadius.circular(8),
                          child: Padding(
                            padding: const EdgeInsets.all(6.0),
                            child: Icon(
                              Icons.tune,
                              color: _stockFilter == 'all'
                                  ? AppColors.textSecondary
                                  : AppColors.primaryOrange,
                              size: 20,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    // Listed Parts Stream
                    if (listingsSnap.connectionState ==
                            ConnectionState.waiting &&
                        !listingsSnap.hasData) ...[
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 36.0),
                        child: Center(
                          child: CircularProgressIndicator(
                              color: AppColors.primaryOrange),
                        ),
                      ),
                    ] else if (visibleListings.isEmpty) ...[
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(28.0),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceContainerLow,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: AppColors.borderSlate.withValues(alpha: 0.4),
                          ),
                        ),
                        child: Column(
                          children: [
                            const Icon(Icons.inventory_2_outlined,
                                color: AppColors.textMuted, size: 38),
                            const SizedBox(height: 10),
                            Text(
                              allListings.isEmpty
                                  ? 'No catalog parts linked yet'
                                  : 'No parts match the selected filter',
                              style: const TextStyle(
                                color: AppColors.onSurface,
                                fontSize: 14.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              allListings.isEmpty
                                  ? 'Tap "+ ADD PART FROM CATALOG" above to select parts created by the Admin and set your retail price.'
                                  : 'Tap the filter icon above to view all parts.',
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: AppColors.textMuted,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ] else ...[
                      ListView.separated(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: visibleListings.length,
                        separatorBuilder: (context, index) =>
                            const SizedBox(height: 12),
                        itemBuilder: (context, index) {
                          return _buildPartListingCard(visibleListings[index]);
                        },
                      ),
                    ],

                    const SizedBox(height: 16),

                    // Bottom Policy Callout
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color:
                            AppColors.surfaceContainerHigh.withValues(alpha: 0.45),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 28,
                            height: 28,
                            decoration: BoxDecoration(
                              color: AppColors.primaryOrange
                                  .withValues(alpha: 0.2),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.info_outline,
                              color: AppColors.primaryOrange,
                              size: 17,
                            ),
                          ),
                          const SizedBox(width: 12),
                          const Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Walk-In & Reservation Policy',
                                  style: TextStyle(
                                    color: AppColors.onSurface,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                SizedBox(height: 3),
                                Text(
                                  'Prices displayed here reflect your final walk-in counter price. Parts held by clients are reserved for 7 days before returning to active inventory.',
                                  style: TextStyle(
                                    color: AppColors.textSecondary,
                                    fontSize: 12,
                                    height: 1.35,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
              bottomNavigationBar: PartsShopBottomNav(
                currentIndex: 2,
                pendingRequestsCount: shop.pendingRequestsCount,
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildMetricTile({
    required String label,
    required String value,
    required String unit,
    required Color unitColor,
    required IconData icon,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.borderSlate.withValues(alpha: 0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                label,
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.7,
                ),
              ),
              Icon(icon, color: AppColors.primaryTint, size: 16),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                value,
                style: const TextStyle(
                  color: AppColors.onSurface,
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  unit,
                  style: TextStyle(
                    color: unitColor,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPartListingCard(ShopPartListingModel listing) {
    final shortCat = listing.category.split(' ').first.toUpperCase();
    final subtitleText = [
      if (listing.fitment.isNotEmpty) listing.fitment,
      if (listing.position.isNotEmpty) listing.position,
      if (listing.partNumber.isNotEmpty) 'SKU: ${listing.partNumber}',
    ].join(' • ');

    return AnimatedOpacity(
      duration: const Duration(milliseconds: 200),
      opacity: listing.isInStock ? 1.0 : 0.45,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.surfaceContainerLow,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: AppColors.borderSlate.withValues(alpha: 0.45),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top Info & Thumbnail Row
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: AppColors.surfaceContainerHigh,
                              borderRadius: BorderRadius.circular(3),
                            ),
                            child: Text(
                              shortCat,
                              style: const TextStyle(
                                color: AppColors.primaryTint,
                                fontSize: 9.5,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 0.6,
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: AppColors.surfaceContainerHighest,
                              borderRadius: BorderRadius.circular(3),
                            ),
                            child: Text(
                              listing.specTag.toUpperCase(),
                              style: const TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: 9.5,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                          if (listing.isSpecialOrder)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: const Color(0xFF93000A)
                                    .withValues(alpha: 0.35),
                                borderRadius: BorderRadius.circular(3),
                              ),
                              child: const Text(
                                'Special Order',
                                style: TextStyle(
                                  color: AppColors.error,
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            )
                          else
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: AppColors.surfaceContainerHighest,
                                borderRadius: BorderRadius.circular(3),
                              ),
                              child: const Text(
                                'OEM+',
                                style: TextStyle(
                                  color: AppColors.primaryTint,
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        listing.partName,
                        style: const TextStyle(
                          color: AppColors.onSurface,
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (subtitleText.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          subtitleText,
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 12,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: AppColors.surfaceContainer,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: listing.imageUrl != null
                      ? Image.network(
                          listing.imageUrl!,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) =>
                              const Icon(
                            Icons.build,
                            color: AppColors.primaryOrange,
                            size: 24,
                          ),
                        )
                      : const Icon(
                          Icons.build,
                          color: AppColors.primaryOrange,
                          size: 24,
                        ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Pricing & Controls Row
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.surfaceContainer,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'SHOP RETAIL PRICE',
                          style: TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 9.5,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.7,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Wrap(
                          crossAxisAlignment: WrapCrossAlignment.end,
                          spacing: 4,
                          children: [
                            Text(
                              _formatPrice(listing.retailPrice),
                              style: const TextStyle(
                                color: AppColors.onSurface,
                                fontSize: 21,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.only(bottom: 3),
                              child: Text(
                                listing.isSpecialOrder
                                    ? '(Special Order)'
                                    : 'tax incl.',
                                style: TextStyle(
                                  color: listing.isSpecialOrder
                                      ? AppColors.error
                                      : AppColors.textSecondary,
                                  fontSize: 10.5,
                                  fontWeight: listing.isSpecialOrder
                                      ? FontWeight.w500
                                      : FontWeight.normal,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),

                  // Edit Price Button
                  InkWell(
                    onTap: () => EditPriceDialog.show(
                      context,
                      listing: listing,
                      service: _inventoryService,
                    ),
                    borderRadius: BorderRadius.circular(6),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 7),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceContainerHigh,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.edit,
                              color: AppColors.primaryTint, size: 15),
                          SizedBox(width: 4),
                          Text(
                            'Edit Price',
                            style: TextStyle(
                              color: AppColors.onSurface,
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),

                  // In-Stock Toggle
                  Switch(
                    value: listing.isInStock,
                    activeThumbColor: Colors.white,
                    activeTrackColor: AppColors.primaryOrange,
                    inactiveThumbColor: AppColors.textSecondary,
                    inactiveTrackColor: AppColors.surfaceContainerHighest,
                    onChanged: (val) async {
                      await _inventoryService.toggleStockStatus(
                          listing.id, val);
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            backgroundColor: AppColors.surfaceContainerHighest,
                            content: Text(
                              val
                                  ? '${listing.partName} restocked & active'
                                  : '${listing.partName} marked Out of Stock',
                              style:
                                  const TextStyle(color: AppColors.onSurface),
                            ),
                            duration: const Duration(seconds: 1),
                          ),
                        );
                      }
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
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
            'My Parts',
            style: TextStyle(
              color: AppColors.onSurface,
              fontSize: 19,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
      actions: [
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
        Padding(
          padding: const EdgeInsets.only(right: 16.0, left: 4.0),
          child: InkWell(
            onTap: () => _showShopAvatarMenu(shop),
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
