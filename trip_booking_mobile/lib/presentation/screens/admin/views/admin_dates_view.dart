import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../state/admin_providers.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../data/models/package_model.dart';
import '../../../../data/models/trip_date_model.dart';
import '../../../../state/providers.dart';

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
    final repo = ref.watch(packageRepositoryProvider);
    final isWide = MediaQuery.of(context).size.width > 900;

    final packages = packagesAsync.asData?.value ?? [];

    if (_selectedPackageId == null && packages.isNotEmpty) {
      _selectedPackageId = packages.first.id;
    }

    final selectedPkg = packages.firstWhere(
      (p) => p.id == _selectedPackageId,
      orElse: () => packages.isNotEmpty ? packages.first : PackageModel(id: 0, name: '', categoryId: 0, subcategoryId: 0, price: 0, detail: '', noOfDays: 0),
    );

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
                    'Scheduled Departure Dates',
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: AppTheme.textPrimary),
                  ),
                  Text(
                    'Manage calendar departure dates for scheduled group tour departures',
                    style: TextStyle(fontSize: 13, color: Colors.grey),
                  ),
                ],
              ),
              if (_selectedPackageId != null && _selectedPackageId! > 0)
                ElevatedButton.icon(
                  onPressed: () => _pickAndAddDate(context, repo, _selectedPackageId!),
                  icon: const Icon(Icons.add_circle_outline, size: 18),
                  label: const Text('Add Departure Date'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 20),

          // Package Selector Dropdown
          Card(
            elevation: 1,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<int>(
                  isExpanded: true,
                  value: _selectedPackageId,
                  hint: const Text('Select a tour package to view departure dates'),
                  items: packages.map((p) {
                    return DropdownMenuItem<int>(
                      value: p.id,
                      child: Text('${p.name} (${p.categoryName ?? 'Tour'})'),
                    );
                  }).toList(),
                  onChanged: (val) {
                    if (val != null) setState(() => _selectedPackageId = val);
                  },
                ),
              ),
            ),
          ),
          const SizedBox(height: 20),

          // Departure Dates List
          if (_selectedPackageId != null && _selectedPackageId! > 0)
            Expanded(
              child: FutureBuilder<List<TripDateModel>>(
                future: repo.getTripDatesByPackage(_selectedPackageId!),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  final dates = snapshot.data ?? [];
                  if (dates.isEmpty) {
                    return Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.event_busy, size: 64, color: Colors.grey.shade400),
                          const SizedBox(height: 16),
                          Text('No scheduled dates set for ${selectedPkg.name}.', style: const TextStyle(color: Colors.grey)),
                          const SizedBox(height: 12),
                          OutlinedButton.icon(
                            onPressed: () => _pickAndAddDate(context, repo, _selectedPackageId!),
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
                      return Card(
                        margin: const EdgeInsets.only(bottom: 10),
                        elevation: 1,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: AppTheme.secondary.withAlpha(30),
                            child: const Icon(Icons.flight_takeoff, color: Color(0xFF028A66)),
                          ),
                          title: Text(
                            Formatters.formatDateString(d.departureDate),
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                          ),
                          subtitle: Text('Raw: ${d.departureDate} • ID: ${d.id}', style: TextStyle(color: Colors.grey.shade600, fontSize: 12)),
                          trailing: IconButton(
                            tooltip: 'Remove Scheduled Date',
                            icon: const Icon(Icons.delete_outline, color: Colors.red),
                            onPressed: () => _confirmDeleteTripDate(context, repo, d),
                          ),
                        ),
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

  Future<void> _pickAndAddDate(BuildContext context, dynamic repo, int pkgId) async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: now.add(const Duration(days: 7)),
      firstDate: now,
      lastDate: now.add(const Duration(days: 365)),
    );

    if (picked != null) {
      final dateStr = '${picked.year}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}';
      await repo.createTripDate(pkgId, dateStr);
      setState(() {});
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Scheduled departure added: $dateStr')),
        );
      }
    }
  }

  void _confirmDeleteTripDate(BuildContext context, dynamic repo, TripDateModel d) {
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
          'Are you sure you want to remove the departure date ${Formatters.formatDateString(d.departureDate)}? Tourists will no longer be able to book this date.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);
              await repo.deleteTripDate(d.id);
              setState(() {});
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Departure date removed.')),
                );
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }
}
