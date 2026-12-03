import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../core/theme/app_theme.dart';
import '../../../state/providers.dart';
import '../../../state/settings_provider.dart';
import '../admin/admin_dashboard_screen.dart';
import '../admin/admin_login_screen.dart';
import '../main_nav_screen.dart';

class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen>
    with TickerProviderStateMixin {
  late final AnimationController _introController;
  late final AnimationController _pulseController;
  late final Animation<double> _fadeAnimation;
  late final Animation<double> _scaleAnimation;
  late final Animation<Offset> _slideAnimation;
  late final Animation<double> _pulseAnimation;

  String _loadingStatusKey = 'profile.splash_discovering';
  Timer? _statusTimer1;
  Timer? _statusTimer2;

  @override
  void initState() {
    super.initState();

    _introController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..repeat(reverse: true);

    _fadeAnimation = CurvedAnimation(
      parent: _introController,
      curve: const Interval(0.0, 0.8, curve: Curves.easeIn),
    );

    _scaleAnimation = Tween<double>(begin: 0.75, end: 1.0).animate(
      CurvedAnimation(
        parent: _introController,
        curve: const Interval(0.0, 0.9, curve: Curves.easeOutBack),
      ),
    );

    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.25),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _introController,
        curve: const Interval(0.2, 1.0, curve: Curves.easeOutCubic),
      ),
    );

    _pulseAnimation = Tween<double>(begin: 1.0, end: 1.06).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    _introController.forward();
    _startPreloadAndNavigate();
  }

  void _startPreloadAndNavigate() {
    _statusTimer1 = Timer(const Duration(milliseconds: 900), () {
      if (mounted) {
        setState(() {
          _loadingStatusKey = 'profile.splash_loading';
        });
      }
    });

    _statusTimer2 = Timer(const Duration(milliseconds: 1700), () {
      if (mounted) {
        setState(() {
          _loadingStatusKey = 'profile.splash_welcome';
        });
      }
    });

    // Run background pre-warming and transition
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final stopwatch = Stopwatch()..start();

      // Preload initial catalog providers in parallel with timeout
      try {
        await Future.wait([
          ref.read(categoriesProvider.future),
          ref.read(featuredPackagesProvider.future),
        ]).timeout(const Duration(seconds: 2));
      } catch (_) {
        // Safe to ignore on network error or offline mode
      }

      // Ensure splash is visible for 2.2s on mobile (or 800ms on web for snappy admin access)
      final elapsed = stopwatch.elapsedMilliseconds;
      final minDuration = kIsWeb ? 800 : 2200;
      final remaining = minDuration - elapsed;
      if (remaining > 0) {
        await Future.delayed(Duration(milliseconds: remaining));
      }

      if (!mounted) return;

      final isAuthed = ref.read(authNotifierProvider);
      final Widget nextScreen;

      // Web version is exclusively the Admin Panel Web Portal
      if (kIsWeb) {
        bool isVerifiedAdmin = false;
        if (isAuthed) {
          try {
            isVerifiedAdmin =
                await ref.read(authRepositoryProvider).isCurrentUserAdmin();
          } catch (_) {
            isVerifiedAdmin = false;
          }
          if (!isVerifiedAdmin) {
            await ref.read(authNotifierProvider.notifier).signOut();
          }
        }
        nextScreen = isVerifiedAdmin
            ? const AdminModeScope(child: AdminDashboardScreen())
            : const AdminModeScope(child: AdminLoginScreen());
      } else {
        nextScreen = const MainNavScreen();
      }

      if (!mounted) return;

      Navigator.pushReplacement(
        context,
        PageRouteBuilder(
          pageBuilder: (_, animation, secondaryAnimation) => nextScreen,
          transitionsBuilder: (_, animation, secondaryAnimation, child) {
            return FadeTransition(opacity: animation, child: child);
          },
          transitionDuration: const Duration(milliseconds: 600),
        ),
      );
    });
  }

  @override
  void dispose() {
    _statusTimer1?.cancel();
    _statusTimer2?.cancel();
    _introController.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;

    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFF021B38), // Deep Navy Midnight
              Color(0xFF003056), // Rich Ocean
              Color(0xFF005080), // Deep Teal Marine
              Color(0xFF0077B6), // Brand Primary Ocean Blue
            ],
          ),
        ),
        child: SafeArea(
          child: Stack(
            children: [
              // Subtle background decorative glows
              Positioned(
                top: -80,
                right: -80,
                child: Container(
                  width: 260,
                  height: 260,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: const Color(0xFF00B4D8).withAlpha(35),
                  ),
                ),
              ),
              Positioned(
                bottom: -60,
                left: -60,
                child: Container(
                  width: 240,
                  height: 240,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: const Color(0xFF06D6A0).withAlpha(25),
                  ),
                ),
              ),

              // Central Brand Content
              Center(
                child: SingleChildScrollView(
                  physics: const NeverScrollableScrollPhysics(),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 32),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        // Animated App Emblem (Pure Circular Crop - No Rectangle Edges)
                        FadeTransition(
                          opacity: _fadeAnimation,
                          child: ScaleTransition(
                            scale: _scaleAnimation,
                            child: ScaleTransition(
                              scale: _pulseAnimation,
                              child: Container(
                                width: 148,
                                height: 148,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  gradient: const LinearGradient(
                                    colors: [
                                      Color(0xFFFFE29F), // Lustrous Gold
                                      Color(0xFFFFAA00), // Deep Gold
                                      Color(0xFF00B4D8), // Cyan Glow
                                    ],
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: const Color(0xFFFFD166).withAlpha(100),
                                      blurRadius: 36,
                                      spreadRadius: 4,
                                      offset: const Offset(0, 6),
                                    ),
                                    BoxShadow(
                                      color: Colors.black.withAlpha(110),
                                      blurRadius: 24,
                                      offset: const Offset(0, 10),
                                    ),
                                  ],
                                ),
                                padding: const EdgeInsets.all(4), // Golden ring bezel
                                child: ClipOval(
                                  child: Container(
                                    color: const Color(0xFF021B38),
                                    child: Transform.scale(
                                      scale: 1.18, // Crops past the squircle/rectangle edges
                                      child: Image.asset(
                                        'assets/icon/app_icon.png',
                                        fit: BoxFit.cover,
                                        errorBuilder: (context, error, stackTrace) => Container(
                                          color: AppTheme.primary,
                                          child: const Icon(
                                            Icons.travel_explore,
                                            size: 72,
                                            color: Colors.white,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),

                        const SizedBox(height: 36),

                        // Title & Subtitle with Slide & Fade Animation
                        SlideTransition(
                          position: _slideAnimation,
                          child: FadeTransition(
                            opacity: _fadeAnimation,
                            child: Column(
                              children: [
                                Text(
                                  context.tr('profile.splash_title'),
                                  textAlign: TextAlign.center,
                                  style: GoogleFonts.poppins(
                                    fontSize: 28,
                                    fontWeight: FontWeight.w800,
                                    color: Colors.white,
                                    letterSpacing: 3.5,
                                    shadows: [
                                      Shadow(
                                        color: Colors.black.withAlpha(120),
                                        blurRadius: 12,
                                        offset: const Offset(0, 3),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withAlpha(22),
                                    borderRadius: BorderRadius.circular(20),
                                    border: Border.all(
                                      color: const Color(0xFFFFD166).withAlpha(140),
                                      width: 1,
                                    ),
                                  ),
                                  child: Text(
                                    context.tr('profile.splash_explore'),
                                    style: GoogleFonts.poppins(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: const Color(0xFFFFD166),
                                      letterSpacing: 3,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 18),
                                Text(
                                  context.tr('profile.splash_tagline'),
                                  textAlign: TextAlign.center,
                                  style: GoogleFonts.poppins(
                                    fontSize: 13,
                                    color: Colors.white.withAlpha(210),
                                    height: 1.5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),

                        const SizedBox(height: 48),

                        // Animated Micro Progress Bar & Dynamic Status
                        FadeTransition(
                          opacity: _fadeAnimation,
                          child: Column(
                            children: [
                              SizedBox(
                                width: size.width * 0.45,
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(10),
                                  child: const LinearProgressIndicator(
                                    minHeight: 4,
                                    backgroundColor: Colors.white24,
                                    valueColor: AlwaysStoppedAnimation<Color>(
                                      Color(0xFFFFD166),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 14),
                              AnimatedSwitcher(
                                duration: const Duration(milliseconds: 350),
                                child: Text(
                                  context.tr(_loadingStatusKey),
                                  key: ValueKey<String>(_loadingStatusKey),
                                  style: GoogleFonts.poppins(
                                    fontSize: 12,
                                    color: Colors.white70,
                                    letterSpacing: 0.5,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              // Bottom Attribution & Version
              Positioned(
                bottom: 18,
                left: 0,
                right: 0,
                child: FadeTransition(
                  opacity: _fadeAnimation,
                  child: Center(
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.verified,
                          size: 14,
                          color: Color(0xFF06D6A0),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          context.tr('profile.splash_official'),
                          style: GoogleFonts.poppins(
                            fontSize: 11,
                            color: Colors.white60,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
