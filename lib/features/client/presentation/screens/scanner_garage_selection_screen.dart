import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/services/user_session.dart';
import '../../data/client_firestore_service.dart';
import '../../data/models/client_models.dart';
import '../widgets/client_app_bar.dart';
import 'scanner_confirmation_screen.dart';

class ScannerGarageSelectionScreen extends StatefulWidget {
  final VoidCallback? onBack;

  const ScannerGarageSelectionScreen({super.key, this.onBack});

  @override
  State<ScannerGarageSelectionScreen> createState() =>
      _ScannerGarageSelectionScreenState();
}

class _ScannerGarageSelectionScreenState
    extends State<ScannerGarageSelectionScreen> {
  int _selectedFilterIndex = 0; // 0 = All Garages, 1 = Nearest First, 2 = Top Rated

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
        builder: (_) => ScannerConfirmationScreen(
          selectedGarage: garage,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final session = UserSession.instance;

    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: ClientAppBar(
        title: 'Scanner Garage Selection',
        subtitle: session.vehicleModel,
        onBack: widget.onBack,
      ),
      body: StreamBuilder<List<ClientGarageShop>>(
        stream: ClientFirestoreService.instance.streamGarages(
          garageTypes: const ['scanner', 'both'],
          defaultPrice: 65.0,
          defaultSpecialty: 'CERTIFIED SPECIALIST',
        ),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting &&
              !snapshot.hasData) {
            return const Center(
              child: CircularProgressIndicator(color: AppColors.primaryOrange),
            );
          }
          final allGarages = snapshot.data ?? const <ClientGarageShop>[];
          final garages = _applyFilter(allGarages, _selectedFilterIndex);

          return SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
            // Certified Network Header
            Row(
              children: const [
                Icon(Icons.verified, color: AppColors.primaryOrange, size: 16),
                SizedBox(width: 6),
                Text(
                  'CERTIFIED PORSCHE DIAGNOSTIC NETWORK',
                  style: TextStyle(
                    color: AppColors.primaryOrange,
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.0,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            const Text(
              'Computer Diagnostic & Multi-Point Inspection',
              style: TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Select an authorized specialist equipped with OEM PIWIS diagnostic systems.',
              style: TextStyle(
                color: AppColors.textMuted,
                fontSize: 12,
              ),
            ),
            const SizedBox(height: 14),

            // Quick Filter Pills
            Row(
              children: [
                _buildFilterChip('All Garages (${allGarages.length})', 0),
                const SizedBox(width: 8),
                _buildFilterChip('Nearest First', 1),
                const SizedBox(width: 8),
                _buildFilterChip('Top Rated', 2),
              ],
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
                  children: const [
                    Icon(Icons.document_scanner_outlined,
                        color: AppColors.textMuted, size: 36),
                    SizedBox(height: 10),
                    Text(
                      'No diagnostic garages registered yet',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Scanner garages added in Firestore will appear here in real time.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: AppColors.textMuted, fontSize: 12),
                    ),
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
                                Text(
                                  garage.name,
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
                                'INSPECTION',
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
                                    '${garage.price.toStringAsFixed(0)} DZD',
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
                                onPressed: () {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text('Calling ${garage.phone}...'),
                                      duration: const Duration(seconds: 2),
                                    ),
                                  );
                                },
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
            const SizedBox(height: 24),
          ],
        ),
      );
        },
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

