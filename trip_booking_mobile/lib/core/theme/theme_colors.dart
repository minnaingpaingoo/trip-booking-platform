import 'package:flutter/material.dart';
import 'app_theme.dart';

/// Theme-aware colour helpers for the customer app.
///
/// Use these instead of hard-coded `Colors.white`, `Colors.grey.shadeXXX`,
/// `AppTheme.textPrimary` or pastel `Colors.xxx.shade50` backgrounds so the
/// screens look right in both Light and Dark mode.
extension ThemeColors on BuildContext {
  bool get isDark => Theme.of(this).brightness == Brightness.dark;

  /// Page / scaffold background.
  Color get pageBg => Theme.of(this).scaffoldBackgroundColor;

  /// Card / container / sheet surface (white in light mode).
  Color get surfaceColor => isDark ? AppTheme.darkSurface : Colors.white;

  /// Slightly raised surface (dialogs, inputs, chips).
  Color get surfaceHigh => isDark ? AppTheme.darkSurfaceHigh : Colors.white;

  /// Primary text colour.
  Color get textPrimary => isDark ? AppTheme.darkTextPrimary : AppTheme.textPrimary;

  /// Secondary / muted text (replaces grey.shade600 / shade700).
  Color get textMuted => isDark ? AppTheme.darkTextSecondary : Colors.grey.shade600;

  /// Faint text and icons (replaces grey.shade500 / shade400).
  Color get textFaint => isDark ? const Color(0xFF7C889B) : Colors.grey.shade500;

  /// Borders and dividers (replaces grey.shade200 / shade300).
  Color get borderColor => isDark ? AppTheme.darkBorder : Colors.grey.shade200;

  /// Subtle filled areas (replaces grey.shade50 / shade100 backgrounds).
  Color get subtleFill => isDark ? AppTheme.darkSurfaceHigh : Colors.grey.shade100;

  /// Pastel tinted background such as `Colors.blue.shade50`.
  Color tintBg(MaterialColor color) =>
      isDark ? color.shade900.withAlpha(90) : color.shade50;

  /// Border that matches [tintBg], such as `Colors.blue.shade200`.
  Color tintBorder(MaterialColor color) =>
      isDark ? color.shade700.withAlpha(140) : color.shade200;

  /// Readable foreground on a [tintBg] background (replaces shade700/800/900 text).
  Color tintText(MaterialColor color) =>
      isDark ? color.shade200 : color.shade800;
}
