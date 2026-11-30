import 'dart:io';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'core/theme/app_theme.dart';
import 'firebase_options.dart';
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

Future<void> main() async {
  // Apply SSL/TLS overrides globally on non-web platforms
  if (!kIsWeb) {
    HttpOverrides.global = AppHttpOverrides();
  }

  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Firebase (Auth, Cloud Firestore, Cloud Storage)
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    debugPrint(
      '[Firebase] Initialized -> project ${DefaultFirebaseOptions.currentPlatform.projectId}',
    );
  } catch (e) {
    debugPrint('[Firebase] Initialization skipped/failed: $e');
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
      title: kIsWeb
          ? 'Trip Booking Platform — Admin Portal'
          : 'Trip Booking Platform',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      home: const SplashScreen(),
    );
  }
}
