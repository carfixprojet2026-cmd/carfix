import 'package:flutter/material.dart';
import '../../../../core/constants/algeria_wilayas.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/services/user_session.dart';
import '../../../../core/utils/phone_launcher.dart';
import '../../../../core/widgets/wilaya_picker_sheet.dart';
import '../../data/client_firestore_service.dart';
import '../../data/models/client_models.dart';
import '../widgets/client_app_bar.dart';
import 'oil_change_screen.dart';

class OilChangeGarageSelectionScreen extends StatefulWidget {
  final OilBrandItem? selectedBrand;
  final OilFormulaItem? selectedOil;
  final VoidCallback? onBack;

  const OilChangeGarageSelectionScreen({
    super.key,
    this.selectedBrand,
    this.selectedOil,
    this.onBack,
  });

  @override
  State<OilChangeGarageSelectionScreen> createState() =>
      _OilChangeGarageSelectionScreenState();
}

class _OilChangeGarageSelectionScreenState
    extends State<OilChangeGarageSelectionScreen> {
  int _selectedFilterIndex = 0; // 0 = All Garages, 1 = Best Price, 2 = Top Rated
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
      title: 'Filter Garages by Wilaya',
    );
    if (chosen != null && mounted) {
      setState(() => _selectedWilaya = chosen);
    }
  }

  List<ClientGarageShop> _applyFilter(
      List<ClientGarageShop> source, int index) {
    final copy = List<ClientGarageShop>.from(source);
    if (index == 1) {
      copy.sort((a, b) => a.price.compareTo(b.price));
    } else if (index == 2) {
      copy.sort((a, b) => b.rating.compareTo(a.rating));
    }
    return copy;
  }

  void _onFilterChanged(int index) {
    setState(() => _selectedFilterIndex = index);
  }

  void _onBookGarage(ClientGarageShop garage) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => OilChangeScreen(
          selectedGarage: garage,
          selectedBrand: widget.selectedBrand,
          selectedOil: widget.selectedOil,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final session = UserSession.instance;
    final oilName = widget.selectedOil?.name ?? 'Mobil 1 FS 0W-40';

    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: ClientAppBar(
        title: 'Oil Change Garages',
        subtitle: '$oilName • ${session.vehicleModel}',
        onBack: widget.onBack ?? () => Navigator.of(context).pop(),
      ),
      body: StreamBuilder<List<ClientGarageShop>>(
        stream: widget.selectedOil != null
            ? ClientFirestoreService.instance.streamGaragesForOil(
                oilId: widget.selectedOil!.id,
                oilName: widget.selectedOil!.name,
                garageTypes: const ['oil_change', 'oil_and_scanner', 'both'],
                defaultPrice: 0.0,
                defaultSpecialty: 'CERTIFIED OIL SPECIALIST',
              )
            : ClientFirestoreService.instance.streamGarages(
                garageTypes: const ['oil_change', 'oil_and_scanner', 'both'],
                defaultPrice: 0.0,
                defaultSpecialty: 'CERTIFIED OIL SPECIALIST',
              ),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting &&
              !snapshot.hasData) {
            return const Center(
              child: CircularProgressIndicator(color: AppColors.primaryOrange),
            );
          }
          final allGarages = snapshot.data ?? const <ClientGarageShop>[];
          final wilayaGarages = allGarages
              .where((g) => AlgeriaWilayas.matchesWilaya(
                    g.wilaya.isNotEmpty ? g.wilaya : g.address,
                    _selectedWilaya,
                  ))
              .toList();
          final garages = _applyFilter(wilayaGarages, _selectedFilterIndex);

          return SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
            // Back to models header bar (matches find_garages_book_appointment)
            InkWell(
              borderRadius: BorderRadius.circular(8),
              onTap: widget.onBack ?? () => Navigator.of(context).pop(),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: const [
                        Icon(
                          Icons.arrow_back,
                          color: AppColors.primaryOrange,
                          size: 16,
                        ),
                        SizedBox(width: 6),
                        Text(
                          'Back to models',
                          style: TextStyle(
                            color: AppColors.primaryOrange,
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${oilName.toUpperCase()}  •  ${session.vehicleModel.toUpperCase()}',
                      style: const TextStyle(
                        color: AppColors.textMuted,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.7,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),

            // Certified Network Header
            Row(
              children: const [
                Icon(Icons.verified, color: AppColors.primaryOrange, size: 16),
                SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'CERTIFIED CARFIX LUBRICATION NETWORK',
                    style: TextStyle(
                      color: AppColors.primaryOrange,
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.0,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            const Text(
              'Synthetic Oil Change & Filter Service',
              style: TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Select an authorized service center stocked with verified engine oils.',
              style: TextStyle(
                color: AppColors.textMuted,
                fontSize: 12,
              ),
            ),
            const SizedBox(height: 14),

            // Wilaya Switcher Bar (local view filter only)
            _buildWilayaFilterBar(),
            const SizedBox(height: 10),

            // Quick Filter Pills
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _buildFilterChip('All Garages (${wilayaGarages.length})', 0),
                  const SizedBox(width: 8),
                  _buildFilterChip('Best Price', 1),
                  const SizedBox(width: 8),
                  _buildFilterChip('Top Rated', 2),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Garage List
            if (garages.isEmpty)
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
                    const Icon(Icons.garage_outlined,
                        color: AppColors.textMuted, size: 36),
                    const SizedBox(height: 10),
                    Text(
                      _selectedWilaya == AlgeriaWilayas.allWilayasLabel
                          ? 'No oil change garages registered yet'
                          : 'No oil change garages in $_selectedWilaya',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _selectedWilaya == AlgeriaWilayas.allWilayasLabel
                          ? 'Registered oil change garages will appear here in real time.'
                          : 'Try switching wilaya above without changing your profile.',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: AppColors.textMuted, fontSize: 12),
                    ),
                    if (_selectedWilaya != AlgeriaWilayas.allWilayasLabel) ...[
                      const SizedBox(height: 12),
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
              itemCount: garages.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final garage = garages[index];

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
                                Row(
                                  children: [
                                    Flexible(
                                      child: Text(
                                        garage.name,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 15,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Icon(
                                      Icons.star,
                                      color: AppColors.primaryOrange,
                                      size: 13,
                                    ),
                                    const SizedBox(width: 2),
                                    Text(
                                      garage.rating.toStringAsFixed(1),
                                      style: const TextStyle(
                                        color: AppColors.textSecondary,
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Row(
                                  children: [
                                    const Icon(Icons.location_on,
                                        color: AppColors.textMuted, size: 14),
                                    const SizedBox(width: 4),
                                    Expanded(
                                      child: Text(
                                        garage.address,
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
                                if (garage.landmark.isNotEmpty) ...[
                                  const SizedBox(height: 3),
                                  Row(
                                    children: [
                                      const Icon(Icons.explore_outlined,
                                          color: AppColors.primaryOrange,
                                          size: 13),
                                      const SizedBox(width: 4),
                                      Expanded(
                                        child: Text(
                                          garage.landmark,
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
                                      garage.phone,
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
                              const Text(
                                'OIL SERVICE',
                                style: TextStyle(
                                  color: AppColors.textMuted,
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.8,
                                ),
                              ),
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.baseline,
                                textBaseline: TextBaseline.alphabetic,
                                children: [
                                  Text(
                                    garage.price > 0
                                        ? '${garage.price.toStringAsFixed(0)} DZD'
                                        : 'Quote in Bay',
                                    style: const TextStyle(
                                      color: AppColors.primaryOrange,
                                      fontSize: 18,
                                      fontWeight: FontWeight.w900,
                                      letterSpacing: -0.3,
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  const Text(
                                    'TOTAL',
                                    style: TextStyle(
                                      color: AppColors.primaryOrange,
                                      fontSize: 10,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),

                      // Action Buttons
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
                                icon: const Icon(Icons.phone, size: 16),
                                label: const Text(
                                  'Call',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                onPressed: () =>
                                    launchPhoneDialer(context, garage.phone),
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
                                icon: const Icon(Icons.calendar_today, size: 16),
                                label: const Text(
                                  'Book',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                onPressed: () => _onBookGarage(garage),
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
            const SizedBox(height: 16),

            // Service Guarantee Box
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.surfaceContainerLow,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: AppColors.borderSlate.withValues(alpha: 0.4),
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: AppColors.primaryOrange.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(
                      Icons.water_drop_outlined,
                      color: AppColors.primaryOrange,
                      size: 18,
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Factory Lubrication Guarantee',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Includes verified synthetic oil fill & OEM oil filter.',
                          style: TextStyle(
                            color: AppColors.textMuted,
                            fontSize: 11,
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
      );
        },
      ),
    );
  }

  Widget _buildWilayaFilterBar() {
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: _pickWilaya,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: AppColors.surfaceContainer,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: AppColors.primaryOrange.withValues(alpha: 0.35),
          ),
        ),
        child: Row(
          children: [
            const Icon(Icons.location_on_outlined,
                color: AppColors.primaryOrange, size: 17),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Wilaya: $_selectedWilaya',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const Text(
              'Change',
              style: TextStyle(
                color: AppColors.primaryOrange,
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(width: 2),
            const Icon(Icons.keyboard_arrow_down_rounded,
                color: AppColors.primaryOrange, size: 18),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterChip(String label, int index) {
    final isSelected = _selectedFilterIndex == index;
    return InkWell(
      borderRadius: BorderRadius.circular(6),
      onTap: () => _onFilterChanged(index),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primaryOrange : AppColors.surfaceContainer,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(
            color: isSelected
                ? AppColors.primaryOrange
                : AppColors.borderSlate.withValues(alpha: 0.5),
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: AppColors.primaryOrange.withValues(alpha: 0.35),
                    blurRadius: 8,
                  ),
                ]
              : null,
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? Colors.white : AppColors.textSecondary,
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}
