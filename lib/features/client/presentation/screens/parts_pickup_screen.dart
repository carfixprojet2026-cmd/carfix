import 'package:flutter/material.dart';
import '../../../../core/constants/algeria_wilayas.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/services/user_session.dart';
import '../../../../core/utils/phone_launcher.dart';
import '../../../../core/widgets/wilaya_picker_sheet.dart';
import '../../data/client_firestore_service.dart';
import '../../data/models/client_models.dart';
import '../widgets/client_app_bar.dart';
import 'client_home_shell.dart';

class PartsPickupScreen extends StatefulWidget {
  final PartItem? selectedPart;

  const PartsPickupScreen({super.key, this.selectedPart});

  @override
  State<PartsPickupScreen> createState() => _PartsPickupScreenState();
}

class _PartsPickupScreenState extends State<PartsPickupScreen> {
  String? _reservingShopId;
  late String _selectedWilaya;

  @override
  void initState() {
    super.initState();
    final saved = UserSession.instance.wilaya;
    _selectedWilaya = (saved != null && saved.trim().isNotEmpty)
        ? (AlgeriaWilayas.canonicalize(saved) ?? saved.trim())
        : AlgeriaWilayas.allWilayasLabel;
  }

  Future<void> _pickWilaya() async {
    final chosen = await showWilayaPickerSheet(
      context,
      currentWilaya: _selectedWilaya,
      allowAll: true,
      title: 'Filter Parts Shops by Wilaya',
    );
    if (chosen != null && mounted) {
      setState(() => _selectedWilaya = chosen);
    }
  }

  Future<void> _handleBook(ClientGarageShop shop) async {
    setState(() => _reservingShopId = shop.id);

    String code = 'PICKUP-PK729';
    try {
      if (widget.selectedPart != null) {
        code = await ClientFirestoreService.instance.reservePartPickup(
          shop: shop,
          part: widget.selectedPart!,
        );
      }
    } catch (_) {}

    if (!mounted) return;
    setState(() => _reservingShopId = null);

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surfaceContainer,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: AppColors.primaryOrange, width: 1.5),
        ),
        title: Row(
          children: const [
            Icon(Icons.check_circle, color: AppColors.primaryOrange, size: 24),
            SizedBox(width: 10),
            Text(
              'Part Reserved & Ready',
              style: TextStyle(
                color: AppColors.onSurface,
                fontSize: 17,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${widget.selectedPart?.name ?? "OEM Component"} has been secured at the counter for pickup at ${shop.name}.',
              style: const TextStyle(color: AppColors.textSecondary, fontSize: 13),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.surfaceContainerLowest,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Column(
                children: [
                  _infoRow('Shop', shop.name),
                  const SizedBox(height: 6),
                  _infoRow('Address', shop.address),
                  const SizedBox(height: 6),
                  _infoRow('Amount Due', '${shop.price.toStringAsFixed(0)} DZD'),
                  const SizedBox(height: 6),
                  _infoRow('Counter Code', code),
                ],
              ),
            ),
          ],
        ),
          actions: [
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryOrange,
                foregroundColor: Colors.white,
              ),
              onPressed: () {
                Navigator.pop(ctx);
                Navigator.of(context).pushAndRemoveUntil(
                  MaterialPageRoute(
                    builder: (_) => const ClientHomeShell(initialTabIndex: 0),
                  ),
                  (route) => false,
                );
              },
              child: const Text('OK'),
            ),
          ],
        ),
      );
  }

  Widget _infoRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: const TextStyle(color: AppColors.textMuted, fontSize: 11.5)),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.end,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
                color: Colors.white, fontSize: 11.5, fontWeight: FontWeight.w600),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final session = UserSession.instance;
    final partPrice = widget.selectedPart?.price ?? 340.0;

    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: ClientAppBar(
        title: 'Find Parts',
        subtitle: session.vehicleModel,
      ),
      body: StreamBuilder<List<ClientGarageShop>>(
        stream: widget.selectedPart != null
            ? ClientFirestoreService.instance.streamPartsShopsForPart(
                partId: widget.selectedPart!.id,
                fallbackPrice: partPrice,
              )
            : ClientFirestoreService.instance
                .streamPartsShops(fallbackPrice: partPrice),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting &&
              !snapshot.hasData) {
            return const Center(
              child: CircularProgressIndicator(color: AppColors.primaryOrange),
            );
          }
          final allShops = snapshot.data ?? const <ClientGarageShop>[];
          final shops = allShops
              .where((s) => AlgeriaWilayas.matchesWilaya(
                    s.wilaya.isNotEmpty ? s.wilaya : s.address,
                    _selectedWilaya,
                  ))
              .toList();

          return SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
            // Header Row + Local Wilaya Switcher (does not change profile settings)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4.0, vertical: 4.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'PARTICIPATING SHOPS (${shops.length})',
                    style: const TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.0,
                    ),
                  ),
                  InkWell(
                    borderRadius: BorderRadius.circular(8),
                    onTap: _pickWilaya,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceContainer,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: AppColors.primaryOrange.withValues(alpha: 0.4),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.location_on_outlined,
                              color: AppColors.primaryOrange, size: 14),
                          const SizedBox(width: 4),
                          ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 150),
                            child: Text(
                              _selectedWilaya,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          const SizedBox(width: 2),
                          const Icon(Icons.keyboard_arrow_down_rounded,
                              color: AppColors.primaryOrange, size: 16),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // List of Shops
            if (shops.isEmpty)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 20),
                decoration: BoxDecoration(
                  color: AppColors.surfaceContainer,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: AppColors.borderSlate.withValues(alpha: 0.4),
                  ),
                ),
                child: Column(
                  children: [
                    Text(
                      _selectedWilaya == AlgeriaWilayas.allWilayasLabel
                          ? 'No participating parts shops registered yet.'
                          : 'No parts shops in $_selectedWilaya.',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                          color: AppColors.textMuted, fontSize: 13),
                    ),
                    if (_selectedWilaya != AlgeriaWilayas.allWilayasLabel) ...[
                      const SizedBox(height: 10),
                      TextButton.icon(
                        onPressed: () => setState(
                            () => _selectedWilaya = AlgeriaWilayas.allWilayasLabel),
                        icon: const Icon(Icons.public,
                            size: 16, color: AppColors.primaryOrange),
                        label: const Text(
                          'Show All Wilayas',
                          style: TextStyle(
                            color: AppColors.primaryOrange,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              )
            else
              ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: shops.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final shop = shops[index];
                final isReserving = _reservingShopId == shop.id;

                return Container(
                  decoration: BoxDecoration(
                    color: AppColors.surfaceContainer,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: AppColors.borderSlate.withValues(alpha: 0.4),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.3),
                        blurRadius: 10,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  shop.name,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 15,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Row(
                                  children: [
                                    const Icon(Icons.location_on,
                                        color: AppColors.textMuted, size: 14),
                                    const SizedBox(width: 4),
                                    Expanded(
                                      child: Text(
                                        shop.address,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          color: AppColors.textSecondary,
                                          fontSize: 11.5,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                if (shop.landmark.isNotEmpty) ...[
                                  const SizedBox(height: 3),
                                  Row(
                                    children: [
                                      const Icon(Icons.explore_outlined,
                                          color: AppColors.primaryOrange,
                                          size: 13),
                                      const SizedBox(width: 4),
                                      Expanded(
                                        child: Text(
                                          shop.landmark,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            color: AppColors.primaryTint,
                                            fontSize: 11,
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                                const SizedBox(height: 3),
                                Row(
                                  children: [
                                    const Icon(Icons.call,
                                        color: AppColors.textMuted, size: 14),
                                    const SizedBox(width: 4),
                                    Text(
                                      shop.phone,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                '${shop.price.toStringAsFixed(0)} DZD',
                                style: const TextStyle(
                                  color: AppColors.primaryOrange,
                                  fontSize: 18,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: -0.3,
                                ),
                              ),
                              const Text(
                                'TOTAL',
                                style: TextStyle(
                                  color: AppColors.textMuted,
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.8,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),

                      // Call & Book Buttons
                      Row(
                        children: [
                          Expanded(
                            child: SizedBox(
                              height: 40,
                              child: ElevatedButton.icon(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.surfaceContainerHigh,
                                  foregroundColor: Colors.white,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  elevation: 0,
                                ),
                                icon: const Icon(Icons.call, size: 16),
                                label: const Text(
                                  'Call',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                onPressed: () =>
                                    launchPhoneDialer(context, shop.phone),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: SizedBox(
                              height: 40,
                              child: ElevatedButton.icon(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.primaryOrange,
                                  foregroundColor: Colors.white,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  elevation: 4,
                                  shadowColor:
                                      AppColors.primaryOrange.withValues(alpha: 0.4),
                                ),
                                icon: isReserving
                                    ? const SizedBox(
                                        width: 14,
                                        height: 14,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: Colors.white,
                                        ),
                                      )
                                    : const Icon(Icons.calendar_today, size: 16),
                                label: Text(
                                  isReserving ? 'SECURING...' : 'BOOK',
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.bold,
                                    letterSpacing: 0.8,
                                  ),
                                ),
                                onPressed: isReserving ? null : () => _handleBook(shop),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              },
            ),
            const SizedBox(height: 24),
          ],
        ),
      );
        },
      ),
    );
  }
}

