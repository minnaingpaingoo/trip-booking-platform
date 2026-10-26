import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'core/config/supabase_config.dart';
import 'core/theme/app_theme.dart';
import 'presentation/screens/splash/splash_screen.dart';

/// Global HTTP overrides to bypass SSL handshake verification errors
/// on older Android devices (Android 8.0) and proxy/VPN networks
class AppHttpOverrides extends HttpOverrides {
  @override
  HttpClient createHttpClient(SecurityContext? context) {
    return super.createHttpClient(context)
      ..badCertificateCallback =
          (X509Certificate cert, String host, int port) => true;
  }
}

Future<String> _resolveSupabaseUrl() async {
  if (kIsWeb) {
    return SupabaseConfig.directSupabaseUrl;
  }

  // Probe local USB ADB proxy first (port 54321 forwarded via adb reverse)
  try {
    final client = HttpClient()..connectionTimeout = const Duration(milliseconds: 700);
    final req = await client.getUrl(Uri.parse('http://127.0.0.1:54321/auth/v1/health'));
    final res = await req.close();
    if (res.statusCode < 500) {
      debugPrint('[Supabase] USB Tunnel active -> using ${SupabaseConfig.usbProxyUrl}');
      return SupabaseConfig.usbProxyUrl;
    }
  } catch (_) {
    // USB proxy not running or unreachable
  }

  debugPrint('[Supabase] Using direct Cloud URL -> ${SupabaseConfig.directSupabaseUrl}');
  return SupabaseConfig.directSupabaseUrl;
}

Future<void> main() async {
  // Apply SSL/TLS overrides globally on non-web platforms
  if (!kIsWeb) {
    HttpOverrides.global = AppHttpOverrides();
  }

  WidgetsFlutterBinding.ensureInitialized();

  // Resolve best Supabase URL (USB Tunnel vs Direct Cloud)
  final activeUrl = await _resolveSupabaseUrl();
  SupabaseConfig.supabaseUrl = activeUrl;

  // Initialize Supabase if credentials are configured
  if (SupabaseConfig.isConfigured) {
    try {
      await Supabase.initialize(
        url: SupabaseConfig.supabaseUrl,
        // ignore: deprecated_member_use
        anonKey: SupabaseConfig.supabaseAnonKey,
      );
    } catch (e) {
      debugPrint('Supabase initialization failed: $e');
    }
  } else {
    debugPrint(
      'Supabase not yet configured. Running in Demo mode with local data catalog.',
    );
  }

  runApp(
    const ProviderScope(
      child: TripBookingApp(),
    ),
  );
}

class TripBookingApp extends ConsumerWidget {
  const TripBookingApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp(
      title: kIsWeb ? 'Trip Booking Platform — Admin Portal' : 'Trip Booking Platform',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      home: const SplashScreen(),
    );
  }
}