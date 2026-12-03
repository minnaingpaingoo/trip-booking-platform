import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import '../../../state/providers.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/theme_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/models/booking_model.dart';
import '../../../data/models/home_config_model.dart';
import '../../../data/services/cloudinary_storage_service.dart';
import '../../widgets/agency_contact_sheet.dart';
import '../../widgets/app_settings_card.dart';
import '../auth/login_screen.dart';
import '../booking/voucher_screen.dart';
import '../history/history_screen.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  static DateTime _today() {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }

  static DateTime? _departure(BookingModel b) =>
      DateTime.tryParse(b.departureDate);

  static bool _isUpcoming(BookingModel b) {
    final d = _departure(b);
    return b.isConfirmed && d != null && !d.isBefore(_today());
  }

  static bool _isCompleted(BookingModel b) {
    final d = _departure(b);
    return b.isConfirmed && d != null && d.isBefore(_today());
  }

  static bool _isPendingPayment(BookingModel b) =>
      b.isPending && !b.hasPaymentSlip;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isAuthenticated = ref.watch(authNotifierProvider);
    final user = ref.watch(userProfileProvider);
    final bookings = isAuthenticated
        ? (ref.watch(myBookingsProvider).valueOrNull ?? const <BookingModel>[])
        : const <BookingModel>[];

    final upcoming = bookings.where(_isUpcoming).toList()
      ..sort((a, b) => _departure(a)!.compareTo(_departure(b)!));
    final completedCount = bookings.where(_isCompleted).length;
    final pendingPaymentCount = bookings.where(_isPendingPayment).length;
    final confirmedCount = bookings.where((b) => b.isConfirmed).length;
    final nextTrip = upcoming.isEmpty ? null : upcoming.first;

    final photoUrl = user['photoUrl']?.toString() ?? '';
    final name = user['name']?.toString() ?? '';

    return Scaffold(
      appBar: AppBar(
        title: Text(context.tr('profile.title')),
        actions: [
          if (!isAuthenticated)
            TextButton.icon(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const LoginScreen()),
                );
              },
              icon: const Icon(Icons.login),
              label: Text(context.tr('profile.login')),
            ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: Column(
              children: [
                // ---------- User Header ----------
                Center(
                  child: Column(
                    children: [
                      Stack(
                        children: [
                          CircleAvatar(
                            radius: 46,
                            backgroundColor: isAuthenticated
                                ? AppTheme.primary
                                : context.textFaint,
                            backgroundImage:
                                isAuthenticated && photoUrl.isNotEmpty
                                    ? NetworkImage(photoUrl)
                                    : null,
                            child: (isAuthenticated && photoUrl.isNotEmpty)
                                ? null
                                : Text(
                                    isAuthenticated && name.isNotEmpty
                                        ? name[0].toUpperCase()
                                        : '?',
                                    style: const TextStyle(
                                      fontSize: 32,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.white,
                                    ),
                                  ),
                          ),
                          if (isAuthenticated)
                            Positioned(
                              right: 0,
                              bottom: 0,
                              child: Material(
                                color: AppTheme.primary,
                                shape: const CircleBorder(
                                  side:
                                      BorderSide(color: Colors.white, width: 2),
                                ),
                                child: InkWell(
                                  customBorder: const CircleBorder(),
                                  onTap: () => _changePhoto(context, ref),
                                  child: const Padding(
                                    padding: EdgeInsets.all(7),
                                    child: Icon(
                                      Icons.camera_alt,
                                      size: 16,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Flexible(
                            child: Text(
                              isAuthenticated
                                  ? name
                                  : context.tr('profile.guest_name'),
                              style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (isAuthenticated)
                            IconButton(
                              tooltip: context.tr('profile.edit_name'),
                              visualDensity: VisualDensity.compact,
                              icon: const Icon(
                                Icons.edit_outlined,
                                size: 18,
                                color: AppTheme.primary,
                              ),
                              onPressed: () =>
                                  _showEditNameDialog(context, ref, name),
                            ),
                        ],
                      ),
                      Text(
                        isAuthenticated
                            ? user['email']
                            : context.tr('profile.guest_subtitle'),
                        style: TextStyle(color: context.textMuted, fontSize: 14),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                if (!isAuthenticated) ...[
                  // ---------- Guest: Prominent Login Card ----------
                  Card(
                    color: context.tintBg(Colors.blue),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        children: [
                          const Icon(
                            Icons.account_circle,
                            size: 48,
                            color: AppTheme.primary,
                          ),
                          const SizedBox(height: 10),
                          Text(
                            context.tr('profile.unlock_title'),
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            context.tr('profile.unlock_body'),
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 12,
                              color: context.textMuted,
                            ),
                          ),
                          const SizedBox(height: 16),
                          SizedBox(
                            width: double.infinity,
                            height: 46,
                            child: ElevatedButton.icon(
                              onPressed: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => const LoginScreen(),
                                  ),
                                );
                              },
                              icon: const Icon(Icons.login),
                              label: Text(context.tr('profile.login_or_create')),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                ] else ...[
                  // ---------- Trip summary stats ----------
                  Row(
                    children: [
                      _buildStatCard(
                        context,
                        icon: Icons.confirmation_number_outlined,
                        label: context.tr('profile.stat_bookings'),
                        value: bookings.length,
                        color: AppTheme.primary,
                      ),
                      const SizedBox(width: 10),
                      _buildStatCard(
                        context,
                        icon: Icons.flight_takeoff,
                        label: context.tr('profile.stat_upcoming'),
                        value: upcoming.length,
                        color: const Color(0xFFF77F00),
                      ),
                      const SizedBox(width: 10),
                      _buildStatCard(
                        context,
                        icon: Icons.check_circle_outline,
                        label: context.tr('profile.stat_completed'),
                        value: completedCount,
                        color: const Color(0xFF06D6A0),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // ---------- Next trip card ----------
                  if (nextTrip != null) ...[
                    _buildNextTripCard(context, nextTrip),
                    const SizedBox(height: 16),
                  ],

                  // ---------- Shortcuts ----------
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Column(
                        children: [
                          _buildShortcutTile(
                            context,
                            icon: Icons.list_alt_outlined,
                            title: context.tr('profile.my_bookings'),
                            count: bookings.length,
                            onTap: () => _openHistory(
                              context,
                              title: context.tr('profile.my_trip_bookings'),
                            ),
                          ),
                          const Divider(height: 1),
                          _buildShortcutTile(
                            context,
                            icon: Icons.payments_outlined,
                            title: context.tr('profile.pending_payments'),
                            subtitle: context.tr('profile.pending_payments_sub'),
                            count: pendingPaymentCount,
                            highlight: pendingPaymentCount > 0,
                            onTap: () => _openHistory(
                              context,
                              title: context.tr('profile.pending_payments'),
                              filter: _isPendingPayment,
                              emptyMessage:
                                  context.tr('profile.no_pending_payments'),
                            ),
                          ),
                          const Divider(height: 1),
                          _buildShortcutTile(
                            context,
                            icon: Icons.receipt_long_outlined,
                            title: context.tr('profile.my_vouchers'),
                            subtitle: context.tr('profile.my_vouchers_sub'),
                            count: confirmedCount,
                            onTap: () => _openHistory(
                              context,
                              title: context.tr('profile.my_vouchers'),
                              filter: (b) => b.isConfirmed,
                              emptyMessage: context.tr('profile.no_vouchers'),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // ---------- Profile Info Card ----------
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      child: Column(
                        children: [
                          ListTile(
                            leading: const Icon(
                              Icons.phone_outlined,
                              color: AppTheme.primary,
                            ),
                            title: Text(context.tr('profile.phone_number')),
                            subtitle: Text(
                              user['phone'].isNotEmpty
                                  ? user['phone']
                                  : context.tr('profile.not_provided'),
                            ),
                            trailing: IconButton(
                              icon: const Icon(
                                Icons.edit_outlined,
                                size: 20,
                                color: AppTheme.primary,
                              ),
                              tooltip: context.tr('profile.update_phone'),
                              onPressed: () => _showEditPhoneDialog(
                                context,
                                ref,
                                user['phone'],
                              ),
                            ),
                          ),
                          const Divider(height: 1),
                          ListTile(
                            leading: const Icon(
                              Icons.verified_user_outlined,
                              color: Color(0xFF06D6A0),
                            ),
                            title: Text(context.tr('profile.account_status')),
                            subtitle: Text(
                              context.tr('profile.verified_customer'),
                              style: TextStyle(
                                color: context.tintText(Colors.green),
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                ],

                // ---------- Settings: Theme & Language ----------
                const AppSettingsCard(),
                const SizedBox(height: 16),

                // ---------- Contact Us + About ----------
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(8),
                    child: Column(
                      children: [
                        ListTile(
                          leading: const Icon(
                            Icons.headset_mic_outlined,
                            color: AppTheme.primary,
                          ),
                          title: Text(context.tr('profile.contact_us')),
                          subtitle: Text(context.tr('profile.contact_us_sub')),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () => showAgencyContactSheet(context),
                        ),
                        const Divider(height: 1),
                        ListTile(
                          leading: const Icon(
                            Icons.info_outline,
                            color: AppTheme.primary,
                          ),
                          title: Text(context.tr('profile.about')),
                          subtitle: Builder(
                            builder: (_) {
                              final homeConfig =
                                  ref.watch(homeConfigProvider).valueOrNull ??
                                      HomeConfigModel.defaults();
                              return Text(
                                context.tr('profile.about_version', {
                                  'version': homeConfig.appVersion,
                                  'developer': homeConfig.developedBy,
                                }),
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 24),

                // ---------- Sign Out ----------
                if (isAuthenticated)
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: OutlinedButton.icon(
                      onPressed: () => _confirmSignOut(context, ref),
                      icon: const Icon(Icons.logout, color: Colors.red),
                      label: Text(
                        context.tr('profile.logout'),
                        style: const TextStyle(
                          color: Colors.red,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: Colors.red),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ===========================================================
  // Widgets
  // ===========================================================

  Widget _buildStatCard(
    BuildContext context, {
    required IconData icon,
    required String label,
    required int value,
    required Color color,
  }) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
        decoration: BoxDecoration(
          color: context.surfaceColor,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: context.borderColor),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withAlpha(8),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 22),
            const SizedBox(height: 6),
            Text(
              '$value',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(fontSize: 12, color: context.textMuted),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNextTripCard(BuildContext context, BookingModel trip) {
    final departure = _departure(trip)!;
    final days = departure.difference(_today()).inDays;
    final countdown = days == 0
        ? context.tr('profile.departing_today')
        : (days == 1
            ? context.tr('profile.departing_tomorrow')
            : context.tr('profile.departing_in_days', {'days': '$days'}));

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppTheme.primaryDark, AppTheme.primary],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.flight_takeoff, color: Colors.white70, size: 16),
              const SizedBox(width: 6),
              Text(
                context.tr('profile.next_trip', {'countdown': countdown}),
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.4,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            trip.packageName,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 17,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            context.tr('profile.date_persons', {
              'date': Formatters.formatDate(departure),
              'count': '${trip.quantity}',
            }),
            style: const TextStyle(color: Colors.white70, fontSize: 12),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            height: 42,
            child: ElevatedButton.icon(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => VoucherScreen(booking: trip),
                  ),
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: AppTheme.primary,
                elevation: 0,
                minimumSize: const Size(0, 42),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 0),
                textStyle: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
              icon: const Icon(Icons.receipt_long, size: 18),
              label: Text(
                context.tr('profile.view_voucher'),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildShortcutTile(
    BuildContext context, {
    required IconData icon,
    required String title,
    String? subtitle,
    required int count,
    bool highlight = false,
    required VoidCallback onTap,
  }) {
    return ListTile(
      leading: Icon(icon, color: AppTheme.primary),
      title: Text(title),
      subtitle: subtitle == null ? null : Text(subtitle),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (count > 0)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: highlight
                    ? Colors.amber.shade700
                    : AppTheme.primary.withAlpha(25),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                '$count',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: highlight ? Colors.white : AppTheme.primary,
                ),
              ),
            ),
          const SizedBox(width: 4),
          const Icon(Icons.chevron_right),
        ],
      ),
      onTap: onTap,
    );
  }

  void _openHistory(
    BuildContext context, {
    required String title,
    bool Function(BookingModel booking)? filter,
    String? emptyMessage,
  }) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => HistoryScreen(
          title: title,
          filter: filter,
          emptyMessage: emptyMessage,
        ),
      ),
    );
  }

  // ===========================================================
  // Actions
  // ===========================================================

  Future<void> _changePhoto(BuildContext context, WidgetRef ref) async {
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context, rootNavigator: true);

    try {
      final file = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
        maxWidth: 800,
      );
      if (file == null) return;

      if (!context.mounted) return;
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (_) => const PopScope(
          canPop: false,
          child: Center(child: CircularProgressIndicator()),
        ),
      );

      String? error;
      try {
        final bytes = await file.readAsBytes();
        final url = await CloudinaryStorageService().uploadImage(
          bytes: bytes,
          originalName: file.name,
          folder: 'avatars',
          prefix: 'avatar',
          uploadPreset: CloudinaryStorageService.packagesPreset,
        );
        await ref.read(authNotifierProvider.notifier).updateProfile(
              photoUrl: url,
            );
        ref.read(userProfileVersionProvider.notifier).state++;
      } catch (e) {
        error = e.toString();
      }

      navigator.pop(); // close loading dialog
      if (!context.mounted) return;
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            error == null
                ? context.tr('profile.photo_updated')
                : context.tr('profile.photo_failed', {'error': error}),
          ),
          backgroundColor: error == null ? const Color(0xFF06D6A0) : Colors.red,
        ),
      );
    } catch (e) {
      if (!context.mounted) return;
      messenger.showSnackBar(
        SnackBar(
          content: Text(context.tr('profile.pick_failed', {'error': '$e'})),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _showEditNameDialog(
    BuildContext context,
    WidgetRef ref,
    String currentName,
  ) {
    final controller = TextEditingController(text: currentName);
    final formKey = GlobalKey<FormState>();

    showDialog(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            const Icon(Icons.person, color: AppTheme.primary),
            const SizedBox(width: 8),
            Text(context.tr('profile.edit_name'),
                style: const TextStyle(fontSize: 18)),
          ],
        ),
        content: Form(
          key: formKey,
          child: TextFormField(
            controller: controller,
            autofocus: true,
            textCapitalization: TextCapitalization.words,
            decoration: InputDecoration(
              labelText: context.tr('profile.full_name'),
              prefixIcon: const Icon(Icons.person_outline),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            validator: (val) {
              if (val == null || val.trim().isEmpty) {
                return context.tr('profile.name_required');
              }
              return null;
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx),
            child: Text(context.tr('common.cancel')),
          ),
          ElevatedButton(
            onPressed: () async {
              if (!formKey.currentState!.validate()) return;
              final newName = controller.text.trim();
              Navigator.pop(dialogCtx);

              try {
                await ref
                    .read(authNotifierProvider.notifier)
                    .updateProfile(name: newName);
                ref.read(userProfileVersionProvider.notifier).state++;
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(context.tr('profile.name_updated')),
                      backgroundColor: const Color(0xFF06D6A0),
                    ),
                  );
                }
              } catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                          context.tr('profile.name_failed', {'error': '$e'})),
                      backgroundColor: Colors.red,
                    ),
                  );
                }
              }
            },
            child: Text(context.tr('common.save')),
          ),
        ],
      ),
    );
  }

  void _confirmSignOut(BuildContext context, WidgetRef ref) {
    showDialog(
      context: context,
      builder: (dialogCtx) {
        return AlertDialog(
          title: Text(context.tr('profile.logout')),
          content: Text(context.tr('profile.logout_confirm')),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogCtx),
              child: Text(context.tr('common.cancel')),
            ),
            ElevatedButton(
              onPressed: () async {
                Navigator.pop(dialogCtx);
                await ref.read(authNotifierProvider.notifier).signOut();
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(context.tr('profile.logged_out'))),
                  );
                }
              },
              style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
              child: Text(context.tr('profile.logout')),
            ),
          ],
        );
      },
    );
  }

  void _showEditPhoneDialog(
    BuildContext context,
    WidgetRef ref,
    String currentPhone,
  ) {
    final controller = TextEditingController(text: currentPhone);
    final formKey = GlobalKey<FormState>();

    showDialog(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            const Icon(Icons.phone, color: AppTheme.primary),
            const SizedBox(width: 8),
            Flexible(
              child: Text(context.tr('profile.update_phone'),
                  style: const TextStyle(fontSize: 18)),
            ),
          ],
        ),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                context.tr('profile.phone_help'),
                style: TextStyle(fontSize: 12, color: context.textMuted),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: controller,
                keyboardType: TextInputType.phone,
                autofocus: true,
                decoration: InputDecoration(
                  labelText: context.tr('profile.phone_number'),
                  hintText: context.tr('profile.phone_hint'),
                  prefixIcon: const Icon(Icons.phone_outlined),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                validator: (val) {
                  if (val == null || val.trim().isEmpty) {
                    return context.tr('profile.phone_required');
                  }
                  if (val.trim().length < 6) {
                    return context.tr('profile.phone_invalid');
                  }
                  return null;
                },
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx),
            child: Text(context.tr('common.cancel')),
          ),
          ElevatedButton(
            onPressed: () async {
              if (!formKey.currentState!.validate()) return;
              final newPhone = controller.text.trim();
              Navigator.pop(dialogCtx);

              try {
                await ref
                    .read(authNotifierProvider.notifier)
                    .updateProfile(phone: newPhone);
                ref.read(userProfileVersionProvider.notifier).state++;
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(context.tr('profile.phone_updated')),
                      backgroundColor: const Color(0xFF06D6A0),
                    ),
                  );
                }
              } catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                          context.tr('profile.phone_failed', {'error': '$e'})),
                      backgroundColor: Colors.red,
                    ),
                  );
                }
              }
            },
            child: Text(context.tr('common.save')),
          ),
        ],
      ),
    );
  }
}
