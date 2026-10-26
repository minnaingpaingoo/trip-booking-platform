import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/config/supabase_config.dart';

class AuthRepository {
  SupabaseClient? get _client {
    if (!SupabaseConfig.isConfigured) return null;
    return Supabase.instance.client;
  }

  User? get currentUser => _client?.auth.currentUser;
  bool get isAuthenticated => currentUser != null;
  Stream<AuthState>? get authStateChanges => _client?.auth.onAuthStateChange;

  /// Sign up with Email and Password
  Future<AuthResponse> signUp({
    required String email,
    required String password,
    required String name,
    required String phone,
  }) async {
    if (_client == null) {
      throw Exception('Supabase connection is not configured.');
    }
    return await _client!.auth.signUp(
      email: email,
      password: password,
      data: {
        'name': name,
        'phone': phone,
      },
    );
  }

  /// Sign in with Email and Password
  Future<AuthResponse> signIn({
    required String email,
    required String password,
  }) async {
    if (_client == null) {
      throw Exception('Supabase connection is not configured.');
    }
    return await _client!.auth.signInWithPassword(
      email: email,
      password: password,
    );
  }

  /// Sign Out
  Future<void> signOut() async {
    if (_client != null) {
      await _client!.auth.signOut();
    }
  }

  /// Update user profile data (name, phone)
  Future<void> updateProfile({String? name, String? phone}) async {
    if (_client == null || currentUser == null) {
      throw Exception('No active user session to update.');
    }
    final currentMeta = currentUser!.userMetadata ?? {};
    final updatedData = Map<String, dynamic>.from(currentMeta);
    if (name != null) updatedData['name'] = name;
    if (phone != null) updatedData['phone'] = phone;

    await _client!.auth.updateUser(
      UserAttributes(data: updatedData),
    );
  }

  /// Get Current User Profile Data
  Map<String, dynamic> getUserProfile() {
    final user = currentUser;
    if (user == null) {
      return {
        'name': 'Guest User',
        'email': '',
        'phone': '',
      };
    }

    final metadata = user.userMetadata ?? {};
    final phone = (user.phone != null && user.phone!.isNotEmpty)
        ? user.phone!
        : (metadata['phone']?.toString() ?? '');

    return {
      'name': metadata['name'] ?? user.email?.split('@').first ?? 'User',
      'email': user.email ?? '',
      'phone': phone,
    };
  }
}


