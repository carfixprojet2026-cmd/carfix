import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/services/user_session.dart';
import '../../data/client_firestore_service.dart';
import '../../data/models/client_models.dart';
import '../widgets/client_app_bar.dart';
import 'oil_change_garage_selection_screen.dart';

class OilModelSelectionScreen extends StatefulWidget {
  final OilBrandItem selectedBrand;

  const OilModelSelectionScreen({
    super.key,
    required this.selectedBrand,
  });

  @override
  State<OilModelSelectionScreen> createState() =>
      _OilModelSelectionScreenState();
}

class _OilModelSelectionScreenState extends State<OilModelSelectionScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  String _selectedFormulaId = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<OilFormulaItem> _filterFormulas(List<OilFormulaItem> source) {
    if (_searchQuery.trim().isEmpty) {
      return source;
    }
    final q = _searchQuery.trim().toLowerCase();
    return source
        .where((item) =>
            item.name.toLowerCase().contains(q) ||
            item.viscosity.toLowerCase().contains(q) ||
            item.badge.toLowerCase().contains(q))
        .toList();
  }

  void _onSelectFormula(OilFormulaItem formula) {
    setState(() => _selectedFormulaId = formula.id);
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => OilChangeGarageSelectionScreen(
          selectedBrand: widget.selectedBrand,
          selectedOil: formula,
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
        title: 'Oil Change',
        subtitle: session.vehicleModel,
        onBack: () => Navigator.of(context).pop(),
      ),
      body: StreamBuilder<List<OilFormulaItem>>(
        stream: ClientFirestoreService.instance
            .streamOilFormulas(widget.selectedBrand.id),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting &&
              !snapshot.hasData) {
            return const Center(
              child: CircularProgressIndicator(color: AppColors.primaryOrange),
            );
          }
          final brandFormulas = snapshot.data ?? const <OilFormulaItem>[];
          final formulas = _filterFormulas(brandFormulas);

          return SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
            // Back to Brands + Selected Brand Pill
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                InkWell(
                  borderRadius: BorderRadius.circular(8),
                  onTap: () => Navigator.of(context).pop(),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 2),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: const [
                        Icon(
                          Icons.arrow_back,
                          color: AppColors.primaryOrange,
                          size: 16,
                        ),
                        SizedBox(width: 6),
                        Text(
                          'Back to Brands',
                          style: TextStyle(
                            color: AppColors.primaryOrange,
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: AppColors.borderSlate.withValues(alpha: 0.6),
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
                      Text(
                        '${widget.selectedBrand.shortLabel} SELECTED',
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.6,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),

            // Title Row + Oils Available Count
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                const Text(
                  'Select Oil',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.3,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: AppColors.primaryOrange.withValues(alpha: 0.35),
                    ),
                  ),
                  child: Text(
                    '${brandFormulas.length} Oils Available',
                    style: const TextStyle(
                      color: AppColors.primaryOrange,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),

            // Search Oil Formula or Viscosity
            Container(
              decoration: BoxDecoration(
                color: AppColors.surfaceContainerLow,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: AppColors.borderSlate.withValues(alpha: 0.5),
                ),
              ),
              child: TextField(
                controller: _searchController,
                onChanged: (v) => setState(() => _searchQuery = v),
                style: const TextStyle(color: Colors.white, fontSize: 13.5),
                decoration: InputDecoration(
                  hintText: 'Search oil formula or viscosity...',
                  hintStyle: const TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 13,
                  ),
                  prefixIcon: const Icon(
                    Icons.search,
                    color: AppColors.textMuted,
                    size: 19,
                  ),
                  suffixIcon: _searchQuery.isNotEmpty
                      ? IconButton(
                          icon: const Icon(
                            Icons.clear,
                            color: AppColors.textMuted,
                            size: 18,
                          ),
                          onPressed: () {
                            _searchController.clear();
                            setState(() => _searchQuery = '');
                          },
                        )
                      : const Icon(
                          Icons.tune,
                          color: AppColors.textMuted,
                          size: 18,
                        ),
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 14,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 18),

            // 2-Column Oil Models Grid
            if (formulas.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 40),
                child: Center(
                  child: Text(
                    'No oils match "$_searchQuery"',
                    style: const TextStyle(color: AppColors.textMuted, fontSize: 13),
                  ),
                ),
              )
            else
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 16,
                  childAspectRatio: 0.72,
                ),
                itemCount: formulas.length,
                itemBuilder: (context, index) {
                  final formula = formulas[index];
                  return _buildOilCard(formula);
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

  Widget _buildOilCard(OilFormulaItem formula) {
    final isSelected = formula.id == _selectedFormulaId;
    final isOem = formula.isOemRecommended;

    return GestureDetector(
      onTap: () => _onSelectFormula(formula),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.surfaceContainer,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: isSelected
                      ? AppColors.primaryOrange
                      : AppColors.borderSlate.withValues(alpha: 0.45),
                  width: isSelected ? 1.5 : 1.0,
                ),
                boxShadow: [
                  BoxShadow(
                    color: isSelected
                        ? AppColors.primaryOrange.withValues(alpha: 0.18)
                        : Colors.black.withValues(alpha: 0.3),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // Top Row: Badge + Selection Indicator
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: isOem
                              ? AppColors.primaryOrange.withValues(alpha: 0.14)
                              : AppColors.surfaceContainerHigh,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: isOem
                                ? AppColors.primaryOrange.withValues(alpha: 0.4)
                                : AppColors.borderSlate.withValues(alpha: 0.5),
                          ),
                        ),
                        child: Text(
                          formula.badge,
                          style: TextStyle(
                            color: isOem
                                ? AppColors.primaryOrange
                                : AppColors.textSecondary,
                            fontSize: 9.5,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.4,
                          ),
                        ),
                      ),
                      Container(
                        width: 22,
                        height: 22,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: isSelected
                              ? AppColors.primaryOrange.withValues(alpha: 0.15)
                              : Colors.transparent,
                          border: Border.all(
                            color: isSelected
                                ? AppColors.primaryOrange
                                : AppColors.borderSlate,
                          ),
                        ),
                        child: Icon(
                          isSelected ? Icons.check : Icons.add,
                          size: 13,
                          color: isSelected
                              ? AppColors.primaryOrange
                              : AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),

                  // Center Oil Formula Image or Stylized Bottle Graphic
                  Expanded(
                    child: Center(
                      child: Container(
                        width: 80,
                        height: 80,
                        clipBehavior: Clip.antiAlias,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              AppColors.surfaceContainerHigh,
                              AppColors.surfaceContainerLowest,
                            ],
                          ),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: isOem
                                ? AppColors.primaryOrange.withValues(alpha: 0.35)
                                : AppColors.borderSlate.withValues(alpha: 0.5),
                          ),
                        ),
                        child: formula.imageUrl != null &&
                                formula.imageUrl!.isNotEmpty
                            ? Image.network(
                                formula.imageUrl!,
                                fit: BoxFit.cover,
                                errorBuilder: (_, __, ___) =>
                                    _buildFallbackOilGraphic(isOem, formula),
                              )
                            : _buildFallbackOilGraphic(isOem, formula),
                      ),
                    ),
                  ),

                  // Bottom Viscosity Pill
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceContainerLowest,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: AppColors.borderSlate.withValues(alpha: 0.4),
                      ),
                    ),
                    child: Text(
                      formula.viscosity,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 7),
          Text(
            formula.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 13,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFallbackOilGraphic(bool isOem, OilFormulaItem formula) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(
          Icons.oil_barrel_rounded,
          color: isOem || formula.badge == 'RACE'
              ? AppColors.primaryOrange
              : AppColors.textSecondary,
          size: 32,
        ),
        const SizedBox(height: 3),
        Text(
          widget.selectedBrand.shortCode,
          style: const TextStyle(
            color: Colors.white70,
            fontSize: 10,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.0,
          ),
        ),
      ],
    );
  }
}
