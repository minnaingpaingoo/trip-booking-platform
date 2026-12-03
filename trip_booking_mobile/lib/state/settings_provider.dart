import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/l10n/app_strings.dart';

/// User-selected app preferences (persisted on device).
class AppSettings {
  final ThemeMode themeMode;
  final Locale locale;

  const AppSettings({required this.themeMode, required this.locale});

  AppSettings copyWith({ThemeMode? themeMode, Locale? locale}) => AppSettings(
        themeMode: themeMode ?? this.themeMode,
        locale: locale ?? this.locale,
      );
}

/// Overridden in `main()` with the real [SharedPreferences] instance.
final sharedPreferencesProvider = Provider<SharedPreferences?>((ref) => null);

class AppSettingsNotifier extends StateNotifier<AppSettings> {
  static const String _themeKey = 'app_theme_mode';
  static const String _localeKey = 'app_locale';

  final SharedPreferences? _prefs;

  AppSettingsNotifier(this._prefs)
      : super(
          AppSettings(
            themeMode: _readTheme(_prefs),
            locale: _readLocale(_prefs),
          ),
        );

  static ThemeMode _readTheme(SharedPreferences? prefs) {
    switch (prefs?.getString(_themeKey)) {
      case 'dark':
        return ThemeMode.dark;
      case 'system':
        return ThemeMode.system;
      default:
        return ThemeMode.light;
    }
  }

  static Locale _readLocale(SharedPreferences? prefs) {
    return prefs?.getString(_localeKey) == 'my'
        ? AppStrings.myanmar
        : AppStrings.english;
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    state = state.copyWith(themeMode: mode);
    final value = mode == ThemeMode.dark
        ? 'dark'
        : (mode == ThemeMode.system ? 'system' : 'light');
    await _prefs?.setString(_themeKey, value);
  }

  Future<void> setLocale(Locale locale) async {
    state = state.copyWith(locale: locale);
    await _prefs?.setString(_localeKey, locale.languageCode);
  }
}

final appSettingsProvider =
    StateNotifierProvider<AppSettingsNotifier, AppSettings>((ref) {
  return AppSettingsNotifier(ref.watch(sharedPreferencesProvider));
});

/// Number of Admin Panel screens currently on screen. While > 0 the app is
/// forced to Light mode + English (the Admin Panel is not themed/translated).
final adminModeCountProvider = StateProvider<int>((ref) => 0);

/// Marks its subtree as part of the Admin Panel (forces Light mode + English).
class AdminModeScope extends ConsumerStatefulWidget {
  final Widget child;

  const AdminModeScope({super.key, required this.child});

  @override
  ConsumerState<AdminModeScope> createState() => _AdminModeScopeState();
}

class _AdminModeScopeState extends ConsumerState<AdminModeScope> {
  late final StateController<int> _counter;

  @override
  void initState() {
    super.initState();
    _counter = ref.read(adminModeCountProvider.notifier);
    Future.microtask(() => _counter.state = _counter.state + 1);
  }

  @override
  void dispose() {
    Future.microtask(() {
      if (_counter.state > 0) _counter.state = _counter.state - 1;
    });
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
