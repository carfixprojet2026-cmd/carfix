import 'package:flutter/material.dart';
import 'package:carfix/core/constants/app_colors.dart';
import 'package:carfix/features/parts_shop/data/models/part_hold_model.dart';
import 'package:carfix/features/parts_shop/data/models/parts_shop_model.dart';
import 'package:carfix/features/parts_shop/data/services/part_holds_service.dart';
import 'package:carfix/features/parts_shop/data/services/parts_shop_service.dart';
import 'package:carfix/features/parts_shop/presentation/widgets/parts_shop_app_bar.dart';
import 'package:carfix/features/parts_shop/presentation/widgets/parts_shop_bottom_nav.dart';

class RequestsScreen extends StatefulWidget {
  const RequestsScreen({super.key});

  @override
  State<RequestsScreen> createState() => _RequestsScreenState();
}

class _RequestsScreenState extends State<RequestsScreen> {
  final PartHoldsService _holdsService = PartHoldsService();
  final PartsShopService _shopService = PartsShopService();

  String _filterMode = 'all'; // 'all' | 'vip' | 'special'

  @override
  void initState() {
    super.initState();
    _holdsService.seedInitialHoldsIfEmpty();
  }

  String _timeAgo(DateTime dt) {
    final diff = DateTime.now().difference(dt);
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes} mins ago';
    if (diff.inHours < 24) {
      return '${diff.inHours} hour${diff.inHours == 1 ? '' : 's'} ago';
    }
    return '${diff.inDays} day${diff.inDays == 1 ? '' : 's'} ago';
  }

  void _cycleFilter() {
    const options = [
      ('all', 'All Requests', Icons.list_alt_rounded),
      ('vip', 'VIP Clients', Icons.star_outline_rounded),
      ('special', 'Special Order', Icons.build_circle_outlined),
    ];
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surfaceContainerHigh,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Filter Requests',
                    style: TextStyle(
                      color: AppColors.onSurface,
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
              ...options.map((opt) {
                final selected = _filterMode == opt.$1;
                return ListTile(
                  leading: Icon(
                    opt.$3,
                    color: selected
                        ? AppColors.primaryOrange
                        : AppColors.textSecondary,
                  ),
                  title: Text(
                    opt.$2,
                    style: TextStyle(
                      color: selected
                          ? AppColors.primaryOrange
                          : AppColors.onSurface,
                      fontWeight:
                          selected ? FontWeight.w700 : FontWeight.w500,
                    ),
                  ),
                  trailing: selected
                      ? const Icon(Icons.check, color: AppColors.primaryOrange)
                      : null,
                  onTap: () {
                    setState(() => _filterMode = opt.$1);
                    Navigator.of(ctx).pop();
                  },
                );
              }),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _confirmRequest(PartHoldModel req) async {
    try {
      await _holdsService.confirmRequest(req.id);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: AppColors.surfaceContainerHighest,
            content: Row(
              children: [
                const Icon(Icons.task_alt,
                    color: AppColors.primaryOrange, size: 18),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Confirmed & held for ${req.clientName}. Moved to Pickups!',
                    style: const TextStyle(color: AppColors.onSurface),
                  ),
                ),
              ],
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to confirm hold: $e')),
        );
      }
    }
  }

  Future<void> _declineRequest(PartHoldModel req) async {
    try {
      await _holdsService.declineRequest(req.id);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: AppColors.surfaceContainerHighest,
            content: Row(
              children: [
                const Icon(Icons.cancel, color: AppColors.error, size: 18),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Reservation declined for ${req.clientName}.',
                    style: const TextStyle(color: AppColors.onSurface),
                  ),
                ),
              ],
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to decline request: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<PartsShopModel>(
      stream: _shopService.getShopStream(),
      initialData: PartsShopModel.defaultSeed(),
      builder: (context, shopSnap) {
        final shop = shopSnap.data ?? PartsShopModel.defaultSeed();

        return StreamBuilder<List<PartHoldModel>>(
          stream: _holdsService.getPendingRequestsStream(),
          builder: (context, reqSnap) {
            final allPending = reqSnap.data ?? [];
            final filtered = allPending.where((r) {
              if (_filterMode == 'vip') {
                return r.clientTier.toUpperCase().contains('VIP');
              }
              if (_filterMode == 'special') {
                return r.stockBadge.toUpperCase().contains('SPECIAL');
              }
              return true;
            }).toList();

            return Scaffold(
              backgroundColor: AppColors.surface,
              appBar: PartsShopAppBar(title: 'Requests', shop: shop),
              body: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                    horizontal: 16.0, vertical: 12.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Header Section with Live Pending Badge & Filter
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Row(
                            children: [
                              const Flexible(
                                child: Text(
                                  'Hold Requests',
                                  style: TextStyle(
                                    color: AppColors.onSurface,
                                    fontSize: 22,
                                    fontWeight: FontWeight.bold,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 7, vertical: 3),
                                decoration: BoxDecoration(
                                  color: AppColors.primaryOrange
                                      .withValues(alpha: 0.15),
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
                                    const SizedBox(width: 5),
                                    Text(
                                      '${allPending.length} PENDING',
                                      style: const TextStyle(
                                        color: AppColors.primaryOrange,
                                        fontSize: 10,
                                        fontWeight: FontWeight.bold,
                                        letterSpacing: 0.6,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        InkWell(
                          onTap: _cycleFilter,
                          borderRadius: BorderRadius.circular(6),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 6),
                            decoration: BoxDecoration(
                              color: AppColors.surfaceContainerHigh,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.tune,
                                  color: _filterMode == 'all'
                                      ? AppColors.textSecondary
                                      : AppColors.primaryOrange,
                                  size: 16,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  _filterMode == 'all'
                                      ? 'Filter'
                                      : _filterMode.toUpperCase(),
                                  style: TextStyle(
                                    color: _filterMode == 'all'
                                        ? AppColors.textSecondary
                                        : AppColors.primaryOrange,
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Clients requesting 7-day part reservations from your inventory.',
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12.5,
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Telemetry Response Metric Card
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceContainerLow,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: AppColors.borderSlate.withValues(alpha: 0.45),
                        ),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              color: AppColors.primaryOrange
                                  .withValues(alpha: 0.18),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: const Icon(
                              Icons.bolt,
                              color: AppColors.primaryOrange,
                              size: 20,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      'AUTO-HOLD GUARANTEE',
                                      style: TextStyle(
                                        color: AppColors.primaryTint,
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.bold,
                                        letterSpacing: 0.8,
                                      ),
                                    ),
                                    Text(
                                      '99.2%',
                                      style: TextStyle(
                                        color: AppColors.onSurface,
                                        fontSize: 14.5,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                RichText(
                                  text: const TextSpan(
                                    style: TextStyle(
                                      color: AppColors.textSecondary,
                                      fontSize: 12,
                                      height: 1.35,
                                    ),
                                    children: [
                                      TextSpan(text: 'Shelve within '),
                                      TextSpan(
                                        text: '1 hour',
                                        style: TextStyle(
                                          color: AppColors.onSurface,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      TextSpan(
                                          text:
                                              ' to maintain 99.2% Shop Fulfillment Rating.'),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 10),
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(4),
                                  child: const LinearProgressIndicator(
                                    value: 0.992,
                                    minHeight: 4,
                                    backgroundColor:
                                        AppColors.surfaceContainerHighest,
                                    valueColor: AlwaysStoppedAnimation<Color>(
                                        AppColors.primaryOrange),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Request Cards Stream
                    if (reqSnap.connectionState == ConnectionState.waiting &&
                        !reqSnap.hasData) ...[
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 40.0),
                        child: Center(
                          child: CircularProgressIndicator(
                              color: AppColors.primaryOrange),
                        ),
                      ),
                    ] else if (filtered.isEmpty) ...[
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
                            const Icon(Icons.task_alt,
                                color: AppColors.primaryOrange, size: 38),
                            const SizedBox(height: 10),
                            const Text(
                              'No Pending Hold Requests',
                              style: TextStyle(
                                color: AppColors.onSurface,
                                fontSize: 15,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              allPending.isEmpty
                                  ? 'All customer reservation requests have been processed. Confirmed holds appear under Pickups.'
                                  : 'No pending requests match the active filter.',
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
                        itemCount: filtered.length,
                        separatorBuilder: (context, index) =>
                            const SizedBox(height: 14),
                        itemBuilder: (context, index) {
                          return _buildRequestCard(filtered[index]);
                        },
                      ),
                    ],
                    const SizedBox(height: 24),
                  ],
                ),
              ),
              bottomNavigationBar: PartsShopBottomNav(
                currentIndex: 1,
                pendingRequestsCount: allPending.length,
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildRequestCard(PartHoldModel req) {
    final isVip = req.clientTier.toUpperCase().contains('VIP');
    final isRepeat = req.clientTier.toUpperCase().contains('REPEAT');
    final isSpecial = req.stockBadge.toUpperCase().contains('SPECIAL');
    final isShelfReady = req.stockBadge.toUpperCase().contains('SHELF');

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainer,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.borderSlate.withValues(alpha: 0.45)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Client Header + Hold Total
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Initials Box
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: AppColors.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      req.initials,
                      style: const TextStyle(
                        color: AppColors.onSurface,
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  if (isVip)
                    Positioned(
                      bottom: -3,
                      right: -3,
                      child: Container(
                        width: 15,
                        height: 15,
                        decoration: const BoxDecoration(
                          color: AppColors.primaryOrange,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.star,
                            color: Colors.white, size: 10),
                      ),
                    ),
                ],
              ),
              const SizedBox(width: 10),

              // Client Name, Tier & Phone
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          req.clientName,
                          style: const TextStyle(
                            color: AppColors.onSurface,
                            fontSize: 14.5,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: isVip
                                ? AppColors.primaryOrange.withValues(alpha: 0.2)
                                : (isRepeat
                                    ? const Color(0xFF404755)
                                    : AppColors.surfaceContainerHighest),
                            borderRadius: BorderRadius.circular(3),
                          ),
                          child: Text(
                            req.clientTier.toUpperCase(),
                            style: TextStyle(
                              color: isVip
                                  ? AppColors.primaryOrange
                                  : AppColors.textSecondary,
                              fontSize: 9.5,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Row(
                      children: [
                        const Icon(Icons.call,
                            color: AppColors.textSecondary, size: 13),
                        const SizedBox(width: 4),
                        Flexible(
                          child: Text(
                            req.clientPhone,
                            style: const TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 12,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),

              // Hold Total
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  const Text(
                    'HOLD TOTAL',
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 9.5,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.7,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    PartsShopAppBar.formatCurrency(req.totalAmount),
                    style: const TextStyle(
                      color: AppColors.onSurface,
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Part & Vehicle Details Pill Box
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppColors.surfaceContainerLow,
              borderRadius: BorderRadius.circular(6),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Row(
                        children: [
                          const Icon(Icons.directions_car,
                              color: AppColors.primaryTint, size: 15),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              req.vehicleInfo,
                              style: const TextStyle(
                                color: AppColors.onSurface,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceContainerHigh,
                        borderRadius: BorderRadius.circular(3),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 5,
                            height: 5,
                            decoration: BoxDecoration(
                              color: isSpecial
                                  ? AppColors.primaryOrange
                                  : (isShelfReady
                                      ? AppColors.textSecondary
                                      : AppColors.primaryTint),
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            req.stockBadge,
                            style: TextStyle(
                              color: isShelfReady
                                  ? AppColors.textSecondary
                                  : AppColors.primaryTint,
                              fontSize: 9.5,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 0.4,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: AppColors.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: req.imageUrl != null
                          ? Image.network(
                              req.imageUrl!,
                              fit: BoxFit.cover,
                              errorBuilder: (context, error, stackTrace) =>
                                  const Icon(Icons.build,
                                      color: AppColors.primaryOrange, size: 20),
                            )
                          : const Icon(Icons.build,
                              color: AppColors.primaryOrange, size: 20),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            req.partName,
                            style: const TextStyle(
                              color: AppColors.onSurface,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'SKU: #${req.partNumber}',
                            style: const TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 11,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Row(
                            children: [
                              Icon(
                                isSpecial
                                    ? Icons.inventory_2_outlined
                                    : Icons.location_on,
                                color: isSpecial
                                    ? AppColors.textSecondary
                                    : AppColors.primaryOrange,
                                size: 12.5,
                              ),
                              const SizedBox(width: 4),
                              Flexible(
                                child: Text(
                                  req.binLocation,
                                  style: TextStyle(
                                    color: isSpecial
                                        ? AppColors.textSecondary
                                        : AppColors.primaryOrange,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w500,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),

          // Micro metadata
          Row(
            children: [
              const Icon(Icons.schedule,
                  color: AppColors.textSecondary, size: 13.5),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  'Requested ${_timeAgo(req.requestedAt)} • Needs hold for 7 days',
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Actions Row: Confirm & Hold Part + Call + Decline
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryOrange,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(6),
                    ),
                    elevation: 3,
                    shadowColor:
                        AppColors.primaryOrange.withValues(alpha: 0.35),
                  ),
                  onPressed: () => _confirmRequest(req),
                  icon: const Icon(Icons.check, size: 17),
                  label: const Text(
                    'Confirm & Hold Part',
                    style:
                        TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              InkWell(
                onTap: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content:
                          Text('Calling ${req.clientName}: ${req.clientPhone}'),
                    ),
                  );
                },
                borderRadius: BorderRadius.circular(6),
                child: Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: AppColors.surfaceContainerHigh,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: const Icon(Icons.phone,
                      color: AppColors.onSurface, size: 19),
                ),
              ),
              const SizedBox(width: 8),
              InkWell(
                onTap: () => _declineRequest(req),
                borderRadius: BorderRadius.circular(6),
                child: Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: AppColors.surfaceContainerHigh,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: const Icon(Icons.close,
                      color: AppColors.textSecondary, size: 19),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
