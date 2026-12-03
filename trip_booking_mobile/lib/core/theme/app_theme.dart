import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTheme {
  // Brand Palette: Modern Cyan / Deep Ocean / Emerald
  static const Color primary = Color(0xFF0077B6);      // Deep Ocean Blue
  static const Color primaryLight = Color(0xFF00B4D8); // Bright Cyan
  static const Color primaryDark = Color(0xFF03045E);  // Midnight Navy
  static const Color secondary = Color(0xFF06D6A0);    // Vibrant Emerald Mint
  static const Color accent = Color(0xFFFFB703);       // Warm Sun Amber
  static const Color error = Color(0xFFE63946);        // Coral Red

  static const Color background = Color(0xFFF8F9FA);   // Clean Off-White
  static const Color surface = Colors.white;
  static const Color textPrimary = Color(0xFF1D2A44);
  static const Color textSecondary = Color(0xFF6C757D);

  // Dark palette
  static const Color darkBackground = Color(0xFF0E1521);
  static const Color darkSurface = Color(0xFF172131);
  static const Color darkSurfaceHigh = Color(0xFF1F2B3E);
  static const Color darkBorder = Color(0xFF2B384D);
  static const Color darkTextPrimary = Color(0xFFE8EDF5);
  static const Color darkTextSecondary = Color(0xFF9BA7BA);

  /// Light theme (also used by the Admin Panel, which is always light).
  static ThemeData get lightTheme => build(Brightness.light);

  static ThemeData get darkTheme => build(Brightness.dark);

  /// Builds the app theme. When [myanmar] is true a Myanmar-capable font is
  /// used so Burmese text renders correctly on every platform.
  static ThemeData build(Brightness brightness, {bool myanmar = false}) {
    final isDark = brightness == Brightness.dark;
    final bg = isDark ? darkBackground : background;
    final surf = isDark ? darkSurface : surface;
    final onSurface = isDark ? darkTextPrimary : textPrimary;
    final onSurfaceMuted = isDark ? darkTextSecondary : textSecondary;
    final border = isDark ? darkBorder : Colors.grey.shade200;

    TextStyle font({
      Color? color,
      double? fontSize,
      FontWeight? fontWeight,
    }) {
      return myanmar
          ? GoogleFonts.notoSansMyanmar(
              color: color,
              fontSize: fontSize,
              fontWeight: fontWeight,
            )
          : GoogleFonts.poppins(
              color: color,
              fontSize: fontSize,
              fontWeight: fontWeight,
            );
    }

    final rawTextTheme = myanmar
        ? GoogleFonts.notoSansMyanmarTextTheme()
        : GoogleFonts.poppinsTextTheme();
    final baseTextTheme = rawTextTheme.apply(
      bodyColor: onSurface,
      displayColor: onSurface,
    );

    final colorScheme = ColorScheme.fromSeed(
      seedColor: primary,
      brightness: brightness,
      primary: primary,
      secondary: secondary,
      surface: surf,
      error: error,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      scaffoldBackgroundColor: bg,
      primaryColor: primary,
      colorScheme: colorScheme,
      dividerColor: border,
      textTheme: baseTextTheme.copyWith(
        headlineMedium: baseTextTheme.headlineMedium?.copyWith(
          color: onSurface,
          fontWeight: FontWeight.bold,
          letterSpacing: -0.5,
        ),
        titleLarge: baseTextTheme.titleLarge?.copyWith(
          color: onSurface,
          fontWeight: FontWeight.w700,
        ),
        titleMedium: baseTextTheme.titleMedium?.copyWith(
          color: onSurface,
          fontWeight: FontWeight.w600,
        ),
        bodyLarge: baseTextTheme.bodyLarge?.copyWith(
          color: onSurface,
        ),
        bodyMedium: baseTextTheme.bodyMedium?.copyWith(
          color: onSurfaceMuted,
        ),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: surf,
        foregroundColor: onSurface,
        elevation: 0,
        centerTitle: false,
        scrolledUnderElevation: 1,
        iconTheme: IconThemeData(color: onSurface),
        titleTextStyle: font(
          color: onSurface,
          fontSize: 20,
          fontWeight: FontWeight.bold,
        ),
      ),
      cardTheme: CardThemeData(
        color: surf,
        elevation: isDark ? 0 : 2,
        shadowColor: primary.withAlpha(25),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: isDark ? BorderSide(color: border) : BorderSide.none,
        ),
        clipBehavior: Clip.antiAlias,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: isDark ? darkSurfaceHigh : surf,
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: isDark ? darkSurfaceHigh : surf,
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: isDark ? darkSurfaceHigh : surf,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: surf,
        indicatorColor: primary.withAlpha(isDark ? 70 : 40),
        labelTextStyle: WidgetStatePropertyAll(
          font(fontSize: 12, fontWeight: FontWeight.w500, color: onSurface),
        ),
      ),
      listTileTheme: ListTileThemeData(
        iconColor: onSurfaceMuted,
        textColor: onSurface,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: font(
            fontWeight: FontWeight.w600,
            fontSize: 15,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: isDark ? darkSurfaceHigh : Colors.grey.shade50,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(
            color: isDark ? darkBorder : Colors.grey.shade300,
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: primary, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: error),
        ),
        hintStyle: TextStyle(
          color: isDark ? darkTextSecondary : Colors.grey.shade400,
          fontSize: 14,
        ),
      ),
    );
  }
}
