import 'dart:io';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'core/l10n/app_strings.dart';
import 'core/theme/app_theme.dart';
import 'state/settings_provider.dart';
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

  // Load saved Theme / Language preferences before the first frame.
  SharedPreferences? prefs;
  try {
    prefs = await SharedPreferences.getInstance();
  } catch (e) {
    debugPrint('[Settings] SharedPreferences unavailable: $e');
  }

  runApp(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
      ],
      child: const TripBookingApp(),
    ),
  );
}

class TripBookingApp extends ConsumerWidget {
  const TripBookingApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(appSettingsProvider);
    // The Admin Panel is always Light mode + English.
    final adminMode = ref.watch(adminModeCountProvider) > 0;
    final locale = adminMode ? AppStrings.english : settings.locale;
    final myanmar = locale.languageCode == 'my';

    return MaterialApp(
      title: kIsWeb
          ? 'Trip Booking Platform — Admin Portal'
          : 'Trip Booking Platform',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.build(Brightness.light, myanmar: myanmar),
      darkTheme: AppTheme.build(Brightness.dark, myanmar: myanmar),
      themeMode: adminMode ? ThemeMode.light : settings.themeMode,
      locale: locale,
      supportedLocales: AppStrings.supportedLocales,
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: const SplashScreen(),
    );
  }
}
