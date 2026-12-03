import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../data/models/car_price_model.dart';
import '../../../../data/models/package_model.dart';
import '../../../../data/models/vehicle_model.dart';
import '../../../../data/services/cloudinary_storage_service.dart';
import '../../../../state/admin_providers.dart';
import '../../../../state/providers.dart';
import '../../../../utils/app_image_picker.dart';
import '../../../widgets/express_seat_map.dart';

class AdminVehiclesView extends ConsumerStatefulWidget {
  const AdminVehiclesView({super.key});

  @override
  ConsumerState<AdminVehiclesView> createState() => _AdminVehiclesViewState();
}

class _AdminVehiclesViewState extends ConsumerState<AdminVehiclesView>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  static const List<String> _commonAmenities = [
    'AC',
    'VIP Recliner',
    'Recliner',
    'USB Port',
    'Blanket',
    'Water',
    'Private Driver',
    'Luggage Space',
    'Overhead Rack',
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isWide = MediaQuery.of(context).size.width > 900;

    return Padding(
      padding: EdgeInsets.all(isWide ? 28 : 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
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
                    'Vehicles & Fleet Management',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                  Text(
                    'Manage Express Coaches with seat maps and set Family Tour private charter rates',
                    style: TextStyle(fontSize: 13, color: Colors.grey),
                  ),
                ],
              ),
              ElevatedButton.icon(
                onPressed: () => _showVehicleDialog(null),
                icon: const Icon(Icons.add_circle_outline, size: 18),
                label: const Text('Add Vehicle'),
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
          const SizedBox(height: 16),

          // Sub-tabs: Master Fleet vs Family Charter Rates
          Container(
            decoration: BoxDecoration(
              color: Colors.grey.shade100,
              borderRadius: BorderRadius.circular(12),
            ),
            child: TabBar(
              controller: _tabController,
              labelColor: Colors.white,
              unselectedLabelColor: AppTheme.textPrimary,
              indicator: BoxDecoration(
                color: AppTheme.primary,
                borderRadius: BorderRadius.circular(10),
              ),
              indicatorSize: TabBarIndicatorSize.tab,
              dividerColor: Colors.transparent,
              tabs: const [
                Tab(
                  icon: Icon(Icons.directions_bus_outlined, size: 18),
                  text: 'Fleet Master List & Seat Maps',
                ),
                Tab(
                  icon: Icon(Icons.payments_outlined, size: 18),
                  text: 'Family Tour Charter Rates',
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildFleetTab(context),
                _buildFamilyRatesTab(context),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // =========================================================================
  // Tab 1: Fleet Master List & Express Seat Layouts
  // =========================================================================

  Widget _buildFleetTab(BuildContext context) {
    final vehiclesAsync = ref.watch(adminVehiclesProvider);

    return vehiclesAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Error loading vehicles: $e')),
      data: (vehicles) {
        if (vehicles.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.directions_bus_outlined,
                  size: 64,
                  color: Colors.grey.shade400,
                ),
                const SizedBox(height: 14),
                const Text(
                  'No vehicles configured yet.',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: Colors.grey,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Seed the 5 starter vehicles (Probox, Combi, VIP 2+1 Express, 45-Seat Express, 25-Seat Mini Express) or add your own.',
                  style: TextStyle(fontSize: 12, color: Colors.grey),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 10,
                  runSpacing: 8,
                  alignment: WrapAlignment.center,
                  children: [
                    ElevatedButton.icon(
                      onPressed: () async {
                        await ref
                            .read(adminVehiclesProvider.notifier)
                            .seedDefaultFleet();
                        if (mounted) {
                          ScaffoldMessenger.of(this.context).showSnackBar(
                            const SnackBar(
                              content: Text('Default fleet seeded!'),
                              backgroundColor: Colors.green,
                            ),
                          );
                        }
                      },
                      icon: const Icon(Icons.auto_awesome, size: 17),
                      label: const Text('Seed Default Fleet'),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => _showVehicleDialog(null),
                      icon: const Icon(Icons.add, size: 17),
                      label: const Text('Add Custom Vehicle'),
                    ),
                  ],
                ),
              ],
            ),
          );
        }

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
                mainAxisExtent: 266,
              ),
              itemCount: vehicles.length,
              itemBuilder: (ctx, i) => _buildVehicleCard(vehicles[i]),
            );
          },
        );
      },
    );
  }

  Widget _buildVehicleCard(VehicleModel vehicle) {
    final imageUrl = vehicle.pictureUrl;
    final iconData = vehicle.isExpress
        ? Icons.directions_bus_filled_rounded
        : (vehicle.vehicleType == VehicleModel.typeVan
            ? Icons.airport_shuttle_rounded
            : Icons.directions_car_rounded);

    return Card(
      elevation: 1.5,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Vehicle Image Header
          SizedBox(
            height: 108,
            width: double.infinity,
            child: Stack(
              fit: StackFit.expand,
              children: [
                if (imageUrl != null && imageUrl.isNotEmpty)
                  Image.network(
                    imageUrl,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => _vehicleFallback(iconData),
                  )
                else
                  _vehicleFallback(iconData),
                Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.black.withAlpha(40),
                        Colors.transparent,
                        Colors.black.withAlpha(155),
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
                      color: vehicle.isExpress
                          ? const Color(0xFF028A66)
                          : AppTheme.primary,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      vehicle.typeLabel,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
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
                      color: Colors.black.withAlpha(160),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      '${vehicle.computedSeatCapacity} Seats',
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
                    vehicle.name,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      shadows: [Shadow(color: Colors.black87, blurRadius: 6)],
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),

          // Details & Controls
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: [
                      if (vehicle.supportsSeatSelection)
                        _smallTag(
                          'Seat Map: ${vehicle.seatLayout} (${vehicle.seatRows} rows${vehicle.hasBackRowBench ? ' + bench' : ''})',
                          Colors.teal.shade50,
                          const Color(0xFF026C51),
                        )
                      else
                        _smallTag(
                          'Private Vehicle Charter',
                          Colors.blue.shade50,
                          AppTheme.primaryDark,
                        ),
                      if (vehicle.blockedSeats.isNotEmpty)
                        _smallTag(
                          'Guide/Blocked: ${vehicle.blockedSeats.join(', ')}',
                          Colors.orange.shade50,
                          Colors.orange.shade900,
                        ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  if (vehicle.amenities.isNotEmpty)
                    SizedBox(
                      height: 24,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: vehicle.amenities.length,
                        separatorBuilder: (_, _) => const SizedBox(width: 4),
                        itemBuilder: (_, idx) => Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.grey.shade100,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Center(
                            child: Text(
                              vehicle.amenities[idx],
                              style: TextStyle(
                                fontSize: 10,
                                color: Colors.grey.shade800,
                                fontWeight: FontWeight.w500,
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
                              value: vehicle.isActive,
                              activeThumbColor: AppTheme.primary,
                              onChanged: (val) async {
                                await ref
                                    .read(adminVehiclesProvider.notifier)
                                    .updateVehicle(
                                      vehicle.copyWith(isActive: val),
                                    );
                              },
                            ),
                          ),
                          Text(
                            vehicle.isActive ? 'Active' : 'Hidden',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: vehicle.isActive
                                  ? const Color(0xFF028A66)
                                  : Colors.grey,
                            ),
                          ),
                        ],
                      ),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (vehicle.supportsSeatSelection)
                            IconButton(
                              tooltip: 'Preview Seat Map',
                              icon: const Icon(
                                Icons.event_seat_outlined,
                                size: 18,
                                color: Color(0xFF028A66),
                              ),
                              visualDensity: VisualDensity.compact,
                              onPressed: () => _showSeatPreviewDialog(vehicle),
                            ),
                          IconButton(
                            tooltip: 'Edit Vehicle',
                            icon: const Icon(
                              Icons.edit_outlined,
                              size: 18,
                              color: AppTheme.primary,
                            ),
                            visualDensity: VisualDensity.compact,
                            onPressed: () => _showVehicleDialog(vehicle),
                          ),
                          IconButton(
                            tooltip: 'Delete Vehicle',
                            icon: const Icon(
                              Icons.delete_outline,
                              size: 18,
                              color: Colors.red,
                            ),
                            visualDensity: VisualDensity.compact,
                            onPressed: () => _confirmDeleteVehicle(vehicle),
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

  Widget _vehicleFallback(IconData iconData) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF0F3057), AppTheme.primary],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Center(child: Icon(iconData, color: Colors.white54, size: 42)),
    );
  }

  Widget _smallTag(String text, Color bg, Color fg) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        text,
        style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: fg),
      ),
    );
  }

  void _showSeatPreviewDialog(VehicleModel vehicle) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('${vehicle.name} — Seat Map'),
        content: SizedBox(
          width: 420,
          child: SingleChildScrollView(
            child: ExpressSeatMap(
              seatLayout: vehicle.seatLayout,
              seatRows: vehicle.seatRows,
              hasBackRowBench: vehicle.hasBackRowBench,
              blockedSeats: vehicle.blockedSeats,
              vehicleTitle: vehicle.name,
              isPreviewOnly: true,
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  void _showVehicleDialog(VehicleModel? existing) {
    final isEditing = existing != null;
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final capacityCtrl = TextEditingController(
      text: (existing?.seatCapacity ?? 4).toString(),
    );
    final charterCtrl = TextEditingController(
      text: (existing?.defaultCharterPrice ?? 350000).toString(),
    );

    String vehicleType = existing?.vehicleType ?? VehicleModel.typeExpress;
    String seatLayout = existing?.seatLayout == VehicleModel.layout2Plus1 ||
            existing?.seatLayout == VehicleModel.layout2Plus2
        ? existing!.seatLayout
        : VehicleModel.layout2Plus1;
    int seatRows = (existing?.seatRows ?? 9).clamp(3, 15);
    bool hasBackBench = existing?.hasBackRowBench ?? false;
    bool isActive = existing?.isActive ?? true;
    final blockedSeats = Set<String>.from(existing?.blockedSeats ?? const ['1A']);
    final selectedAmenities = Set<String>.from(
      existing?.amenities ?? const ['AC', 'Recliner'],
    );

    Uint8List? pickedBytes;
    String? pickedFileName;
    String? currentPicture = existing?.picture;
    bool isSaving = false;
    String? errorText;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogCtx) => StatefulBuilder(
        builder: (dialogCtx, setDialogState) {
          final isExpress = vehicleType == VehicleModel.typeExpress;
          final computedSeats = isExpress
              ? VehicleModel.buildSeatGrid(
                  seatLayout: seatLayout,
                  seatRows: seatRows,
                  hasBackRowBench: hasBackBench,
                ).expand((r) => r).whereType<String>().length
              : (int.tryParse(capacityCtrl.text.trim()) ?? 4);

          return AlertDialog(
            title: Text(isEditing ? 'Edit Vehicle' : 'Add Vehicle to Fleet'),
            content: SizedBox(
              width: MediaQuery.of(context).size.width < 560
                  ? double.maxFinite
                  : 520,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Photo Upload (Cloudinary: vehicles preset)
                    InkWell(
                      onTap: isSaving
                          ? null
                          : () async {
                              final picked = await pickImageFromDevice();
                              if (picked == null) return;
                              setDialogState(() {
                                pickedBytes = picked.bytes;
                                pickedFileName = picked.name;
                              });
                            },
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        height: 115,
                        width: double.infinity,
                        decoration: BoxDecoration(
                          color: Colors.grey.shade100,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.grey.shade300),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: pickedBytes != null
                            ? Image.memory(pickedBytes!, fit: BoxFit.cover)
                            : (currentPicture != null &&
                                    currentPicture!.isNotEmpty)
                                ? Image.network(
                                    VehicleModel(
                                      id: 0,
                                      name: '',
                                      vehicleType: vehicleType,
                                      seatCapacity: 4,
                                      picture: currentPicture,
                                    ).pictureUrl!,
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, _, _) => const Center(
                                      child: Icon(Icons.directions_bus),
                                    ),
                                  )
                                : Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(
                                        Icons.add_a_photo_outlined,
                                        size: 28,
                                        color: Colors.grey.shade600,
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        'Upload Vehicle Photo (Cloudinary: vehicles)',
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: Colors.grey.shade700,
                                        ),
                                      ),
                                    ],
                                  ),
                      ),
                    ),
                    const SizedBox(height: 12),

                    TextField(
                      controller: nameCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Vehicle Name *',
                        hintText: 'e.g. Scania VIP 2+1 Express',
                      ),
                    ),
                    const SizedBox(height: 12),

                    DropdownButtonFormField<String>(
                      initialValue: vehicleType,
                      decoration: const InputDecoration(
                        labelText: 'Vehicle Category *',
                      ),
                      items: const [
                        DropdownMenuItem(
                          value: VehicleModel.typeExpress,
                          child: Text('Express Coach (Seat Selection Enabled)'),
                        ),
                        DropdownMenuItem(
                          value: VehicleModel.typeVan,
                          child: Text('Van / Toyota HiAce / Combi'),
                        ),
                        DropdownMenuItem(
                          value: VehicleModel.typePrivateCar,
                          child: Text('Private Car / Probox / Sedan'),
                        ),
                      ],
                      onChanged: isSaving
                          ? null
                          : (val) {
                              if (val == null) return;
                              setDialogState(() => vehicleType = val);
                            },
                    ),
                    const SizedBox(height: 12),

                    if (isExpress) ...[
                      Row(
                        children: [
                          Expanded(
                            child: DropdownButtonFormField<String>(
                              initialValue: seatLayout,
                              decoration: const InputDecoration(
                                labelText: 'Seat Layout',
                              ),
                              items: const [
                                DropdownMenuItem(
                                  value: VehicleModel.layout2Plus1,
                                  child: Text('2 + 1 (VIP)'),
                                ),
                                DropdownMenuItem(
                                  value: VehicleModel.layout2Plus2,
                                  child: Text('2 + 2 (Standard)'),
                                ),
                              ],
                              onChanged: isSaving
                                  ? null
                                  : (val) {
                                      if (val == null) return;
                                      setDialogState(() => seatLayout = val);
                                    },
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: DropdownButtonFormField<int>(
                              initialValue: seatRows,
                              decoration: const InputDecoration(
                                labelText: 'Seat Rows',
                              ),
                              items: List.generate(13, (i) => i + 3)
                                  .map(
                                    (r) => DropdownMenuItem(
                                      value: r,
                                      child: Text('$r Rows'),
                                    ),
                                  )
                                  .toList(),
                              onChanged: isSaving
                                  ? null
                                  : (val) {
                                      if (val == null) return;
                                      setDialogState(() => seatRows = val);
                                    },
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text(
                          'Include Middle Back-Row Seat (e.g. 25 / 45 seat bus)',
                          style: TextStyle(fontSize: 12),
                        ),
                        subtitle: Text(
                          'Computed total seats: $computedSeats',
                          style: const TextStyle(
                            fontSize: 11,
                            color: AppTheme.primary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        value: hasBackBench,
                        onChanged: isSaving
                            ? null
                            : (val) => setDialogState(() => hasBackBench = val),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Tap seats below to mark default Tour Guide / Reserved seats:',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: Colors.grey,
                        ),
                      ),
                      const SizedBox(height: 8),
                      ExpressSeatMap(
                        seatLayout: seatLayout,
                        seatRows: seatRows,
                        hasBackRowBench: hasBackBench,
                        blockedSeats: blockedSeats.toList(),
                        vehicleTitle: nameCtrl.text.trim().isNotEmpty
                            ? nameCtrl.text.trim()
                            : 'Live Seat Layout Preview',
                        isPreviewOnly: true,
                        onToggleBlockedSeat: (code, currentlyBlocked) {
                          setDialogState(() {
                            if (currentlyBlocked) {
                              blockedSeats.remove(code);
                            } else {
                              blockedSeats.add(code);
                            }
                          });
                        },
                      ),
                    ] else ...[
                      TextField(
                        controller: capacityCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Max Passenger Capacity *',
                          hintText: 'e.g. 4 or 8',
                        ),
                      ),
                    ],
                    const SizedBox(height: 12),

                    TextField(
                      controller: charterCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Default Charter Rate (MMK)',
                        hintText: 'e.g. 350000',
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
                    const SizedBox(height: 8),

                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text(
                        'Active (Available in Fleet)',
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
                        if (name.isEmpty) {
                          setDialogState(
                            () => errorText = 'Please enter a vehicle name.',
                          );
                          return;
                        }

                        setDialogState(() {
                          isSaving = true;
                          errorText = null;
                        });

                        try {
                          if (pickedBytes != null) {
                            currentPicture = await ref
                                .read(packageRepositoryProvider)
                                .uploadImage(
                                  bytes: pickedBytes!,
                                  originalName:
                                      pickedFileName ?? 'vehicle.jpg',
                                  bucket:
                                      CloudinaryStorageService.vehiclesFolder,
                                  prefix: 'vehicle',
                                );
                          }

                          final validCodes = isExpress
                              ? VehicleModel.buildSeatGrid(
                                  seatLayout: seatLayout,
                                  seatRows: seatRows,
                                  hasBackRowBench: hasBackBench,
                                ).expand((r) => r).whereType<String>().toSet()
                              : <String>{};

                          final model = VehicleModel(
                            id: existing?.id ?? 0,
                            name: name,
                            vehicleType: vehicleType,
                            seatCapacity: computedSeats.clamp(1, 80),
                            seatLayout: isExpress
                                ? seatLayout
                                : VehicleModel.layoutNone,
                            seatRows: isExpress ? seatRows : 0,
                            hasBackRowBench: isExpress ? hasBackBench : false,
                            blockedSeats: isExpress
                                ? blockedSeats
                                    .where((s) => validCodes.contains(s))
                                    .toList()
                                : const [],
                            amenities: selectedAmenities.toList(),
                            picture: currentPicture,
                            defaultCharterPrice:
                                int.tryParse(charterCtrl.text.trim()) ?? 0,
                            isActive: isActive,
                          );

                          if (isEditing) {
                            await ref
                                .read(adminVehiclesProvider.notifier)
                                .updateVehicle(model);
                          } else {
                            await ref
                                .read(adminVehiclesProvider.notifier)
                                .addVehicle(model);
                          }

                          if (dialogCtx.mounted) Navigator.pop(dialogCtx);
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  isEditing
                                      ? 'Vehicle "$name" updated!'
                                      : 'Vehicle "$name" added to fleet!',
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
                    : Text(isEditing ? 'Save Vehicle' : 'Add Vehicle'),
              ),
            ],
          );
        },
      ),
    );
  }

  void _confirmDeleteVehicle(VehicleModel vehicle) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: Colors.red),
            SizedBox(width: 8),
            Text('Delete Vehicle?'),
          ],
        ),
        content: Text(
          'Are you sure you want to remove "${vehicle.name}" from the fleet?',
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
              await ref
                  .read(adminVehiclesProvider.notifier)
                  .deleteVehicle(vehicle.id);
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Vehicle "${vehicle.name}" deleted.')),
                );
              }
            },
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  // =========================================================================
  // Tab 2: Family Tour Charter Rates (Existing functionality preserved)
  // =========================================================================

  Widget _buildFamilyRatesTab(BuildContext context) {
    final packagesAsync = ref.watch(adminPackagesProvider);
    final packageRepo = ref.watch(packageRepositoryProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.blue.shade50,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: Colors.blue.shade100),
          ),
          child: const Row(
            children: [
              Icon(Icons.directions_car, color: AppTheme.primary, size: 24),
              SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Family Tour Private Vehicle Tiers',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                        color: AppTheme.primaryDark,
                      ),
                    ),
                    Text(
                      'Probox (1–4 Pax)  •  Toyota HiAce/Combi (1–8 Pax)  •  Mini Express Coach (1–25 Pax)',
                      style: TextStyle(fontSize: 12, color: Colors.black87),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Expanded(
          child: packagesAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => Center(child: Text('Error: $e')),
            data: (packages) {
              return ListView.builder(
                itemCount: packages.length,
                itemBuilder: (ctx, i) {
                  final p = packages[i];
                  return FutureBuilder<CarPriceModel?>(
                    future: packageRepo.getCarPriceByPackage(p.id),
                    builder: (context, snapshot) {
                      final carPrice = snapshot.data;

                      return Card(
                        margin: const EdgeInsets.only(bottom: 12),
                        elevation: 1,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: LayoutBuilder(
                            builder: (context, constraints) {
                              final isCompact = constraints.maxWidth < 650;

                              final badges = Wrap(
                                spacing: 8,
                                runSpacing: 6,
                                children: [
                                  _buildCarBadge(
                                    'Probox (4 Pax)',
                                    carPrice != null
                                        ? Formatters.formatCurrency(
                                            carPrice.car1Price,
                                          )
                                        : '350,000 MMK',
                                  ),
                                  _buildCarBadge(
                                    'Combi (8 Pax)',
                                    carPrice != null
                                        ? Formatters.formatCurrency(
                                            carPrice.car2Price,
                                          )
                                        : '700,000 MMK',
                                  ),
                                  _buildCarBadge(
                                    'Express (25 Pax)',
                                    carPrice != null
                                        ? Formatters.formatCurrency(
                                            carPrice.car3Price,
                                          )
                                        : '1,500,000 MMK',
                                  ),
                                ],
                              );

                              final updateButton = ElevatedButton.icon(
                                onPressed: () =>
                                    _showEditCarPriceDialog(context, p, carPrice),
                                icon: const Icon(Icons.edit, size: 16),
                                label: const Text('Update Rates'),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppTheme.primary,
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 8,
                                  ),
                                ),
                              );

                              if (isCompact) {
                                return Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        CircleAvatar(
                                          radius: 20,
                                          backgroundColor:
                                              AppTheme.primary.withAlpha(25),
                                          child: const Icon(
                                            Icons.commute,
                                            color: AppTheme.primary,
                                            size: 20,
                                          ),
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Text(
                                            p.name,
                                            style: const TextStyle(
                                              fontWeight: FontWeight.bold,
                                              fontSize: 15,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 10),
                                    badges,
                                    const SizedBox(height: 12),
                                    Align(
                                      alignment: Alignment.centerRight,
                                      child: updateButton,
                                    ),
                                  ],
                                );
                              }

                              return Row(
                                children: [
                                  CircleAvatar(
                                    radius: 24,
                                    backgroundColor:
                                        AppTheme.primary.withAlpha(25),
                                    child: const Icon(
                                      Icons.commute,
                                      color: AppTheme.primary,
                                    ),
                                  ),
                                  const SizedBox(width: 16),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          p.name,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 15,
                                          ),
                                        ),
                                        const SizedBox(height: 6),
                                        badges,
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  updateButton,
                                ],
                              );
                            },
                          ),
                        ),
                      );
                    },
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildCarBadge(String label, String price) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.grey.shade100,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        '$label: $price',
        style: TextStyle(
          fontSize: 11,
          color: Colors.grey.shade800,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  void _showEditCarPriceDialog(
    BuildContext context,
    PackageModel p,
    CarPriceModel? current,
  ) {
    final car1Ctrl =
        TextEditingController(text: current?.car1Price.toString() ?? '350000');
    final car2Ctrl =
        TextEditingController(text: current?.car2Price.toString() ?? '700000');
    final car3Ctrl =
        TextEditingController(text: current?.car3Price.toString() ?? '1500000');

    showDialog(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: Text('Edit Vehicle Rates: ${p.name}'),
        content: SizedBox(
          width: MediaQuery.of(context).size.width < 450 ? double.maxFinite : 400,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: car1Ctrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Probox (Max 4 Tourists) MMK *',
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: car2Ctrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Toyota Combi (Max 8 Tourists) MMK *',
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: car3Ctrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Express Coach (Max 25 Tourists) MMK *',
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              final c1 = int.tryParse(car1Ctrl.text.trim()) ?? 0;
              final c2 = int.tryParse(car2Ctrl.text.trim()) ?? 0;
              final c3 = int.tryParse(car3Ctrl.text.trim()) ?? 0;
              Navigator.pop(dialogCtx);

              final model = CarPriceModel(
                id: current?.id ?? 0,
                packageId: p.id,
                car1Price: c1,
                car2Price: c2,
                car3Price: c3,
              );

              final repo = ref.read(packageRepositoryProvider);
              await repo.saveCarPrice(model);
              setState(() {});

              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Vehicle rates updated for ${p.name}!')),
                );
              }
            },
            child: const Text('Save Rates'),
          ),
        ],
      ),
    );
  }
}
