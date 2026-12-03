import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../data/models/booking_model.dart';
import '../../../../data/models/package_model.dart';
import '../../../../data/models/trip_date_model.dart';
import '../../../../data/models/vehicle_model.dart';
import '../../../../state/admin_providers.dart';
import '../../../../state/providers.dart';
import '../../../widgets/express_seat_map.dart';
import '../../booking/voucher_screen.dart';

class AdminDatesView extends ConsumerStatefulWidget {
  const AdminDatesView({super.key});

  @override
  ConsumerState<AdminDatesView> createState() => _AdminDatesViewState();
}

class _AdminDatesViewState extends ConsumerState<AdminDatesView> {
  int? _selectedPackageId;

  @override
  Widget build(BuildContext context) {
    final packagesAsync = ref.watch(adminPackagesProvider);
    final vehiclesAsync = ref.watch(adminVehiclesProvider);
    final isWide = MediaQuery.of(context).size.width > 900;

    final packages = packagesAsync.asData?.value ?? [];
    final allVehicles = vehiclesAsync.asData?.value ?? [];
    final expressVehicles = allVehicles
        .where((v) => v.isActive && v.supportsSeatSelection)
        .toList();

    if (_selectedPackageId == null && packages.isNotEmpty) {
      // Prefer a non-family scheduled tour first if available
      final firstRegular = packages.firstWhere(
        (p) => !p.isFamilyTour,
        orElse: () => packages.first,
      );
      _selectedPackageId = firstRegular.id;
    }

    final selectedPkg = packages.firstWhere(
      (p) => p.id == _selectedPackageId,
      orElse: () => packages.isNotEmpty
          ? packages.first
          : PackageModel(
              id: 0,
              name: '',
              categoryId: 0,
              subcategoryId: 0,
              price: 0,
              detail: '',
              noOfDays: 0,
            ),
    );

    final datesAsync = (_selectedPackageId != null && _selectedPackageId! > 0)
        ? ref.watch(tripDatesByPackageProvider(_selectedPackageId!))
        : const AsyncValue<List<TripDateModel>>.data([]);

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
                    'Scheduled Dates & Express Seat Maps',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                  Text(
                    'Schedule departure dates, assign Express Coaches, inspect booked seats, and reserve guide seats',
                    style: TextStyle(fontSize: 13, color: Colors.grey),
                  ),
                ],
              ),
              if (_selectedPackageId != null && _selectedPackageId! > 0)
                ElevatedButton.icon(
                  onPressed: () => _showAddDateDialog(
                    context,
                    selectedPkg,
                    expressVehicles,
                  ),
                  icon: const Icon(Icons.add_circle_outline, size: 18),
                  label: const Text('Add Departure Date'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 18),

          // Package Selector Dropdown
          Card(
            elevation: 1,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<int>(
                  isExpanded: true,
                  value: packages.any((p) => p.id == _selectedPackageId)
                      ? _selectedPackageId
                      : null,
                  hint: const Text(
                    'Select a tour package to manage departure dates & seats',
                  ),
                  items: packages.map((p) {
                    return DropdownMenuItem<int>(
                      value: p.id,
                      child: Text(
                        '${p.name} (${p.resolvedCategoryName ?? 'Tour'})',
                        overflow: TextOverflow.ellipsis,
                      ),
                    );
                  }).toList(),
                  onChanged: (val) {
                    if (val != null) setState(() => _selectedPackageId = val);
                  },
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Departure Dates List (live Firestore stream!)
          if (_selectedPackageId != null && _selectedPackageId! > 0)
            Expanded(
              child: datesAsync.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (err, _) =>
                    Center(child: Text('Error loading dates: $err')),
                data: (dates) {
                  if (dates.isEmpty) {
                    return Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.event_busy,
                            size: 64,
                            color: Colors.grey.shade400,
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'No scheduled dates set for ${selectedPkg.name}.',
                            style: const TextStyle(color: Colors.grey),
                          ),
                          const SizedBox(height: 12),
                          OutlinedButton.icon(
                            onPressed: () => _showAddDateDialog(
                              context,
                              selectedPkg,
                              expressVehicles,
                            ),
                            icon: const Icon(Icons.add),
                            label: const Text('Schedule First Date'),
                          ),
                        ],
                      ),
                    );
                  }

                  return ListView.builder(
                    itemCount: dates.length,
                    itemBuilder: (ctx, i) {
                      final d = dates[i];
                      return _buildTripDateCard(
                        context,
                        d,
                        expressVehicles,
                      );
                    },
                  );
                },
              ),
            )
          else
            const Center(child: Text('Please select a package')),
        ],
      ),
    );
  }

  Widget _buildTripDateCard(
    BuildContext context,
    TripDateModel d,
    List<VehicleModel> expressVehicles,
  ) {
    final hasBus = d.hasExpressSeatMap;
    final booked = d.bookedSeatCount;
    final total = d.totalBookableSeats;
    final avail = d.availableSeatCount;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 1.5,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 12,
          runSpacing: 10,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircleAvatar(
                  backgroundColor: hasBus
                      ? AppTheme.primary.withAlpha(25)
                      : AppTheme.secondary.withAlpha(30),
                  child: Icon(
                    hasBus ? Icons.directions_bus_rounded : Icons.event,
                    color: hasBus ? AppTheme.primary : const Color(0xFF028A66),
                  ),
                ),
                const SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      Formatters.formatDateString(d.departureDate),
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: [
                        if (hasBus) ...[
                          _pill(
                            '${d.vehicleName ?? 'Express Coach'} (${d.seatLayout})',
                            Colors.blue.shade50,
                            AppTheme.primaryDark,
                          ),
                          _pill(
                            '$booked/$total booked • $avail left',
                            avail == 0
                                ? Colors.red.shade50
                                : Colors.green.shade50,
                            avail == 0
                                ? Colors.red.shade800
                                : const Color(0xFF026C51),
                          ),
                        ] else
                          _pill(
                            'No Express Seat Map assigned',
                            Colors.grey.shade100,
                            Colors.grey.shade700,
                          ),
                      ],
                    ),
                  ],
                ),
              ],
            ),

            // Actions
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                if (hasBus)
                  ElevatedButton.icon(
                    onPressed: () => _showAdminSeatMapDialog(context, d.id),
                    icon: const Icon(Icons.event_seat_rounded, size: 16),
                    label: const Text('Live Seat Map'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF028A66),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                    ),
                  ),
                OutlinedButton.icon(
                  onPressed: booked > 0
                      ? null
                      : () => _showAssignBusDialog(
                            context,
                            d,
                            expressVehicles,
                          ),
                  icon: const Icon(Icons.directions_bus_outlined, size: 16),
                  label: Text(hasBus ? 'Change Bus' : 'Assign Bus'),
                ),
                IconButton(
                  tooltip: 'Remove Scheduled Date',
                  icon: const Icon(Icons.delete_outline, color: Colors.red),
                  onPressed: () => _confirmDeleteTripDate(context, d),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _pill(String text, Color bg, Color fg) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        text,
        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: fg),
      ),
    );
  }

  void _showAddDateDialog(
    BuildContext context,
    PackageModel pkg,
    List<VehicleModel> expressVehicles,
  ) {
    DateTime selectedDate = DateTime.now().add(const Duration(days: 7));
    int? selectedVehicleId = expressVehicles
            .any((v) => v.id == pkg.defaultVehicleId)
        ? pkg.defaultVehicleId
        : (expressVehicles.isNotEmpty ? expressVehicles.first.id : null);
    bool isSaving = false;

    showDialog(
      context: context,
      builder: (dialogCtx) => StatefulBuilder(
        builder: (dialogCtx, setDialogState) {
          final dateStr =
              '${selectedDate.year}-${selectedDate.month.toString().padLeft(2, '0')}-${selectedDate.day.toString().padLeft(2, '0')}';

          return AlertDialog(
            title: const Text('Add Scheduled Departure'),
            content: SizedBox(
              width: 420,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    pkg.name,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      color: AppTheme.primary,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Material(
                    color: Colors.grey.shade50,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                      side: BorderSide(color: Colors.grey.shade300),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: ListTile(
                      leading: const Icon(
                        Icons.calendar_today,
                        color: AppTheme.primary,
                      ),
                      title: const Text('Departure Date'),
                      subtitle: Text(
                        Formatters.formatDateString(dateStr),
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      trailing: const Icon(Icons.edit_calendar_outlined),
                      onTap: isSaving
                          ? null
                          : () async {
                              final now = DateTime.now();
                              final picked = await showDatePicker(
                                context: dialogCtx,
                                initialDate: selectedDate,
                                firstDate: now,
                                lastDate: now.add(const Duration(days: 365)),
                              );
                              if (picked != null) {
                                setDialogState(() => selectedDate = picked);
                              }
                            },
                    ),
                  ),
                  const SizedBox(height: 14),
                  DropdownButtonFormField<int?>(
                    initialValue: selectedVehicleId,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Express Coach (Seat Selection)',
                      prefixIcon: Icon(Icons.directions_bus_outlined),
                    ),
                    items: [
                      const DropdownMenuItem<int?>(
                        value: null,
                        child: Text('None (Standard booking without seat map)'),
                      ),
                      ...expressVehicles.map(
                        (v) => DropdownMenuItem<int?>(
                          value: v.id,
                          child: Text(
                            '${v.name} — ${v.seatLayout} (${v.bookableSeatCount} seats)',
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                    ],
                    onChanged: isSaving
                        ? null
                        : (val) =>
                            setDialogState(() => selectedVehicleId = val),
                  ),
                  if (expressVehicles.isEmpty) ...[
                    const SizedBox(height: 8),
                    Text(
                      'Tip: Add or seed Express Coaches in "Vehicles & Fleet" to enable seat maps.',
                      style: TextStyle(
                        fontSize: 11,
                        color: Colors.orange.shade800,
                      ),
                    ),
                  ],
                ],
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
                        setDialogState(() => isSaving = true);
                        final chosenVehicle = selectedVehicleId == null
                            ? null
                            : expressVehicles.cast<VehicleModel?>().firstWhere(
                                  (v) => v?.id == selectedVehicleId,
                                  orElse: () => null,
                                );
                        await ref.read(packageRepositoryProvider).createTripDate(
                              pkg.id,
                              dateStr,
                              vehicle: chosenVehicle,
                            );
                        ref.invalidate(tripDatesByPackageProvider(pkg.id));
                        if (dialogCtx.mounted) Navigator.pop(dialogCtx);
                        if (mounted) {
                          ScaffoldMessenger.of(this.context).showSnackBar(
                            SnackBar(
                              content: Text(
                                'Scheduled departure added: $dateStr',
                              ),
                              backgroundColor: Colors.green,
                            ),
                          );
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
                    : const Text('Add Date'),
              ),
            ],
          );
        },
      ),
    );
  }

  void _showAssignBusDialog(
    BuildContext context,
    TripDateModel tripDate,
    List<VehicleModel> expressVehicles,
  ) {
    int? selectedVehicleId = expressVehicles
            .any((v) => v.id == tripDate.vehicleId)
        ? tripDate.vehicleId
        : null;

    showDialog(
      context: context,
      builder: (dialogCtx) => StatefulBuilder(
        builder: (dialogCtx, setDialogState) => AlertDialog(
          title: Text(
            'Assign Express Bus — ${Formatters.formatDateString(tripDate.departureDate)}',
          ),
          content: SizedBox(
            width: 400,
            child: DropdownButtonFormField<int?>(
              initialValue: selectedVehicleId,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Express Coach Vehicle',
              ),
              items: [
                const DropdownMenuItem<int?>(
                  value: null,
                  child: Text('None (Disable Express Seat Map)'),
                ),
                ...expressVehicles.map(
                  (v) => DropdownMenuItem<int?>(
                    value: v.id,
                    child: Text(
                      '${v.name} — ${v.seatLayout} (${v.bookableSeatCount} seats)',
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              ],
              onChanged: (val) =>
                  setDialogState(() => selectedVehicleId = val),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogCtx),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                Navigator.pop(dialogCtx);
                final chosenVehicle = selectedVehicleId == null
                    ? null
                    : expressVehicles.cast<VehicleModel?>().firstWhere(
                          (v) => v?.id == selectedVehicleId,
                          orElse: () => null,
                        );
                await ref
                    .read(packageRepositoryProvider)
                    .updateTripDateVehicle(tripDate, chosenVehicle);
                if (mounted) {
                  ScaffoldMessenger.of(this.context).showSnackBar(
                    SnackBar(
                      content: Text(
                        chosenVehicle != null
                            ? 'Assigned "${chosenVehicle.name}" to ${tripDate.departureDate}.'
                            : 'Express bus removed from ${tripDate.departureDate}.',
                      ),
                      backgroundColor: Colors.green,
                    ),
                  );
                }
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }

  void _showAdminSeatMapDialog(BuildContext context, int tripDateId) {
    showDialog(
      context: context,
      builder: (dialogCtx) => Consumer(
        builder: (ctx, ref, _) {
          final tripDateAsync = ref.watch(tripDateStreamProvider(tripDateId));
          final allBookings =
              ref.watch(adminBookingsProvider).asData?.value ?? [];

          return AlertDialog(
            title: const Row(
              children: [
                Icon(Icons.event_seat_rounded, color: AppTheme.primary),
                SizedBox(width: 8),
                Expanded(child: Text('Live Express Seat Map (Admin)')),
              ],
            ),
            content: SizedBox(
              width: 460,
              child: tripDateAsync.when(
                loading: () => const SizedBox(
                  height: 220,
                  child: Center(child: CircularProgressIndicator()),
                ),
                error: (e, _) => Text('Error: $e'),
                data: (tripDate) {
                  if (tripDate == null) {
                    return const Text('Departure date not found.');
                  }
                  return SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Departure: ${Formatters.formatDateString(tripDate.departureDate)}',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Tap a red Booked seat to inspect the passenger. Tap an Available or Reserved seat to toggle Guide/Admin Block.',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey.shade600,
                          ),
                        ),
                        const SizedBox(height: 12),
                        ExpressSeatMap(
                          seatLayout: tripDate.seatLayout ?? '2+1',
                          seatRows: tripDate.seatRows ?? 0,
                          hasBackRowBench: tripDate.hasBackRowBench,
                          bookedSeats: tripDate.bookedSeats,
                          blockedSeats: tripDate.blockedSeats,
                          vehicleTitle: tripDate.vehicleName,
                          isAdminMode: true,
                          onTapBookedSeat: (seatCode, bookingId) {
                            final booking = allBookings
                                .cast<BookingModel?>()
                                .firstWhere(
                                  (b) => b?.id == bookingId,
                                  orElse: () => null,
                                );
                            _showSeatPassengerDialog(
                              ctx,
                              seatCode,
                              bookingId,
                              booking,
                            );
                          },
                          onToggleBlockedSeat:
                              (seatCode, currentlyBlocked) async {
                            await ref
                                .read(packageRepositoryProvider)
                                .toggleTripDateBlockedSeat(
                                  tripDateId: tripDate.id,
                                  seatCode: seatCode,
                                  blocked: !currentlyBlocked,
                                );
                          },
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogCtx),
                child: const Text('Close'),
              ),
            ],
          );
        },
      ),
    );
  }

  void _showSeatPassengerDialog(
    BuildContext context,
    String seatCode,
    int bookingId,
    BookingModel? booking,
  ) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Seat $seatCode — Booking #TBP-$bookingId'),
        content: booking == null
            ? Text(
                'Reserved by Booking #$bookingId (refresh Bookings tab to inspect details).',
              )
            : Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    booking.name,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text('Phone: ${booking.phone}'),
                  Text('Email: ${booking.email}'),
                  Text('Status: ${booking.adminStatusText}'),
                  Text('All Seats: ${booking.formattedSeats}'),
                  if (booking.hasHotel) Text('Hotel: ${booking.hotelName}'),
                ],
              ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Close'),
          ),
          if (booking != null)
            ElevatedButton.icon(
              onPressed: () {
                Navigator.pop(ctx);
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) =>
                        VoucherScreen(booking: booking, isAdminView: true),
                  ),
                );
              },
              icon: const Icon(Icons.receipt_long, size: 16),
              label: const Text('View Voucher'),
            ),
        ],
      ),
    );
  }

  void _confirmDeleteTripDate(BuildContext context, TripDateModel d) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: Colors.red),
            SizedBox(width: 8),
            Text('Remove Departure Date?'),
          ],
        ),
        content: Text(
          'Are you sure you want to remove ${Formatters.formatDateString(d.departureDate)}?${d.bookedSeatCount > 0 ? '\n\nWarning: ${d.bookedSeatCount} seat(s) are currently booked on this departure!' : ''}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);
              await ref.read(packageRepositoryProvider).deleteTripDate(d.id);
              if (mounted) {
                ScaffoldMessenger.of(this.context).showSnackBar(
                  const SnackBar(content: Text('Departure date removed.')),
                );
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }
}
