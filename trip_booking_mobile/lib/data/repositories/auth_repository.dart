import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/config/supabase_config.dart';

class AuthRepository {
  SupabaseClient? get _client {
    if (!SupabaseConfig.isConfigured) return null;
    return Supabase.instance.client;
  }

  User? get currentUser => _client?.auth.currentUser;
  bool get isAuthenticated => _demoUser != null || currentUser != null;
  Stream<AuthState>? get authStateChanges => _client?.auth.onAuthStateChange;

  // Demo user session for offline testing
  static Map<String, dynamic>? _demoUser;

  /// Sign up with Email and Password
  Future<AuthResponse?> signUp({
    required String email,
    required String password,
    required String name,
    required String phone,
  }) async {
    if (_client != null) {
      final res = await _client!.auth.signUp(
        email: email,
        password: password,
        data: {
          'name': name,
          'phone': phone,
        },
      );
      return res;
    }

    // Demo Mode fallback
    _demoUser = {
      'name': name,
      'email': email,
      'phone': phone,
    };
    return null;
  }

  /// Sign in with Email and Password
  Future<AuthResponse?> signIn({
    required String email,
    required String password,
  }) async {
    if (_client != null) {
      final res = await _client!.auth.signInWithPassword(
        email: email,
        password: password,
      );
      return res;
    }

    // Demo Mode fallback
    _demoUser = {
      'name': email.split('@').first,
      'email': email,
      'phone': '',
    };
    return null;
  }


  /// Sign Out
  Future<void> signOut() async {
    _demoUser = null;
    if (_client != null) {
      await _client!.auth.signOut();
    }
  }

  /// Get Current User Profile Data
  Map<String, dynamic> getUserProfile() {
    if (_demoUser != null) {
      return _demoUser!;
    }

    final user = currentUser;
    if (user == null) {
      return {
        'name': 'Guest User',
        'email': '',
        'phone': '',
      };
    }

    final metadata = user.userMetadata ?? {};
    return {
      'name': metadata['name'] ?? user.email?.split('@').first ?? 'User',
      'email': user.email ?? '',
      'phone': metadata['phone'] ?? '',
    };
  }
}
