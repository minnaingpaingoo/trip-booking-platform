import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

/// Opens phone dialer / email app / Google Maps for the agency contact info.
class ContactLauncher {
  ContactLauncher._();

  static Uri phoneUri(String phone) {
    final cleaned = phone.replaceAll(RegExp(r'[^0-9+]'), '');
    return Uri(scheme: 'tel', path: cleaned);
  }

  static Uri emailUri(String email) =>
      Uri(scheme: 'mailto', path: email.trim());

  static Uri mapUri(String address) => Uri.https(
        'www.google.com',
        '/maps/search/',
        {'api': '1', 'query': address.trim()},
      );

  static Future<void> call(BuildContext context, String phone) =>
      _open(context, phoneUri(phone), 'phone dialer');

  static Future<void> email(BuildContext context, String email) =>
      _open(context, emailUri(email), 'email app');

  static Future<void> openMap(BuildContext context, String address) =>
      _open(context, mapUri(address), 'Google Maps');

  static Future<void> _open(BuildContext context, Uri uri, String target) async {
    var ok = false;
    try {
      ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (e) {
      debugPrint('[ContactLauncher] Failed to open $uri: $e');
    }
    if (!ok && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not open $target.')),
      );
    }
  }
}
