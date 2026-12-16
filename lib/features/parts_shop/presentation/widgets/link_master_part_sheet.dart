import 'package:flutter/material.dart';
import 'package:carfix/core/constants/app_colors.dart';
import 'package:carfix/features/parts_catalog/data/models/part_category_model.dart';
import 'package:carfix/features/parts_catalog/data/models/spare_part_model.dart';
import 'package:carfix/features/parts_catalog/data/services/parts_catalog_service.dart';
import 'package:carfix/features/parts_shop/data/services/shop_inventory_service.dart';

class LinkMasterPartSheet extends StatefulWidget {
  final ShopInventoryService service;
  final Set<String> alreadyLinkedMasterIds;

  const LinkMasterPartSheet({
    super.key,
    required this.service,
    required this.alreadyLinkedMasterIds,
  });

  static void show(
    BuildContext context, {
    required ShopInventoryService service,
    required Set<String> alreadyLinkedMasterIds,
  }) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => LinkMasterPartSheet(
        service: service,
        alreadyLinkedMasterIds: alreadyLinkedMasterIds,
      ),
    );
  }

  @override
  State<LinkMasterPartSheet> createState() => _LinkMasterPartSheetState();
}

class _LinkMasterPartSheetState extends State<LinkMasterPartSheet> {
  final TextEditingController _searchController = TextEditingController();
  final PartsCatalogService _catalogService = PartsCatalogService();
  String _query = '';
  late Set<String> _linkedIds;
  PartCategoryModel? _selectedCategory;

  @override
  void initState() {
    super.initState();
    _linkedIds = Set<String>.from(widget.alreadyLinkedMasterIds);
    _searchController.addListener(() {
      setState(() {
        _query = _searchController.text.trim().toLowerCase();
      });
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _promptPriceAndLink(SparePartModel masterPart) async {
    final linked = await showDialog<bool>(
      context: context,
      builder: (_) => _LinkPriceDialog(
        masterPart: masterPart,
        service: widget.service,
      ),
    );

    if (linked == true && mounted) {
      setState(() => _linkedIds.add(masterPart.id));
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppColors.surfaceContainerHighest,
          content: Row(
            children: [
              const Icon(Icons.check_circle,
                  color: AppColors.primaryOrange, size: 18),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Linked: ${masterPart.partName}',
                  style: const TextStyle(color: AppColors.onSurface),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final maxHeight = MediaQuery.of(context).size.height * 0.82;

    return Container(
      constraints: BoxConstraints(maxHeight: maxHeight),
      decoration: const BoxDecoration(
        color: AppColors.surfaceContainerHigh,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.only(
            left: 18,
            right: 18,
            top: 18,
            bottom: 16 + MediaQuery.of(context).viewInsets.bottom,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  if (_selectedCategory != null) ...[
                    InkWell(
                      onTap: () {
                        _searchController.clear();
                        setState(() => _selectedCategory = null);
                      },
                      borderRadius: BorderRadius.circular(8),
                      child: Container(
                        padding: const EdgeInsets.all(7),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceContainer,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Icon(Icons.arrow_back_ios_new,
                            color: AppColors.onSurface, size: 15),
                      ),
                    ),
                    const SizedBox(width: 10),
                  ],
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _selectedCategory == null
                              ? 'MASTER ADMIN CATALOG'
                              : 'CATEGORY PARTS',
                          style: const TextStyle(
                            color: AppColors.primaryTint,
                            fontSize: 10.5,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1.0,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          _selectedCategory == null
                              ? 'Select Part Category'
                              : _selectedCategory!.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppColors.onSurface,
                            fontSize: 19,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  InkWell(
                    onTap: () => Navigator.of(context).pop(),
                    borderRadius: BorderRadius.circular(16),
                    child: Container(
                      width: 32,
                      height: 32,
                      decoration: const BoxDecoration(
                        color: AppColors.surfaceContainer,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.close,
                          color: AppColors.textSecondary, size: 18),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // Search Field
              Container(
                decoration: BoxDecoration(
                  color: AppColors.surfaceContainerLowest,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: TextField(
                  controller: _searchController,
                  style:
                      const TextStyle(color: AppColors.onSurface, fontSize: 13),
                  decoration: InputDecoration(
                    hintText: _selectedCategory == null
                        ? 'Search categories...'
                        : 'Search parts in ${_selectedCategory!.name}...',
                    hintStyle: const TextStyle(
                        color: AppColors.textMuted, fontSize: 12.5),
                    prefixIcon: const Icon(Icons.search,
                        color: AppColors.textSecondary, size: 19),
                    suffixIcon: _query.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear,
                                color: AppColors.textMuted, size: 17),
                            onPressed: () => _searchController.clear(),
                          )
                        : null,
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // Category Picker -> Parts Stream
              Flexible(
                child: _selectedCategory == null
                    ? StreamBuilder<List<PartCategoryModel>>(
                        stream: _catalogService.getCategoriesStream(),
                        builder: (context, snapshot) {
                          if (snapshot.connectionState ==
                                  ConnectionState.waiting &&
                              !snapshot.hasData) {
                            return const Padding(
                              padding: EdgeInsets.all(32.0),
                              child: Center(
                                child: CircularProgressIndicator(
                                    color: AppColors.primaryOrange),
                              ),
                            );
                          }

                          final allCategories = snapshot.data ?? [];
                          final filteredCats = allCategories.where((cat) {
                            if (_query.isEmpty) return true;
                            return cat.name.toLowerCase().contains(_query) ||
                                cat.description.toLowerCase().contains(_query);
                          }).toList();

                          if (filteredCats.isEmpty) {
                            return Padding(
                              padding:
                                  const EdgeInsets.symmetric(vertical: 32.0),
                              child: Center(
                                child: Text(
                                  allCategories.isEmpty
                                      ? 'No part categories in database yet.'
                                      : 'No categories match "$_query"',
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                      color: AppColors.textMuted, fontSize: 13),
                                ),
                              ),
                            );
                          }

                          return ListView.separated(
                            shrinkWrap: true,
                            itemCount: filteredCats.length,
                            separatorBuilder: (_, __) =>
                                const SizedBox(height: 8),
                            itemBuilder: (context, index) {
                              final cat = filteredCats[index];
                              return InkWell(
                                onTap: () {
                                  _searchController.clear();
                                  setState(() => _selectedCategory = cat);
                                },
                                borderRadius: BorderRadius.circular(10),
                                child: Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: AppColors.surfaceContainerLow,
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(
                                      color: AppColors.borderSlate
                                          .withValues(alpha: 0.4),
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 44,
                                        height: 44,
                                        decoration: BoxDecoration(
                                          color: AppColors.surfaceContainer,
                                          borderRadius:
                                              BorderRadius.circular(8),
                                        ),
                                        clipBehavior: Clip.antiAlias,
                                        child: cat.imageUrl != null &&
                                                cat.imageUrl!.isNotEmpty
                                            ? Image.network(
                                                cat.imageUrl!,
                                                fit: BoxFit.cover,
                                                errorBuilder: (_, __, ___) =>
                                                    const Icon(
                                                  Icons.category_outlined,
                                                  color:
                                                      AppColors.primaryOrange,
                                                  size: 20,
                                                ),
                                              )
                                            : const Icon(
                                                Icons.category_outlined,
                                                color: AppColors.primaryOrange,
                                                size: 20,
                                              ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              cat.name,
                                              style: const TextStyle(
                                                color: AppColors.onSurface,
                                                fontSize: 14,
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                            const SizedBox(height: 2),
                                            Text(
                                              '${cat.partsCount} parts • ${cat.description}',
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                color: AppColors.textMuted,
                                                fontSize: 11.5,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      const Icon(
                                        Icons.chevron_right_rounded,
                                        color: AppColors.textMuted,
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          );
                        },
                      )
                    : StreamBuilder<List<SparePartModel>>(
                        stream: _catalogService
                            .getPartsForCategoryStream(_selectedCategory!.id),
                        builder: (context, snapshot) {
                          if (snapshot.connectionState ==
                                  ConnectionState.waiting &&
                              !snapshot.hasData) {
                            return const Padding(
                              padding: EdgeInsets.all(32.0),
                              child: Center(
                                child: CircularProgressIndicator(
                                    color: AppColors.primaryOrange),
                              ),
                            );
                          }

                          final allMaster = snapshot.data ?? [];
                          final filtered = allMaster.where((part) {
                            if (_query.isEmpty) return true;
                            return part.partName
                                    .toLowerCase()
                                    .contains(_query) ||
                                part.partNumber
                                    .toLowerCase()
                                    .contains(_query) ||
                                part.fitment.toLowerCase().contains(_query);
                          }).toList();

                          if (filtered.isEmpty) {
                            return Padding(
                              padding:
                                  const EdgeInsets.symmetric(vertical: 32.0),
                              child: Center(
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(Icons.inventory_2_outlined,
                                        color: AppColors.textMuted, size: 36),
                                    const SizedBox(height: 8),
                                    Text(
                                      allMaster.isEmpty
                                          ? 'No parts in this category yet.'
                                          : 'No catalog parts match "$_query"',
                                      textAlign: TextAlign.center,
                                      style: const TextStyle(
                                          color: AppColors.textMuted,
                                          fontSize: 13),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          }

                          return ListView.separated(
                            shrinkWrap: true,
                            itemCount: filtered.length,
                            separatorBuilder: (context, index) =>
                                const SizedBox(height: 8),
                            itemBuilder: (context, index) {
                              final part = filtered[index];
                              final isAlreadyLinked =
                                  _linkedIds.contains(part.id);
                              return _buildMasterPartTile(
                                  part, isAlreadyLinked);
                            },
                          );
                        },
                      ),
              ),
              const SizedBox(height: 14),

              // Close Footer Button
              SizedBox(
                width: double.infinity,
                height: 44,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.surfaceContainer,
                    foregroundColor: AppColors.onSurface,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8)),
                  ),
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text(
                    'Close Master View',
                    style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMasterPartTile(SparePartModel part, bool isAlreadyLinked) {
    final shortCategory = part.category.split(' ').first.toUpperCase();

    return InkWell(
      onTap: isAlreadyLinked ? null : () => _promptPriceAndLink(part),
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.surfaceContainerLow,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isAlreadyLinked
                ? AppColors.accentEmerald.withValues(alpha: 0.3)
                : AppColors.borderSlate.withValues(alpha: 0.4),
          ),
        ),
        child: Row(
          children: [
            // Thumbnail
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: AppColors.surfaceContainer,
                borderRadius: BorderRadius.circular(8),
              ),
              clipBehavior: Clip.antiAlias,
              child: part.imageUrl != null
                  ? Image.network(
                      part.imageUrl!,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) => const Icon(
                        Icons.build,
                        color: AppColors.primaryOrange,
                        size: 20,
                      ),
                    )
                  : const Icon(
                      Icons.build,
                      color: AppColors.primaryOrange,
                      size: 20,
                    ),
            ),
            const SizedBox(width: 10),

            // Details
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 5, vertical: 1.5),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceContainerHighest,
                          borderRadius: BorderRadius.circular(3),
                        ),
                        child: Text(
                          shortCategory,
                          style: const TextStyle(
                            color: AppColors.primaryTint,
                            fontSize: 9,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          part.partNumber,
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 11,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    part.partName,
                    style: const TextStyle(
                      color: AppColors.onSurface,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    part.fitment.isNotEmpty
                        ? part.fitment
                        : '${part.specTag} • ${part.position}',
                    style: const TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 11,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),

            // + ADD or LISTED badge
            if (isAlreadyLinked)
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: AppColors.accentEmerald.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(
                    color: AppColors.accentEmerald.withValues(alpha: 0.4),
                  ),
                ),
                child: const Text(
                  'LISTED',
                  style: TextStyle(
                    color: AppColors.accentEmerald,
                    fontSize: 10.5,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              )
            else
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                decoration: BoxDecoration(
                  color: AppColors.primaryOrange,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: const Text(
                  '+ ADD',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _LinkPriceDialog extends StatefulWidget {
  final SparePartModel masterPart;
  final ShopInventoryService service;

  const _LinkPriceDialog({
    required this.masterPart,
    required this.service,
  });

  @override
  State<_LinkPriceDialog> createState() => _LinkPriceDialogState();
}

class _LinkPriceDialogState extends State<_LinkPriceDialog> {
  late final TextEditingController _priceController;
  bool _isSpecialOrder = false;
  bool _isSaving = false;
  String? _errorMsg;

  @override
  void initState() {
    super.initState();
    final initialPrice =
        widget.masterPart.price != null && widget.masterPart.price! > 0
            ? widget.masterPart.price!.toStringAsFixed(2)
            : '';
    _priceController = TextEditingController(text: initialPrice);
    _isSpecialOrder =
        widget.masterPart.specTag.toLowerCase().contains('special');
  }

  @override
  void dispose() {
    _priceController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final parsed =
        double.tryParse(_priceController.text.trim().replaceAll(',', '.'));
    if (parsed == null || parsed <= 0) {
      setState(() => _errorMsg = 'Enter a valid retail price > 0.');
      return;
    }

    setState(() {
      _isSaving = true;
      _errorMsg = null;
    });

    try {
      await widget.service.linkMasterPart(
        masterPart: widget.masterPart,
        retailPrice: parsed,
        isSpecialOrder: _isSpecialOrder,
      );
      if (mounted) {
        Navigator.of(context).pop(true);
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isSaving = false;
          _errorMsg = 'Failed to link part: $e';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppColors.surfaceContainerHigh,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'SET SHOP RETAIL PRICE',
            style: TextStyle(
              color: AppColors.primaryOrange,
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.0,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            widget.masterPart.partName,
            style: const TextStyle(
              color: AppColors.onSurface,
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'SKU: ${widget.masterPart.partNumber} • ${widget.masterPart.category}',
              style: const TextStyle(
                color: AppColors.textMuted,
                fontSize: 11.5,
              ),
            ),
            const SizedBox(height: 14),
            const Text(
              'Walk-in Counter Retail Rate (DZD)',
              style: TextStyle(
                color: AppColors.textSecondary,
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 6),
            TextField(
              controller: _priceController,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              style: const TextStyle(
                color: AppColors.onSurface,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
              decoration: InputDecoration(
                prefixText: 'DZD ',
                prefixStyle: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
                hintText: '0.00',
                hintStyle: const TextStyle(color: AppColors.textMuted),
                filled: true,
                fillColor: AppColors.surfaceContainerLowest,
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Special Order Lead Time',
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                  ),
                ),
                Switch(
                  value: _isSpecialOrder,
                  activeThumbColor: AppColors.primaryOrange,
                  activeTrackColor:
                      AppColors.primaryOrange.withValues(alpha: 0.3),
                  onChanged: (val) => setState(() => _isSpecialOrder = val),
                ),
              ],
            ),
            if (_errorMsg != null) ...[
              const SizedBox(height: 6),
              Text(
                _errorMsg!,
                style: const TextStyle(color: AppColors.error, fontSize: 12),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isSaving ? null : () => Navigator.of(context).pop(false),
          child: const Text('Cancel',
              style: TextStyle(color: AppColors.textSecondary)),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primaryOrange,
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8)),
          ),
          onPressed: _isSaving ? null : _submit,
          child: _isSaving
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : const Text(
                  'Link to My Shop',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
        ),
      ],
    );
  }
}
