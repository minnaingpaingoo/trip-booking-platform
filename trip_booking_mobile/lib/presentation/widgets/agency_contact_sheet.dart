import 'package:flutter/material.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/contact_launcher.dart';
import '../../data/models/home_config_model.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../state/providers.dart';

/// Shows the admin-managed "Contact Trip Agency" bottom sheet.
/// Phone -> dialer, Email -> mail app, Address -> Google Maps.
void showAgencyContactSheet(BuildContext context) {
  showModalBottomSheet(
    context: context,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (sheetContext) {
      return Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              sheetContext.tr('profile.contact_sheet_title'),
              style: Theme.of(sheetContext).textTheme.titleLarge,
            ),
            const Divider(height: 24),
            Consumer(
              builder: (ctx, sheetRef, _) {
                final agency = sheetRef.watch(homeConfigProvider).valueOrNull ??
                    HomeConfigModel.defaults();
                return Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ListTile(
                      leading: const Icon(
                        Icons.location_on,
                        color: AppTheme.primary,
                      ),
                      title: Text(agency.agencyName),
                      subtitle: Text(agency.agencyAddress),
                      trailing: const Icon(Icons.map_outlined, size: 20),
                      onTap: () =>
                          ContactLauncher.openMap(ctx, agency.agencyAddress),
                    ),
                    ListTile(
                      leading:
                          const Icon(Icons.phone, color: AppTheme.primary),
                      title: Text(ctx.tr('profile.contact_phone')),
                      subtitle: Text(agency.agencyPhone),
                      trailing: const Icon(Icons.call_outlined, size: 20),
                      onTap: () =>
                          ContactLauncher.call(ctx, agency.agencyPhone),
                    ),
                    ListTile(
                      leading:
                          const Icon(Icons.email, color: AppTheme.primary),
                      title: Text(ctx.tr('profile.contact_email')),
                      subtitle: Text(agency.agencyEmail),
                      trailing: const Icon(Icons.send_outlined, size: 20),
                      onTap: () =>
                          ContactLauncher.email(ctx, agency.agencyEmail),
                    ),
                  ],
                );
              },
            ),
          ],
        ),
      );
    },
  );
}
