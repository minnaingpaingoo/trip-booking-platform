import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:trip_booking_mobile/core/l10n/app_strings.dart';

void main() {
  test('every English string has a Myanmar translation', () {
    expect(AppStrings.missingMyanmarKeys(), isEmpty);
  });

  test('translate() fills placeholders and falls back to the key', () {
    expect(
      AppStrings.translate('en', 'settings.language'),
      'Language',
    );
    expect(
      AppStrings.translate('my', 'settings.lang_my'),
      'မြန်မာ',
    );
    expect(AppStrings.translate('en', 'no.such.key'), 'no.such.key');
  });

  test('every context.tr() key used in lib/ exists in the English map', () {
    final keyPattern = RegExp(r"""tr\(\s*['"]([a-z0-9_.]+)['"]""");
    final labelKeyPattern = RegExp(
      r"""(?:labelKey|subtitleKey)\s*:\s*['"]([a-z0-9_.]+)['"]""",
    );
    final used = <String>{};
    for (final entity in Directory('lib').listSync(recursive: true)) {
      if (entity is! File || !entity.path.endsWith('.dart')) continue;
      if (entity.path.contains('l10n')) continue;
      final text = entity.readAsStringSync();
      for (final m in keyPattern.allMatches(text)) {
        used.add(m.group(1)!);
      }
      for (final m in labelKeyPattern.allMatches(text)) {
        used.add(m.group(1)!);
      }
    }

    final missing = used
        .where((k) => AppStrings.translate('en', k) == k)
        .toList()
      ..sort();
    expect(missing, isEmpty, reason: 'Unknown translation keys: $missing');
    expect(used.length, greaterThan(100));
  });
}
