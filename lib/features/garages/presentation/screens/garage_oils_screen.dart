import 'package:flutter/material.dart';
import 'package:carfix/core/constants/app_colors.dart';
import 'package:carfix/features/garages/data/models/garage_models.dart';
import 'package:carfix/features/garages/data/services/garage_service.dart';
import 'package:carfix/features/oils_catalog/data/models/oil_formula_model.dart';
import 'package:carfix/features/oils_catalog/data/services/oils_catalog_service.dart';

class GarageOilsScreen extends StatelessWidget {
  final VoidCallback? onOpenSettings;

  const GarageOilsScreen({
    super.key,
    this.onOpenSettings,
  });

  static const List<GarageOilItemModel> _catalogTemplates = [
    GarageOilItemModel(
      id: 'cat_royal_purple_5w30',
      brand: 'ROYAL PURPLE',
      specBadge: 'Synerlec®',
      title: 'Royal Purple HMX 5W-30 Synthetic',
      viscosity: '5W-30',
      approvals: 'High Mileage API SP / ILSAC GF-6A',
      price: 92.0,
      priceNote: 'incl. filter',
      isEnabled: true,
    ),
    GarageOilItemModel(
      id: 'cat_shell_0w20',
      brand: 'SHELL',
      specBadge: 'PurePlus',
      title: 'Shell Helix Ultra 0W-20',
      viscosity: '0W-20',
      approvals: 'API SP • ACEA C5 Low SAPS',
      price: 84.0,
      priceNote: 'incl. filter',
      isEnabled: true,
    ),
    GarageOilItemModel(
      id: 'cat_amsoil_5w40',
      brand: 'AMSOIL',
      specBadge: 'Euro Formula',
      title: 'AMSOIL European Car 5W-40',
      viscosity: '5W-40',
      approvals: 'VW 502.00 / 505.00, BMW LL-01',
      price: 105.0,
      priceNote: 'premium',
      isEnabled: true,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final service = GarageService.instance;
    return AnimatedBuilder(
      animation: service,
      builder: (context, _) {
        final oils = service.oils;

        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
          children: [
            // Top Roster Label & Auto-Synced Pill
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'WORKSHOP FLUIDS ROSTER',
                  style: TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.0,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: AppColors.borderSlate.withValues(alpha: 0.7),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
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
                        'Auto-Synced',
                        style: TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            const Text(
              'My Oil Inventory & Rates',
              style: TextStyle(
                color: Colors.white,
                fontSize: 22,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.3,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Set service labor plus fluid markup rates across client bookings.',
              style: TextStyle(
                color: AppColors.textMuted,
                fontSize: 12.5,
                height: 1.35,
              ),
            ),

            const SizedBox(height: 16),

            // Add Oil from Catalog CTA
            SizedBox(
              width: double.infinity,
              height: 46,
              child: ElevatedButton.icon(
                onPressed: () => _showAddOilSheet(context, oils),
                icon: const Icon(Icons.add_circle_outline_rounded, size: 19),
                label: const Text(
                  'ADD OIL FROM CATALOG',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.7,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryOrange,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),

            const SizedBox(height: 20),

            // Section Header
            Row(
              children: [
                const Icon(
                  Icons.hourglass_bottom_rounded,
                  color: AppColors.primaryOrange,
                  size: 18,
                ),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'Currently Offered by Garage',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: AppColors.borderSlate.withValues(alpha: 0.6),
                    ),
                  ),
                  child: Text(
                    '${oils.length} Formulas',
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
      
            const SizedBox(height: 14),

            ...oils.map(
              (oil) => Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: _buildOilCard(context, oil),
              ),
            ),

            const SizedBox(height: 4),

            // Info Footer
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.surfaceContainerLow,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: AppColors.borderSlate.withValues(alpha: 0.6),
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.info_outline_rounded,
                    color: AppColors.textMuted,
                    size: 18,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Wrap(
                      children: [
                        const Text(
                          'Prices displayed here reflect your final charged rate during booking appointments. To adjust standard oil filter or recycling fee surcharges, visit ',
                          style: TextStyle(
                            color: AppColors.textMuted,
                            fontSize: 12,
                            height: 1.4,
                          ),
                        ),
                        GestureDetector(
                          onTap: onOpenSettings,
                          child: const Text(
                            'Shop Settings.',
                            style: TextStyle(
                              color: AppColors.primaryTint,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              height: 1.4,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildOilCard(BuildContext context, GarageOilItemModel oil) {
    final isPremium = oil.priceNote.toLowerCase().contains('premium');

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: oil.isEnabled
              ? AppColors.borderSlate.withValues(alpha: 0.7)
              : AppColors.borderSlate.withValues(alpha: 0.35),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top Row: Brand Pill + Spec + Switch
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.surfaceContainerHigh,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  oil.brand,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                width: 5,
                height: 5,
                decoration: const BoxDecoration(
                  color: AppColors.primaryOrange,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  oil.specBadge,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Switch(
                value: oil.isEnabled,
                onChanged: (val) {
                  GarageService.instance.toggleOilItem(oil.id, val);
                },
                activeThumbColor: Colors.white,
                activeTrackColor: AppColors.primaryOrange,
                inactiveThumbColor: AppColors.textMuted,
                inactiveTrackColor: AppColors.surfaceContainerHigh,
                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            oil.title,
            style: TextStyle(
              color: oil.isEnabled ? Colors.white : AppColors.textMuted,
              fontSize: 16.5,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            'Viscosity: ${oil.viscosity} • ${oil.approvals}',
            style: const TextStyle(
              color: AppColors.textMuted,
              fontSize: 12,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'GARAGE SERVICE PRICE',
                      style: TextStyle(
                        color: AppColors.textMuted,
                        fontSize: 9.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.7,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Text(
                          '${oil.price.toStringAsFixed(0)} DZD',
                          style: TextStyle(
                            color: isPremium
                                ? AppColors.primaryOrange
                                : Colors.white,
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          oil.priceNote,
                          style: const TextStyle(
                            color: AppColors.textMuted,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              OutlinedButton.icon(
                onPressed: () => _showEditPriceDialog(context, oil),
                icon: const Icon(
                  Icons.edit_outlined,
                  size: 14,
                  color: AppColors.primaryTint,
                ),
                label: const Text(
                  'Edit Price',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                style: OutlinedButton.styleFrom(
                  backgroundColor: AppColors.surfaceContainer,
                  side: BorderSide(
                    color: AppColors.borderSlate.withValues(alpha: 0.7),
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 9,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _showEditPriceDialog(BuildContext context, GarageOilItemModel oil) {
    final controller = TextEditingController(text: oil.price.toStringAsFixed(2));
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surfaceContainerLow,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          'Edit Rate • ${oil.brand}',
          style: const TextStyle(
            color: Colors.white,
            fontSize: 16,
            fontWeight: FontWeight.w800,
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              oil.title,
              style: const TextStyle(color: AppColors.textMuted, fontSize: 12.5),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: controller,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              style: const TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
              decoration: InputDecoration(
                prefixText: 'DZD ',
                prefixStyle: const TextStyle(
                  color: AppColors.primaryOrange,
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
                filled: true,
                fillColor: AppColors.surfaceCharcoal,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(color: AppColors.borderSlate),
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text(
              'Cancel',
              style: TextStyle(color: AppColors.textMuted),
            ),
          ),
          ElevatedButton(
            onPressed: () {
              final parsed = double.tryParse(controller.text.trim());
              if (parsed != null && parsed > 0) {
                GarageService.instance.updateOilPrice(oil.id, parsed);
                Navigator.pop(ctx);
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryOrange,
              foregroundColor: Colors.white,
            ),
            child: const Text('Save Rate'),
          ),
        ],
      ),
    );
  }

  void _showAddOilSheet(
    BuildContext context,
    List<GarageOilItemModel> currentOils,
  ) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surfaceContainerLow,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => StreamBuilder<List<OilFormulaModel>>(
        stream: OilsCatalogService().getAllFormulasStream(),
        builder: (context, snapshot) {
          final firebaseTemplates = (snapshot.data ?? []).map((f) => GarageOilItemModel(
                id: f.id,
                brand: f.brandName.toUpperCase(),
                specBadge: f.categoryTag,
                title: f.title,
                viscosity: f.viscosity,
                approvals: f.oemSpecs,
                price: 89.0,
                priceNote: 'incl. filter',
                isEnabled: true,
              ));
          final pool = firebaseTemplates.isNotEmpty ? firebaseTemplates.toList() : _catalogTemplates;
          final available = pool.where(
            (c) => !currentOils.any((o) => o.id == c.id || o.title.toLowerCase() == c.title.toLowerCase()),
          ).toList();

          return SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Add Oil from Master Catalog',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Select a verified formula to offer in your garage.',
                style: TextStyle(color: AppColors.textMuted, fontSize: 12),
              ),
              const SizedBox(height: 16),
              if (available.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 16),
                  child: Center(
                    child: Text(
                      'All catalog formulas are already in your inventory.',
                      style: TextStyle(color: AppColors.textMuted),
                    ),
                  ),
                )
              else
                ...available.map(
                  (item) => Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceContainer,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: AppColors.borderSlate.withValues(alpha: 0.6),
                      ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${item.brand} • ${item.viscosity}',
                                style: const TextStyle(
                                  color: AppColors.primaryTint,
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                item.title,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                        ElevatedButton(
                          onPressed: () {
                            GarageService.instance.addOilFromCatalog(item);
                            Navigator.pop(ctx);
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primaryOrange,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(horizontal: 14),
                          ),
                          child: const Text('Add'),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      );
        },
      ),
    );
  }
}
