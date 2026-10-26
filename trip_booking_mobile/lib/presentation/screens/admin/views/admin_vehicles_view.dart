import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../state/admin_providers.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../data/models/package_model.dart';
import '../../../../data/models/car_price_model.dart';
import '../../../../state/providers.dart';

class AdminVehiclesView extends ConsumerWidget {
  const AdminVehiclesView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final packagesAsync = ref.watch(adminPackagesProvider);
    final packageRepo = ref.watch(packageRepositoryProvider);
    final isWide = MediaQuery.of(context).size.width > 900;

    return Padding(
      padding: EdgeInsets.all(isWide ? 28 : 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Vehicle Pricing Management',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: AppTheme.textPrimary),
          ),
          const Text(
            'Set private vehicle option rates (Probox, Toyota Combi, Express Bus) for Family tour packages',
            style: TextStyle(fontSize: 13, color: Colors.grey),
          ),
          const SizedBox(height: 20),

          // Vehicle Types Banner
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.blue.shade50,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.blue.shade100),
            ),
            child: Row(
              children: [
                const Icon(Icons.directions_car, color: AppTheme.primary, size: 28),
                const SizedBox(width: 14),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Fleet Capacity Tiers',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppTheme.primaryDark),
                      ),
                      Text(
                        '• Probox: Up to 4 tourists   |   • Combi: Up to 8 tourists   |   • Express Bus: Up to 25 tourists',
                        style: TextStyle(fontSize: 12, color: Colors.black87),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Packages with Car Rates Table
          Expanded(
            child: packagesAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('Error: $e')),
              data: (packages) {
                // Family tours (or all packages)
                final familyPackages = packages;

                return ListView.builder(
                  itemCount: familyPackages.length,
                  itemBuilder: (ctx, i) {
                    final p = familyPackages[i];
                    return FutureBuilder<CarPriceModel?>(
                      future: packageRepo.getCarPriceByPackage(p.id),
                      builder: (context, snapshot) {
                        final carPrice = snapshot.data;

                        return Card(
                          margin: const EdgeInsets.only(bottom: 12),
                          elevation: 1,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: LayoutBuilder(builder: (context, constraints) {
                              final isCompact = constraints.maxWidth < 650;

                              final badges = Wrap(
                                spacing: 8,
                                runSpacing: 6,
                                children: [
                                  _buildCarBadge('Probox (4 Pax)', carPrice != null ? Formatters.formatCurrency(carPrice.car1Price) : '350,000 MMK'),
                                  _buildCarBadge('Combi (8 Pax)', carPrice != null ? Formatters.formatCurrency(carPrice.car2Price) : '700,000 MMK'),
                                  _buildCarBadge('Express (25 Pax)', carPrice != null ? Formatters.formatCurrency(carPrice.car3Price) : '1,500,000 MMK'),
                                ],
                              );

                              final updateButton = ElevatedButton.icon(
                                onPressed: () => _showEditCarPriceDialog(context, ref, p, carPrice),
                                icon: const Icon(Icons.edit, size: 16),
                                label: const Text('Update Rates'),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppTheme.primary,
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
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
                                          backgroundColor: AppTheme.primary.withAlpha(25),
                                          child: const Icon(Icons.commute, color: AppTheme.primary, size: 20),
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Text(
                                            p.name,
                                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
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
                                    backgroundColor: AppTheme.primary.withAlpha(25),
                                    child: const Icon(Icons.commute, color: AppTheme.primary),
                                  ),
                                  const SizedBox(width: 16),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          p.name,
                                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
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
                            }),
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
      ),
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
        style: TextStyle(fontSize: 11, color: Colors.grey.shade800, fontWeight: FontWeight.w600),
      ),
    );
  }

  void _showEditCarPriceDialog(BuildContext context, WidgetRef ref, PackageModel p, CarPriceModel? current) {
    final car1Ctrl = TextEditingController(text: current?.car1Price.toString() ?? '350000');
    final car2Ctrl = TextEditingController(text: current?.car2Price.toString() ?? '700000');
    final car3Ctrl = TextEditingController(text: current?.car3Price.toString() ?? '1500000');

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
                decoration: const InputDecoration(labelText: 'Probox (Max 4 Tourists) MMK *'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: car2Ctrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Toyota Combi (Max 8 Tourists) MMK *'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: car3Ctrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Express Coach (Max 25 Tourists) MMK *'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogCtx), child: const Text('Cancel')),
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
