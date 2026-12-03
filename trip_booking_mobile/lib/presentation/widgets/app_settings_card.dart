import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/theme_colors.dart';
import '../../state/settings_provider.dart';

/// Theme (Light / Dark / System) and Language (English / Myanmar) picker.
class AppSettingsCard extends ConsumerWidget {
  const AppSettingsCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(appSettingsProvider);
    final notifier = ref.read(appSettingsProvider.notifier);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.settings_outlined, color: AppTheme.primary),
                const SizedBox(width: 10),
                Text(
                  context.tr('settings.title'),
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: context.textPrimary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // ---------------- Theme ----------------
            Row(
              children: [
                Icon(Icons.brightness_6_outlined,
                    size: 18, color: context.textMuted),
                const SizedBox(width: 8),
                Text(
                  context.tr('settings.theme'),
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: context.textPrimary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: SegmentedButton<ThemeMode>(
                showSelectedIcon: false,
                segments: [
                  ButtonSegment(
                    value: ThemeMode.light,
                    icon: const Icon(Icons.light_mode_outlined, size: 18),
                    label: Text(context.tr('settings.theme_light')),
                  ),
                  ButtonSegment(
                    value: ThemeMode.dark,
                    icon: const Icon(Icons.dark_mode_outlined, size: 18),
                    label: Text(context.tr('settings.theme_dark')),
                  ),
                  ButtonSegment(
                    value: ThemeMode.system,
                    icon: const Icon(Icons.brightness_auto_outlined, size: 18),
                    label: Text(context.tr('settings.theme_system')),
                  ),
                ],
                selected: {settings.themeMode},
                onSelectionChanged: (selection) =>
                    notifier.setThemeMode(selection.first),
              ),
            ),
            const SizedBox(height: 18),

            // ---------------- Language ----------------
            Row(
              children: [
                Icon(Icons.language, size: 18, color: context.textMuted),
                const SizedBox(width: 8),
                Text(
                  context.tr('settings.language'),
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: context.textPrimary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: SegmentedButton<String>(
                showSelectedIcon: false,
                segments: [
                  ButtonSegment(
                    value: 'en',
                    label: Text(context.tr('settings.lang_en')),
                  ),
                  ButtonSegment(
                    value: 'my',
                    label: Text(context.tr('settings.lang_my')),
                  ),
                ],
                selected: {settings.locale.languageCode},
                onSelectionChanged: (selection) => notifier.setLocale(
                  selection.first == 'my'
                      ? AppStrings.myanmar
                      : AppStrings.english,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
