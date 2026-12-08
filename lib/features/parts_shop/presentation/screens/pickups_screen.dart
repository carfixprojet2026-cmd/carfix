import 'package:flutter/material.dart';
import 'package:carfix/core/constants/app_colors.dart';
import 'package:carfix/features/parts_shop/data/models/part_hold_model.dart';
import 'package:carfix/features/parts_shop/data/models/parts_shop_model.dart';
import 'package:carfix/features/parts_shop/data/services/part_holds_service.dart';
import 'package:carfix/features/parts_shop/data/services/parts_shop_service.dart';
import 'package:carfix/features/parts_shop/presentation/widgets/parts_shop_app_bar.dart';
import 'package:carfix/features/parts_shop/presentation/widgets/parts_shop_bottom_nav.dart';

class PickupsScreen extends StatefulWidget {
  const PickupsScreen({super.key});

  @override
  State<PickupsScreen> createState() => _PickupsScreenState();
}

class _PickupsScreenState extends State<PickupsScreen> {
  final PartHoldsService _holdsService = PartHoldsService();
  final PartsShopService _shopService = PartsShopService();

  DateTime _selectedDate = DateTime.now();

  @override
  void initState() {
    super.initState();
    _holdsService.seedInitialHoldsIfEmpty();
  }

  bool _isToday(DateTime d) {
    final now = DateTime.now();
    return d.year == now.year && d.month == now.month && d.day == now.day;
  }

  String _formatDateLabel(DateTime d) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    const weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    final now = DateTime.now();
    final tomorrow = now.add(const Duration(days: 1));
    final m = months[d.month - 1];
    if (_isToday(d)) return 'Today, $m ${d.day}';
    if (d.year == tomorrow.year &&
        d.month == tomorrow.month &&
        d.day == tomorrow.day) {
      return 'Tomorrow, $m ${d.day}';
    }
    return '${weekdays[d.weekday - 1]}, $m ${d.day}';
  }

  String _formatTime(DateTime? dt) {
    if (dt == null) return 'Just now';
    final hour12 = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
    final min = dt.minute.toString().padLeft(2, '0');
    final period = dt.hour >= 12 ? 'PM' : 'AM';
    return '$hour12:$min $period';
  }

  String _reservedAgoLabel(PartHoldModel hold) {
    final ref = hold.confirmedAt ?? hold.requestedAt;
    final days = DateTime.now().difference(ref).inDays;
    if (days <= 0) return 'Reserved today';
    if (days == 1) return 'Reserved 1 day ago';
    return 'Reserved $days days ago';
  }

  IconData _categoryIcon(String category) {
    final lower = category.toLowerCase();
    if (lower.contains('brake')) return Icons.album_outlined;
    if (lower.contains('hydraul')) return Icons.linear_scale;
    if (lower.contains('intake') || lower.contains('air')) return Icons.air;
    if (lower.contains('filter')) return Icons.filter_alt_outlined;
    return Icons.build_outlined;
  }

  Future<void> _selectDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: now.subtract(const Duration(days: 30)),
      lastDate: now.add(const Duration(days: 60)),
      builder: (context, child) {
        return Theme(
          data: ThemeData.dark().copyWith(
            colorScheme: const ColorScheme.dark(
              primary: AppColors.primaryOrange,
              onPrimary: Colors.white,
              surface: AppColors.surfaceContainerHigh,
              onSurface: AppColors.onSurface,
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null && mounted) {
      setState(() => _selectedDate = picked);
    }
  }

  Future<void> _markPickedUp(PartHoldModel hold) async {
    try {
      await _holdsService.markPickedUp(hold.id);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: AppColors.surfaceContainerHighest,
            content: Row(
              children: [
                const Icon(Icons.done_all,
                    color: AppColors.primaryOrange, size: 18),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Picked up & paid: ${hold.clientName} (${PartsShopAppBar.formatCurrency(hold.totalAmount)})',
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
          SnackBar(content: Text('Failed to mark picked up: $e')),
        );
      }
    }
  }

  Future<void> _undoPickup(PartHoldModel hold) async {
    try {
      await _holdsService.undoPickup(hold.id);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: AppColors.surfaceContainerHighest,
            content: Text(
              'Returned ${hold.partName} to Active Holds.',
              style: const TextStyle(color: AppColors.onSurface),
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to undo pickup: $e')),
        );
      }
    }
  }

  void _showReceiptDialog(PartHoldModel hold) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surfaceContainerHigh,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Row(
          children: [
            Icon(Icons.receipt_long, color: AppColors.primaryOrange, size: 22),
            SizedBox(width: 8),
            Text(
              'Counter Handover Receipt',
              style: TextStyle(
                color: AppColors.onSurface,
                fontSize: 16.5,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _receiptRow('Client', hold.clientName),
            _receiptRow('Phone', hold.clientPhone),
            _receiptRow('Vehicle', hold.vehicleInfo),
            _receiptRow('Part', hold.partName),
            _receiptRow('SKU', hold.partNumber),
            _receiptRow('Bin', hold.binLocation),
            _receiptRow('Handover', _formatTime(hold.pickedUpAt)),
            const Divider(color: AppColors.borderSlate),
            _receiptRow(
              'Total Paid',
              PartsShopAppBar.formatCurrency(hold.totalAmount),
              isBold: true,
            ),
          ],
        ),
        actions: [
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryOrange,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8)),
            ),
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text(
              'Close',
              style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }

  Widget _receiptRow(String label, String value, {bool isBold = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: const TextStyle(color: AppColors.textMuted, fontSize: 12),
          ),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: TextStyle(
                color: isBold ? AppColors.primaryOrange : AppColors.onSurface,
                fontSize: isBold ? 15 : 12.5,
                fontWeight: isBold ? FontWeight.bold : FontWeight.w500,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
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

        return StreamBuilder<List<PartHoldModel>>(
          stream: _holdsService.getPickupsStream(),
          builder: (context, pickupsSnap) {
            final allHolds = pickupsSnap.data ?? [];
            final dayHolds =
                allHolds.where((h) => h.matchesDate(_selectedDate)).toList();

            final activeHolds =
                dayHolds.where((h) => h.status == 'held').toList();
            final completedPickups =
                dayHolds.where((h) => h.status == 'picked_up').toList();

            return Scaffold(
              backgroundColor: AppColors.surface,
              appBar: PartsShopAppBar(title: 'Pickups', shop: shop),
              body: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                    horizontal: 16.0, vertical: 12.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Top Schedule & Date Selector Panel
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceContainerLow,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: AppColors.borderSlate.withValues(alpha: 0.45),
                        ),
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
                                    Container(
                                      width: 9,
                                      height: 9,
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
                                    Flexible(
                                      child: Text(
                                        _formatDateLabel(_selectedDate),
                                        style: const TextStyle(
                                          color: AppColors.onSurface,
                                          fontSize: 19,
                                          fontWeight: FontWeight.w600,
                                        ),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  if (!_isToday(_selectedDate)) ...[
                                    InkWell(
                                      onTap: () => setState(
                                          () => _selectedDate = DateTime.now()),
                                      borderRadius: BorderRadius.circular(8),
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 8, vertical: 6),
                                        decoration: BoxDecoration(
                                          color: AppColors.primaryOrange
                                              .withValues(alpha: 0.15),
                                          borderRadius:
                                              BorderRadius.circular(8),
                                        ),
                                        child: const Text(
                                          'Today',
                                          style: TextStyle(
                                            color: AppColors.primaryOrange,
                                            fontSize: 11,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                  ],
                                  InkWell(
                                    onTap: _selectDate,
                                    borderRadius: BorderRadius.circular(8),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 10, vertical: 6),
                                      decoration: BoxDecoration(
                                        color: AppColors.surfaceContainerHigh,
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: const Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(Icons.calendar_today,
                                              color: AppColors.primaryTint,
                                              size: 16),
                                          SizedBox(width: 6),
                                          Text(
                                            'Select',
                                            style: TextStyle(
                                              color: AppColors.textSecondary,
                                              fontSize: 12,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              const Icon(Icons.timelapse,
                                  color: AppColors.textMuted, size: 15),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  'Client 7-Day Hold Schedule • ${activeHolds.length} Ready for Counter Handover',
                                  style: const TextStyle(
                                    color: AppColors.textSecondary,
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),

                          // Summary Stats Row
                          Row(
                            children: [
                              Expanded(
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 10, vertical: 10),
                                  decoration: BoxDecoration(
                                    color: AppColors.surfaceContainer,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Row(
                                        children: [
                                          Container(
                                            width: 7,
                                            height: 7,
                                            decoration: const BoxDecoration(
                                              color: AppColors.primaryOrange,
                                              shape: BoxShape.circle,
                                            ),
                                          ),
                                          const SizedBox(width: 6),
                                          const Text(
                                            'Active Holds',
                                            style: TextStyle(
                                              color: AppColors.onSurface,
                                              fontSize: 12,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ],
                                      ),
                                      Text(
                                        activeHolds.length.toString(),
                                        style: const TextStyle(
                                          color: AppColors.primaryTint,
                                          fontSize: 22,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 10, vertical: 10),
                                  decoration: BoxDecoration(
                                    color: AppColors.surfaceContainer,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Row(
                                        children: [
                                          Container(
                                            width: 7,
                                            height: 7,
                                            decoration: const BoxDecoration(
                                              color: AppColors.textSecondary,
                                              shape: BoxShape.circle,
                                            ),
                                          ),
                                          const SizedBox(width: 6),
                                          const Text(
                                            'Picked Up',
                                            style: TextStyle(
                                              color: AppColors.textSecondary,
                                              fontSize: 12,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ],
                                      ),
                                      Text(
                                        completedPickups.length.toString(),
                                        style: const TextStyle(
                                          color: AppColors.onSurface,
                                          fontSize: 22,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Counter Staging Queue Title
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            const Text(
                              'COUNTER STAGING QUEUE',
                              style: TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: 10.5,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 0.8,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: AppColors.surfaceContainerHigh,
                                borderRadius: BorderRadius.circular(3),
                              ),
                              child: const Text(
                                'REALTIME',
                                style: TextStyle(
                                  color: AppColors.primaryTint,
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const Text(
                          'Sort: Expiry',
                          style: TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    // Active Queue Cards
                    if (pickupsSnap.connectionState == ConnectionState.waiting &&
                        !pickupsSnap.hasData) ...[
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 36.0),
                        child: Center(
                          child: CircularProgressIndicator(
                              color: AppColors.primaryOrange),
                        ),
                      ),
                    ] else if (activeHolds.isEmpty) ...[
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(24.0),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceContainerLow,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: AppColors.borderSlate.withValues(alpha: 0.4),
                          ),
                        ),
                        child: Column(
                          children: [
                            const Icon(Icons.shopping_bag_outlined,
                                color: AppColors.textMuted, size: 34),
                            const SizedBox(height: 8),
                            Text(
                              'No active pickups for ${_formatDateLabel(_selectedDate)}',
                              style: const TextStyle(
                                color: AppColors.onSurface,
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 4),
                            const Text(
                              'Use "Select" above to choose another day or confirm requests from the Requests tab.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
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
                        itemCount: activeHolds.length,
                        separatorBuilder: (context, index) =>
                            const SizedBox(height: 12),
                        itemBuilder: (context, index) {
                          return _buildActivePickupCard(activeHolds[index]);
                        },
                      ),
                    ],
                    const SizedBox(height: 20),

                    // Completed Pickups Section
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'COMPLETED PICKUPS • ${completedPickups.length} ITEM${completedPickups.length == 1 ? '' : 'S'}',
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 10.5,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 0.8,
                          ),
                        ),
                        const Icon(Icons.check_circle_outline,
                            color: AppColors.textSecondary, size: 17),
                      ],
                    ),
                    const SizedBox(height: 10),

                    if (completedPickups.isEmpty)
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceContainerLow,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Text(
                          'No completed counter handovers for this date yet.',
                          style: TextStyle(
                              color: AppColors.textMuted, fontSize: 12),
                        ),
                      )
                    else
                      ListView.separated(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: completedPickups.length,
                        separatorBuilder: (context, index) =>
                            const SizedBox(height: 8),
                        itemBuilder: (context, index) {
                          return _buildCompletedPickupTile(
                              completedPickups[index]);
                        },
                      ),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
              bottomNavigationBar: const PartsShopBottomNav(currentIndex: 0),
            );
          },
        );
      },
    );
  }

  Widget _buildActivePickupCard(PartHoldModel hold) {
    final isExpiring = hold.isExpiringSoon;
    final accentColor =
        isExpiring ? AppColors.error : AppColors.primaryOrange;

    final timerText = isExpiring
        ? 'Expires tomorrow (Final Day)'
        : (hold.etaLabel.isNotEmpty
            ? hold.etaLabel
            : '${hold.daysLeft} days left until auto-release');

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surfaceContainer,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.borderSlate.withValues(alpha: 0.45)),
      ),
      clipBehavior: Clip.antiAlias,
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Left Vertical Indicator Strip
            Container(width: 4, color: accentColor),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Badges & Counter Due
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Wrap(
                            spacing: 6,
                            runSpacing: 4,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 7, vertical: 3),
                                decoration: BoxDecoration(
                                  color: isExpiring
                                      ? const Color(0xFF93000A)
                                      : AppColors.primaryOrange
                                          .withValues(alpha: 0.15),
                                  borderRadius: BorderRadius.circular(3),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    if (isExpiring)
                                      const Icon(Icons.warning_amber_rounded,
                                          color: AppColors.error, size: 12)
                                    else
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
                                      isExpiring
                                          ? 'EXPIRING SOON'
                                          : 'READY FOR PICKUP',
                                      style: TextStyle(
                                        color: isExpiring
                                            ? AppColors.error
                                            : AppColors.primaryTint,
                                        fontSize: 10,
                                        fontWeight: FontWeight.bold,
                                        letterSpacing: 0.5,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 7, vertical: 3),
                                decoration: BoxDecoration(
                                  color: AppColors.surfaceContainerHighest,
                                  borderRadius: BorderRadius.circular(3),
                                ),
                                child: Text(
                                  hold.binLocation.toUpperCase(),
                                  style: const TextStyle(
                                    color: AppColors.onSurface,
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                    letterSpacing: 0.6,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              PartsShopAppBar.formatCurrency(hold.totalAmount),
                              style: const TextStyle(
                                color: AppColors.onSurface,
                                fontSize: 19,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const Text(
                              'COUNTER DUE',
                              style: TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: 9.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),

                    // Part & Vehicle Box
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceContainerLow,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: AppColors.surfaceContainerHigh,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Icon(
                              _categoryIcon(hold.category),
                              color: isExpiring
                                  ? AppColors.error
                                  : AppColors.primaryTint,
                              size: 22,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  hold.partName,
                                  style: const TextStyle(
                                    color: AppColors.onSurface,
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w600,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '${hold.vehicleInfo} • SKU: ${hold.partNumber}',
                                  style: const TextStyle(
                                    color: AppColors.textSecondary,
                                    fontSize: 11.5,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),

                    // Customer Info
                    Row(
                      children: [
                        const Icon(Icons.person_outline,
                            color: AppColors.textSecondary, size: 15),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            hold.clientName,
                            style: const TextStyle(
                              color: AppColors.onSurface,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          hold.clientPhone,
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),

                    // Hold Timer Bar
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 8),
                      decoration: BoxDecoration(
                        color: isExpiring
                            ? const Color(0xFF93000A).withValues(alpha: 0.25)
                            : AppColors.surfaceContainerLowest,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              Icon(
                                isExpiring
                                    ? Icons.notification_important
                                    : Icons.schedule,
                                color: isExpiring
                                    ? AppColors.error
                                    : AppColors.primaryTint,
                                size: 14,
                              ),
                              const SizedBox(width: 5),
                              Text(
                                _reservedAgoLabel(hold),
                                style: const TextStyle(
                                  color: AppColors.textSecondary,
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ),
                          Flexible(
                            child: Text(
                              timerText,
                              style: TextStyle(
                                color: isExpiring
                                    ? AppColors.error
                                    : (hold.etaLabel.isNotEmpty
                                        ? AppColors.primaryTint
                                        : AppColors.onSurface),
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Mark Picked Up & Call Buttons
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primaryOrange,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                              elevation: 3,
                              shadowColor:
                                  AppColors.primaryOrange.withValues(alpha: 0.35),
                            ),
                            onPressed: () => _markPickedUp(hold),
                            icon: const Icon(Icons.done_all, size: 17),
                            label: const Text(
                              'Mark Picked Up & Paid',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        InkWell(
                          onTap: () {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                    'Calling ${hold.clientName}: ${hold.clientPhone}'),
                              ),
                            );
                          },
                          borderRadius: BorderRadius.circular(8),
                          child: Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: AppColors.surfaceContainerHigh,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Icon(Icons.call,
                                color: AppColors.textSecondary, size: 19),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCompletedPickupTile(PartHoldModel hold) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.borderSlate.withValues(alpha: 0.35)),
      ),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: const BoxDecoration(
              color: AppColors.surfaceContainerHigh,
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.receipt_long,
                color: AppColors.textSecondary, size: 17),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        hold.clientName,
                        style: const TextStyle(
                          color: AppColors.onSurface,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const Text(' • ',
                        style: TextStyle(
                            color: AppColors.textSecondary, fontSize: 11)),
                    Text(
                      _formatTime(hold.pickedUpAt),
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  hold.partName,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 11.5,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Text(
            PartsShopAppBar.formatCurrency(hold.totalAmount),
            style: const TextStyle(
              color: AppColors.onSurface,
              fontSize: 14,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              InkWell(
                onTap: () => _showReceiptDialog(hold),
                child: const Text(
                  'Receipt',
                  style: TextStyle(
                    color: AppColors.primaryTint,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(height: 2),
              InkWell(
                onTap: () => _undoPickup(hold),
                child: const Text(
                  'Undo',
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 11,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
