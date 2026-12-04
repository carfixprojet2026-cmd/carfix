import 'dart:io';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/services/cloudinary_service.dart';
import '../../data/models/oil_brand_model.dart';
import '../../data/models/oil_formula_model.dart';
import '../../data/services/oils_catalog_service.dart';

class AddOilDialog extends StatefulWidget {
  final OilsCatalogService service;
  final List<OilBrandModel> availableBrands;
  final OilBrandModel? initialBrand;

  const AddOilDialog({
    super.key,
    required this.service,
    required this.availableBrands,
    this.initialBrand,
  });

  @override
  State<AddOilDialog> createState() => _AddOilDialogState();
}

class _AddOilDialogState extends State<AddOilDialog> {
  String? _selectedBrandId;
  final _viscosityController = TextEditingController(text: '5W-30');
  final _titleController = TextEditingController();
  final _oemSpecsController = TextEditingController();
  String _selectedComposition = 'Full Synthetic';
  String _selectedCategoryTag = 'Euro Spec';
  File? _selectedImage;
  bool _isSaving = false;
  String _statusMessage = '';

  final ImagePicker _picker = ImagePicker();

  final List<String> _compositions = [
    'Full Synthetic',
    'Synthetic Blend',
    'Conventional Mineral',
    'Racing Ester',
  ];

  final List<String> _categoryTags = [
    'Euro Spec',
    'Clean Diesel',
    'Standard',
    'Ultra-Low Vis',
    'Motorsport',
    'Euro OEM',
  ];

  @override
  void initState() {
    super.initState();
    _selectedBrandId = widget.initialBrand?.id ??
        (widget.availableBrands.isNotEmpty
            ? widget.availableBrands.first.id
            : null);
  }

  @override
  void dispose() {
    _viscosityController.dispose();
    _titleController.dispose();
    _oemSpecsController.dispose();
    super.dispose();
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final picked = await _picker.pickImage(
        source: source,
        maxWidth: 800,
        maxHeight: 800,
        imageQuality: 85,
      );
      if (picked != null) {
        setState(() {
          _selectedImage = File(picked.path);
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to pick image: $e')),
        );
      }
    }
  }

  void _showImageSourcePicker() {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surfaceContainerHigh,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.photo_library,
                    color: AppColors.primaryOrange),
                title: const Text('Pick from Gallery',
                    style: TextStyle(color: AppColors.onSurface)),
                onTap: () {
                  Navigator.of(ctx).pop();
                  _pickImage(ImageSource.gallery);
                },
              ),
              ListTile(
                leading: const Icon(Icons.camera_alt,
                    color: AppColors.primaryOrange),
                title: const Text('Take a Photo',
                    style: TextStyle(color: AppColors.onSurface)),
                onTap: () {
                  Navigator.of(ctx).pop();
                  _pickImage(ImageSource.camera);
                },
              ),
              if (_selectedImage != null)
                ListTile(
                  leading:
                      const Icon(Icons.delete_outline, color: AppColors.error),
                  title: const Text('Remove Image',
                      style: TextStyle(color: AppColors.error)),
                  onTap: () {
                    Navigator.of(ctx).pop();
                    setState(() => _selectedImage = null);
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  OilBrandModel? _resolveSelectedBrand(List<OilBrandModel> brands) {
    if (brands.isEmpty) return null;
    if (_selectedBrandId != null) {
      for (final brand in brands) {
        if (brand.id == _selectedBrandId) return brand;
      }
    }
    return brands.first;
  }

  Future<void> _handlePublish(List<OilBrandModel> brands) async {
    final selectedBrand = _resolveSelectedBrand(brands);
    if (selectedBrand == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please create and select a brand first.')),
      );
      return;
    }

    final title = _titleController.text.trim();
    final viscosity = _viscosityController.text.trim();
    if (title.isEmpty || viscosity.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Please enter a viscosity grade and formula title.')),
      );
      return;
    }

    setState(() {
      _isSaving = true;
      _statusMessage = _selectedImage != null
          ? 'Uploading to Cloudinary...'
          : 'Publishing oil...';
    });

    try {
      String? uploadedUrl;

      if (_selectedImage != null) {
        uploadedUrl = await CloudinaryService.uploadImage(
          _selectedImage!,
          folder: 'carfix_oils',
        );
        if (uploadedUrl == null) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                  content: Text(
                      'Failed to upload image to Cloudinary. Please try again.')),
            );
          }
          return;
        }
      }

      if (mounted) {
        setState(() => _statusMessage = 'Saving to Firebase...');
      }

      final newFormula = OilFormulaModel(
        id: '',
        brandId: selectedBrand.id,
        brandName: selectedBrand.name,
        viscosity: viscosity,
        title: title,
        composition: _selectedComposition,
        oemSpecs: _oemSpecsController.text.trim(),
        categoryTag: _selectedCategoryTag,
        activeGaragesCount: 1,
        imageUrl: uploadedUrl,
        createdAt: DateTime.now(),
      );

      await widget.service.addOilFormula(newFormula);
      if (mounted) {
        Navigator.of(context).pop();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to publish oil: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
          _statusMessage = '';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<OilBrandModel>>(
      stream: widget.service.getBrandsStream(),
      initialData: widget.availableBrands,
      builder: (context, snapshot) {
        final brands = (snapshot.data != null && snapshot.data!.isNotEmpty)
            ? snapshot.data!
            : widget.availableBrands;
        final selectedBrand = _resolveSelectedBrand(brands);

        return Dialog(
          backgroundColor: AppColors.surfaceContainerHigh,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
          child: Padding(
            padding: const EdgeInsets.all(20.0),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Header
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.oil_barrel_outlined,
                              color: AppColors.primaryOrange, size: 22),
                          const SizedBox(width: 8),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Add Oil Spec',
                                style: TextStyle(
                                  color: AppColors.onSurface,
                                  fontSize: 18,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              if (selectedBrand != null)
                                Text(
                                  'Target: ${selectedBrand.name}',
                                  style: const TextStyle(
                                    color: AppColors.primaryOrange,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ),
                      IconButton(
                        icon: const Icon(Icons.close,
                            color: AppColors.textMuted, size: 20),
                        onPressed: _isSaving
                            ? null
                            : () => Navigator.of(context).pop(),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Oil Image Picker Section (Cloudinary)
                  const Text(
                    'OIL PRODUCT IMAGE (CLOUDINARY)',
                    style: TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.0,
                    ),
                  ),
                  const SizedBox(height: 8),
                  InkWell(
                    onTap: _isSaving ? null : _showImageSourcePicker,
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      width: double.infinity,
                      height: 110,
                      decoration: BoxDecoration(
                        color: AppColors.surfaceContainerLowest,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: _selectedImage != null
                              ? AppColors.primaryOrange
                              : AppColors.borderSlate,
                          width: 1.5,
                        ),
                      ),
                      child: _selectedImage != null
                          ? ClipRRect(
                              borderRadius: BorderRadius.circular(10),
                              child: Stack(
                                fit: StackFit.expand,
                                children: [
                                  Image.file(
                                    _selectedImage!,
                                    fit: BoxFit.cover,
                                  ),
                                  Container(
                                    color: Colors.black.withValues(alpha: 0.3),
                                    alignment: Alignment.bottomRight,
                                    padding: const EdgeInsets.all(8),
                                    child: Container(
                                      padding: const EdgeInsets.all(4),
                                      decoration: const BoxDecoration(
                                        color: AppColors.primaryOrange,
                                        shape: BoxShape.circle,
                                      ),
                                      child: const Icon(Icons.edit,
                                          size: 14, color: Colors.white),
                                    ),
                                  ),
                                ],
                              ),
                            )
                          : const Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.add_photo_alternate_outlined,
                                    color: AppColors.primaryOrange, size: 32),
                                SizedBox(height: 6),
                                Text(
                                  'Tap to upload oil bottle / image',
                                  style: TextStyle(
                                    color: AppColors.textSecondary,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Assign Brand Dropdown (always shown so user can choose from created brands)
                  const Text(
                    'ASSIGN BRAND',
                    style: TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.0,
                    ),
                  ),
                  const SizedBox(height: 6),
                  if (brands.isEmpty)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.error.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                            color: AppColors.error.withValues(alpha: 0.4)),
                      ),
                      child: const Text(
                        'No brands created yet. Please create a brand first via "+ Add Brand".',
                        style: TextStyle(color: AppColors.error, fontSize: 12),
                      ),
                    )
                  else
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceContainerLowest,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: AppColors.borderSlate.withValues(alpha: 0.5),
                        ),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          value: selectedBrand?.id,
                          isExpanded: true,
                          dropdownColor: AppColors.surfaceContainerHigh,
                          icon: const Icon(Icons.keyboard_arrow_down,
                              color: AppColors.textMuted),
                          items: brands.map((brand) {
                            return DropdownMenuItem<String>(
                              value: brand.id,
                              child: Row(
                                children: [
                                  Container(
                                    width: 24,
                                    height: 24,
                                    decoration: BoxDecoration(
                                      color: AppColors.surfaceContainerHigh,
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    clipBehavior: Clip.antiAlias,
                                    child: brand.logoUrl != null
                                        ? Image.network(
                                            brand.logoUrl!,
                                            fit: BoxFit.cover,
                                            errorBuilder: (context, error, stackTrace) =>
                                                const Icon(Icons.oil_barrel,
                                                    color: AppColors.primaryOrange,
                                                    size: 14),
                                          )
                                        : const Icon(Icons.oil_barrel,
                                            color: AppColors.primaryOrange,
                                            size: 14),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      brand.name,
                                      style: const TextStyle(
                                          color: AppColors.onSurface,
                                          fontSize: 13.5,
                                          fontWeight: FontWeight.w500),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  Text(
                                    brand.tier,
                                    style: const TextStyle(
                                      color: AppColors.textMuted,
                                      fontSize: 10.5,
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }).toList(),
                          onChanged: _isSaving
                              ? null
                              : (val) => setState(() => _selectedBrandId = val),
                        ),
                      ),
                    ),
                  const SizedBox(height: 16),

                  // Viscosity & Category Tag Row
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'VISCOSITY GRADE',
                              style: TextStyle(
                                color: AppColors.textMuted,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 1.0,
                              ),
                            ),
                            const SizedBox(height: 6),
                            TextField(
                              controller: _viscosityController,
                              style: const TextStyle(
                                  color: AppColors.onSurface, fontSize: 13),
                              decoration: InputDecoration(
                                hintText: '0W-40, 5W-30',
                                hintStyle: const TextStyle(
                                    color: AppColors.textMuted, fontSize: 12),
                                filled: true,
                                fillColor: AppColors.surfaceContainerLowest,
                                contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 12, vertical: 10),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(8),
                                  borderSide: BorderSide.none,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'CATEGORY TAG',
                              style: TextStyle(
                                color: AppColors.textMuted,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 1.0,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Container(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 10),
                              decoration: BoxDecoration(
                                color: AppColors.surfaceContainerLowest,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: DropdownButtonHideUnderline(
                                child: DropdownButton<String>(
                                  value: _selectedCategoryTag,
                                  isExpanded: true,
                                  dropdownColor: AppColors.surfaceContainerHigh,
                                  items: _categoryTags.map((tag) {
                                    return DropdownMenuItem(
                                      value: tag,
                                      child: Text(tag,
                                          style: const TextStyle(
                                              color: AppColors.onSurface,
                                              fontSize: 12)),
                                    );
                                  }).toList(),
                                  onChanged: (val) {
                                    if (val != null) {
                                      setState(
                                          () => _selectedCategoryTag = val);
                                    }
                                  },
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Formula Title
                  const Text(
                    'FORMULA / SUB-BRAND TITLE',
                    style: TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.0,
                    ),
                  ),
                  const SizedBox(height: 6),
                  TextField(
                    controller: _titleController,
                    style:
                        const TextStyle(color: AppColors.onSurface, fontSize: 13),
                    decoration: InputDecoration(
                      hintText: 'e.g. FS European Car Formula, ESP Emission Guard',
                      hintStyle: const TextStyle(
                          color: AppColors.textMuted, fontSize: 12),
                      filled: true,
                      fillColor: AppColors.surfaceContainerLowest,
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 10),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Composition
                  const Text(
                    'BASE COMPOSITION',
                    style: TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.0,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: _compositions.map((comp) {
                      final isSelected = _selectedComposition == comp;
                      return InkWell(
                        onTap: () => setState(() => _selectedComposition = comp),
                        borderRadius: BorderRadius.circular(8),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? AppColors.primaryOrange.withValues(alpha: 0.2)
                                : AppColors.surfaceContainerLowest,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: isSelected
                                  ? AppColors.primaryOrange
                                  : Colors.transparent,
                            ),
                          ),
                          child: Text(
                            comp,
                            style: TextStyle(
                              color: isSelected
                                  ? AppColors.primaryOrange
                                  : AppColors.onSurface,
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 16),

                  // OEM Approvals
                  const Text(
                    'OEM APPROVALS & SPECS',
                    style: TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.0,
                    ),
                  ),
                  const SizedBox(height: 6),
                  TextField(
                    controller: _oemSpecsController,
                    style:
                        const TextStyle(color: AppColors.onSurface, fontSize: 13),
                    decoration: InputDecoration(
                      hintText:
                          'e.g. Porsche A40, MB 229.5, VW 502 00, BMW LL-01',
                      hintStyle: const TextStyle(
                          color: AppColors.textMuted, fontSize: 12),
                      filled: true,
                      fillColor: AppColors.surfaceContainerLowest,
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 10),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Actions
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                            side: const BorderSide(color: AppColors.borderSlate),
                          ),
                          onPressed: _isSaving
                              ? null
                              : () => Navigator.of(context).pop(),
                          child: const Text('Cancel',
                              style: TextStyle(color: AppColors.textSecondary)),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primaryOrange,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          onPressed: (_isSaving || brands.isEmpty)
                              ? null
                              : () => _handlePublish(brands),
                          child: _isSaving
                              ? Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    const SizedBox(
                                      width: 16,
                                      height: 16,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.white,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Flexible(
                                      child: Text(
                                        _statusMessage.isNotEmpty
                                            ? _statusMessage
                                            : 'Saving...',
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 11,
                                          fontWeight: FontWeight.bold,
                                        ),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  ],
                                )
                              : const Text(
                                  'Publish Oil',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
