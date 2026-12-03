import 'package:flutter/material.dart';

import 'strings_auth.dart';
import 'strings_booking.dart';
import 'strings_catalog.dart';
import 'strings_common.dart';
import 'strings_home.dart';
import 'strings_profile.dart';
import 'strings_trips.dart';

/// Lightweight in-app localization (English + Myanmar).
///
/// Usage in widgets:
/// ```dart
/// Text(context.tr('home.popular_title'))
/// Text(context.tr('trips.showing', {'shown': '3', 'total': '5'}))
/// ```
/// Placeholders are written as `{name}` inside the translated string.
///
/// Strings live in the per-area `strings_*.dart` files. Every key must exist
/// in the English map; missing Myanmar keys fall back to English.
class AppStrings {
  AppStrings._();

  static const Locale english = Locale('en');
  static const Locale myanmar = Locale('my');

  static const List<Locale> supportedLocales = [english, myanmar];

  static final Map<String, String> _en = {
    ...enCommon,
    ...enAuth,
    ...enHome,
    ...enCatalog,
    ...enBooking,
    ...enTrips,
    ...enProfile,
  };

  static final Map<String, String> _my = {
    ...myCommon,
    ...myAuth,
    ...myHome,
    ...myCatalog,
    ...myBooking,
    ...myTrips,
    ...myProfile,
  };

  /// Translates [key] for [languageCode] (`en` or `my`).
  static String translate(
    String languageCode,
    String key, [
    Map<String, String>? args,
  ]) {
    final table = languageCode == 'my' ? _my : _en;
    var text = table[key] ?? _en[key] ?? key;
    if (args != null) {
      args.forEach((name, value) {
        text = text.replaceAll('{$name}', value);
      });
    }
    return text;
  }

  /// Keys that exist in English but have no Myanmar translation yet.
  static List<String> missingMyanmarKeys() =>
      _en.keys.where((k) => !_my.containsKey(k)).toList()..sort();
}

extension AppTranslate on BuildContext {
  /// Translates [key] using the app's current language.
  String tr(String key, [Map<String, String>? args]) {
    final code = Localizations.localeOf(this).languageCode;
    return AppStrings.translate(code, key, args);
  }
}
