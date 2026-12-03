import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../data/models/hotel_model.dart';
import '../../../../data/models/subcategory_model.dart';
import '../../../../data/services/cloudinary_storage_service.dart';
import '../../../../state/admin_providers.dart';
import '../../../../state/providers.dart';
import '../../../../utils/app_image_picker.dart';

class AdminHotelsView extends ConsumerStatefulWidget {
  const AdminHotelsView({super.key});

  @override
  ConsumerState<AdminHotelsView> createState() => _AdminHotelsViewState();
}

class _AdminHotelsViewState extends ConsumerState<AdminHotelsView> {
  final _searchController = TextEditingController();
  int? _filterSubcategoryId;

  static const List<String> _commonAmenities = [
    'Free Wi-Fi',
    'Breakfast',
    'Swimming Pool',
    'Air Conditioning',
    'Beachfront',
    'Restaurant',
    'Airport Shuttle',
    'Spa',
    'Mountain View',
  ];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final hotelsAsync = ref.watch(adminHotelsProvider);
    final subcategoriesAsync = ref.watch(adminSubcategoriesProvider);
    final subcategories = subcategoriesAsync.asData?.value ?? [];
    final isWide = MediaQuery.of(context).size.width > 900;

    return Padding(
      padding: EdgeInsets.all(isWide ? 28 : 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            runSpacing: 12,
            children: [
              const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Partner Hotels Directory',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                  Text(
                    'Manage partner hotels tourists can choose when booking (0 MMK = Standard Included, >0 = Per-Person Upgrade)',
                    style: TextStyle(fontSize: 13, color: Colors.grey),
                  ),
                ],
              ),
              ElevatedButton.icon(
                onPressed: () => _showHotelDialog(null, subcategories),
                icon: const Icon(Icons.add_business_outlined, size: 18),
                label: const Text('Add Hotel'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 12,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),

          // Search + Destination Filter
          Wrap(
            spacing: 12,
            runSpacing: 10,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              SizedBox(
                width: isWide ? 340 : double.infinity,
                height: 44,
                child: TextField(
                  controller: _searchController,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    hintText: 'Search hotel name, location, or room type...',
                    prefixIcon: const Icon(Icons.search, size: 20),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 14),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    isDense: true,
                    suffixIcon: _searchController.text.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear, size: 18),
                            onPressed: () {
                              _searchController.clear();
                              setState(() {});
                            },
                          )
                        : null,
                  ),
                ),
              ),
              SizedBox(
                width: isWide ? 280 : double.infinity,
                height: 44,
                child: DropdownButtonFormField<int?>(
                  initialValue: _filterSubcategoryId,
                  isExpanded: true,
                  decoration: InputDecoration(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    isDense: true,
                  ),
                  items: [
                    const DropdownMenuItem<int?>(
                      value: null,
                      child: Text('All Destinations'),
                    ),
                    ...subcategories.map(
                      (s) => DropdownMenuItem<int?>(
                        value: s.id,
                        child: Text(
                          s.name,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                  ],
                  onChanged: (val) =>
                      setState(() => _filterSubcategoryId = val),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),

          // Hotels List / Grid
          Expanded(
            child: hotelsAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (err, _) => Center(child: Text('Error loading hotels: $err')),
              data: (hotels) {
                final query = _searchController.text.trim().toLowerCase();
                final filtered = hotels.where((h) {
                  if (_filterSubcategoryId != null &&
                      h.subcategoryId != _filterSubcategoryId) {
                    return false;
                  }
                  if (query.isEmpty) return true;
                  return h.name.toLowerCase().contains(query) ||
                      h.location.toLowerCase().contains(query) ||
                      h.roomType.toLowerCase().contains(query);
                }).toList();

                if (filtered.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.hotel_outlined,
                          size: 64,
                          color: Colors.grey.shade400,
                        ),
                        const SizedBox(height: 14),
                        const Text(
                          'No partner hotels found yet.',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: Colors.grey,
                          ),
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'Click "Add Hotel" to register hotels and link them to tour packages.',
                          style: TextStyle(fontSize: 12, color: Colors.grey),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  );
                }

                final subcatNames = {
                  for (final s in subcategories) s.id: s.name,
                };

                return LayoutBuilder(
                  builder: (context, constraints) {
                    final crossAxisCount = constraints.maxWidth > 1180
                        ? 3
                        : (constraints.maxWidth > 720 ? 2 : 1);

                    return GridView.builder(
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: crossAxisCount,
                        crossAxisSpacing: 16,
                        mainAxisSpacing: 16,
                        mainAxisExtent: 268,
                      ),
                      itemCount: filtered.length,
                      itemBuilder: (ctx, i) {
                        final h = filtered[i];
                        return _buildHotelCard(
                          h,
                          subcatNames[h.subcategoryId],
                          subcategories,
                        );
                      },
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHotelCard(
    HotelModel hotel,
    String? destinationName,
    List<SubcategoryModel> subcategories,
  ) {
    final imageUrl = hotel.pictureUrl;
    return Card(
      elevation: 1.5,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top Cover + Star & Price badges
          SizedBox(
            height: 112,
            width: double.infinity,
            child: Stack(
              fit: StackFit.expand,
              children: [
                if (imageUrl != null && imageUrl.isNotEmpty)
                  Image.network(
                    imageUrl,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => _hotelImageFallback(),
                  )
                else
                  _hotelImageFallback(),
                Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.black.withAlpha(45),
                        Colors.transparent,
                        Colors.black.withAlpha(140),
                      ],
                    ),
                  ),
                ),
                Positioned(
                  top: 8,
                  left: 8,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black.withAlpha(165),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: List.generate(
                        hotel.starRating,
                        (_) => const Icon(
                          Icons.star_rounded,
                          size: 13,
                          color: Colors.amber,
                        ),
                      ),
                    ),
                  ),
                ),
                Positioned(
                  top: 8,
                  right: 8,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: hotel.isIncluded
                          ? const Color(0xFF028A66)
                          : AppTheme.primary,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      hotel.isIncluded
                          ? 'Included (+0)'
                          : '+${Formatters.formatCurrency(hotel.extraPrice)}/pax',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
                Positioned(
                  bottom: 8,
                  left: 10,
                  right: 10,
                  child: Text(
                    hotel.name,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                      shadows: [Shadow(color: Colors.black87, blurRadius: 6)],
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),

          // Details & Actions
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.location_on_outlined,
                        size: 14,
                        color: Colors.grey,
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          hotel.location.isNotEmpty
                              ? hotel.location
                              : (destinationName ?? 'General Destination'),
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey.shade700,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Row(
                    children: [
                      const Icon(
                        Icons.bed_outlined,
                        size: 14,
                        color: AppTheme.primary,
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          hotel.roomType,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  if (destinationName != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      'Destination: $destinationName',
                      style: TextStyle(
                        fontSize: 11,
                        color: Colors.grey.shade600,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                  const SizedBox(height: 6),
                  if (hotel.amenities.isNotEmpty)
                    SizedBox(
                      height: 24,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: hotel.amenities.length,
                        separatorBuilder: (_, _) => const SizedBox(width: 4),
                        itemBuilder: (_, idx) => Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.blue.shade50,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Center(
                            child: Text(
                              hotel.amenities[idx],
                              style: TextStyle(
                                fontSize: 10,
                                color: Colors.blue.shade800,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  const Spacer(),
                  const Divider(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Transform.scale(
                            scale: 0.78,
                            child: Switch(
                              value: hotel.isActive,
                              activeThumbColor: AppTheme.primary,
                              onChanged: (val) async {
                                await ref
                                    .read(adminHotelsProvider.notifier)
                                    .updateHotel(hotel.copyWith(isActive: val));
                              },
                            ),
                          ),
                          Text(
                            hotel.isActive ? 'Active' : 'Hidden',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: hotel.isActive
                                  ? const Color(0xFF028A66)
                                  : Colors.grey,
                            ),
                          ),
                        ],
                      ),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            tooltip: 'Edit Hotel',
                            icon: const Icon(
                              Icons.edit_outlined,
                              size: 18,
                              color: AppTheme.primary,
                            ),
                            visualDensity: VisualDensity.compact,
                            onPressed: () =>
                                _showHotelDialog(hotel, subcategories),
                          ),
                          IconButton(
                            tooltip: 'Delete Hotel',
                            icon: const Icon(
                              Icons.delete_outline,
                              size: 18,
                              color: Colors.red,
                            ),
                            visualDensity: VisualDensity.compact,
                            onPressed: () => _confirmDeleteHotel(hotel),
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _hotelImageFallback() {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [AppTheme.primaryDark, AppTheme.primary],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: const Center(
        child: Icon(Icons.hotel_rounded, color: Colors.white54, size: 42),
      ),
    );
  }

  void _showHotelDialog(
    HotelModel? existing,
    List<SubcategoryModel> subcategories,
  ) {
    final isEditing = existing != null;
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final locationCtrl = TextEditingController(text: existing?.location ?? '');
    final roomTypeCtrl = TextEditingController(
      text: existing?.roomType ?? 'Standard Twin / Double (Breakfast Included)',
    );
    final extraPriceCtrl = TextEditingController(
      text: (existing?.extraPrice ?? 0).toString(),
    );
    final descCtrl = TextEditingController(text: existing?.description ?? '');

    int? selectedSubcategoryId = existing?.subcategoryId;
    int starRating = existing?.starRating ?? 3;
    bool isActive = existing?.isActive ?? true;
    final selectedAmenities = Set<String>.from(
      existing?.amenities ?? const ['Free Wi-Fi', 'Breakfast', 'Air Conditioning'],
    );

    Uint8List? pickedBytes1;
    String? pickedName1;
    Uint8List? pickedBytes2;
    String? pickedName2;
    String? currentPic1 = existing?.picture1;
    String? currentPic2 = existing?.picture2;

    bool isSaving = false;
    String? errorText;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogCtx) => StatefulBuilder(
        builder: (dialogCtx, setDialogState) {
          return AlertDialog(
            title: Text(isEditing ? 'Edit Partner Hotel' : 'Add Partner Hotel'),
            content: SizedBox(
              width: MediaQuery.of(context).size.width < 560
                  ? double.maxFinite
                  : 520,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Photos row (Cloudinary `hotels` preset)
                    const Text(
                      'Hotel Photos (Cloudinary: hotels)',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: _buildPhotoSlot(
                            label: 'Cover Photo',
                            bytes: pickedBytes1,
                            existingUrl: HotelModel(
                              id: 0,
                              name: '',
                              location: '',
                              roomType: '',
                              picture1: currentPic1,
                            ).pictureUrl,
                            onPick: isSaving
                                ? null
                                : () async {
                                    final picked =
                                        await pickImageFromDevice();
                                    if (picked == null) return;
                                    setDialogState(() {
                                      pickedBytes1 = picked.bytes;
                                      pickedName1 = picked.name;
                                    });
                                  },
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _buildPhotoSlot(
                            label: 'Photo 2 (Optional)',
                            bytes: pickedBytes2,
                            existingUrl: HotelModel(
                              id: 0,
                              name: '',
                              location: '',
                              roomType: '',
                              picture1: currentPic2,
                            ).pictureUrl,
                            onPick: isSaving
                                ? null
                                : () async {
                                    final picked =
                                        await pickImageFromDevice();
                                    if (picked == null) return;
                                    setDialogState(() {
                                      pickedBytes2 = picked.bytes;
                                      pickedName2 = picked.name;
                                    });
                                  },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),

                    TextField(
                      controller: nameCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Hotel Name *',
                        hintText: 'e.g. Amazing Bagan Resort',
                      ),
                    ),
                    const SizedBox(height: 12),

                    DropdownButtonFormField<int?>(
                      initialValue: subcategories
                              .any((s) => s.id == selectedSubcategoryId)
                          ? selectedSubcategoryId
                          : null,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Destination / Subcategory (Optional)',
                      ),
                      items: [
                        const DropdownMenuItem<int?>(
                          value: null,
                          child: Text('Any / Multiple Destinations'),
                        ),
                        ...subcategories.map(
                          (s) => DropdownMenuItem<int?>(
                            value: s.id,
                            child: Text(
                              s.name,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                      ],
                      onChanged: isSaving
                          ? null
                          : (val) =>
                              setDialogState(() => selectedSubcategoryId = val),
                    ),
                    const SizedBox(height: 12),

                    TextField(
                      controller: locationCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Location / Area *',
                        hintText: 'e.g. Nyaung-U, Bagan',
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Star Rating Selector
                    Row(
                      children: [
                        const Text(
                          'Star Rating:',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(width: 8),
                        ...List.generate(5, (idx) {
                          final starVal = idx + 1;
                          return IconButton(
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(
                              minWidth: 32,
                              minHeight: 32,
                            ),
                            icon: Icon(
                              starVal <= starRating
                                  ? Icons.star_rounded
                                  : Icons.star_border_rounded,
                              color: Colors.amber,
                              size: 26,
                            ),
                            onPressed: isSaving
                                ? null
                                : () =>
                                    setDialogState(() => starRating = starVal),
                          );
                        }),
                        Text(
                          '$starRating-Star',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey.shade700,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),

                    TextField(
                      controller: roomTypeCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Room Type *',
                        hintText:
                            'e.g. Deluxe Twin / Double (Breakfast Included)',
                      ),
                    ),
                    const SizedBox(height: 12),

                    TextField(
                      controller: extraPriceCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText:
                            'Upgrade Fee per Person (MMK) — 0 = Included Standard *',
                        hintText: '0 for included standard hotel, e.g. 50000',
                      ),
                    ),
                    const SizedBox(height: 12),

                    const Text(
                      'Amenities',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: _commonAmenities.map((amenity) {
                        final selected = selectedAmenities.contains(amenity);
                        return FilterChip(
                          label: Text(
                            amenity,
                            style: const TextStyle(fontSize: 11),
                          ),
                          selected: selected,
                          selectedColor: AppTheme.primary.withAlpha(35),
                          onSelected: isSaving
                              ? null
                              : (val) {
                                  setDialogState(() {
                                    if (val) {
                                      selectedAmenities.add(amenity);
                                    } else {
                                      selectedAmenities.remove(amenity);
                                    }
                                  });
                                },
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 12),

                    TextField(
                      controller: descCtrl,
                      maxLines: 3,
                      decoration: const InputDecoration(
                        labelText: 'Description / Notes (Optional)',
                        hintText:
                            'Key highlights, pool/beach access, check-in details...',
                      ),
                    ),
                    const SizedBox(height: 8),

                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text(
                        'Active (Visible to Tourists)',
                        style: TextStyle(fontSize: 13),
                      ),
                      value: isActive,
                      onChanged: isSaving
                          ? null
                          : (val) => setDialogState(() => isActive = val),
                    ),

                    if (errorText != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        errorText!,
                        style: const TextStyle(
                          color: Colors.red,
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: isSaving ? null : () => Navigator.pop(dialogCtx),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: isSaving
                    ? null
                    : () async {
                        final name = nameCtrl.text.trim();
                        final location = locationCtrl.text.trim();
                        final roomType = roomTypeCtrl.text.trim();
                        final extraPrice =
                            int.tryParse(extraPriceCtrl.text.trim()) ?? -1;

                        if (name.isEmpty ||
                            location.isEmpty ||
                            roomType.isEmpty) {
                          setDialogState(
                            () => errorText =
                                'Please enter Hotel Name, Location, and Room Type.',
                          );
                          return;
                        }
                        if (extraPrice < 0) {
                          setDialogState(
                            () => errorText =
                                'Upgrade fee must be 0 (Included) or a positive number.',
                          );
                          return;
                        }

                        setDialogState(() {
                          isSaving = true;
                          errorText = null;
                        });

                        try {
                          final repo = ref.read(packageRepositoryProvider);
                          if (pickedBytes1 != null) {
                            currentPic1 = await repo.uploadImage(
                              bytes: pickedBytes1!,
                              originalName: pickedName1 ?? 'hotel_1.jpg',
                              bucket: CloudinaryStorageService.hotelsFolder,
                              prefix: 'hotel',
                            );
                          }
                          if (pickedBytes2 != null) {
                            currentPic2 = await repo.uploadImage(
                              bytes: pickedBytes2!,
                              originalName: pickedName2 ?? 'hotel_2.jpg',
                              bucket: CloudinaryStorageService.hotelsFolder,
                              prefix: 'hotel',
                            );
                          }

                          final model = HotelModel(
                            id: existing?.id ?? 0,
                            name: name,
                            subcategoryId: selectedSubcategoryId,
                            location: location,
                            starRating: starRating,
                            roomType: roomType,
                            extraPrice: extraPrice,
                            amenities: selectedAmenities.toList(),
                            picture1: currentPic1,
                            picture2: currentPic2,
                            description: descCtrl.text.trim(),
                            isActive: isActive,
                          );

                          if (isEditing) {
                            await ref
                                .read(adminHotelsProvider.notifier)
                                .updateHotel(model);
                          } else {
                            await ref
                                .read(adminHotelsProvider.notifier)
                                .addHotel(model);
                          }

                          if (dialogCtx.mounted) Navigator.pop(dialogCtx);
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  isEditing
                                      ? 'Hotel "$name" updated!'
                                      : 'Hotel "$name" added!',
                                ),
                                backgroundColor: Colors.green,
                              ),
                            );
                          }
                        } catch (e) {
                          setDialogState(() {
                            isSaving = false;
                            errorText = 'Save failed: $e';
                          });
                        }
                      },
                child: isSaving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : Text(isEditing ? 'Save Changes' : 'Add Hotel'),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildPhotoSlot({
    required String label,
    required Uint8List? bytes,
    required String? existingUrl,
    required VoidCallback? onPick,
  }) {
    return InkWell(
      onTap: onPick,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        height: 100,
        decoration: BoxDecoration(
          color: Colors.grey.shade100,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: Colors.grey.shade300),
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (bytes != null)
              Image.memory(bytes, fit: BoxFit.cover)
            else if (existingUrl != null && existingUrl.isNotEmpty)
              Image.network(
                existingUrl,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => const Icon(Icons.broken_image),
              )
            else
              Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.add_a_photo_outlined,
                    size: 24,
                    color: Colors.grey.shade600,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    label,
                    style: TextStyle(fontSize: 11, color: Colors.grey.shade700),
                  ),
                ],
              ),
            if (bytes != null || (existingUrl != null && existingUrl.isNotEmpty))
              Positioned(
                bottom: 4,
                right: 4,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.black54,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: const Text(
                    'Change',
                    style: TextStyle(color: Colors.white, fontSize: 10),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  void _confirmDeleteHotel(HotelModel hotel) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: Colors.red),
            SizedBox(width: 8),
            Text('Delete Hotel?'),
          ],
        ),
        content: Text(
          'Are you sure you want to remove "${hotel.name}" from Partner Hotels?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            onPressed: () async {
              Navigator.pop(ctx);
              await ref.read(adminHotelsProvider.notifier).deleteHotel(hotel.id);
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Hotel "${hotel.name}" deleted.')),
                );
              }
            },
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }
}
