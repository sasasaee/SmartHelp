import 'package:supabase_flutter/supabase_flutter.dart';
import 'supabase_service.dart';

/// -------------------------------------------------------
/// Auth Service - Sign up, Login, Logout
/// -------------------------------------------------------

class AuthService {
  final _client = SupabaseService.client;

  /// Sign up with email & password, then insert profile row
  Future<AuthResponse> signUp({
    required String email,
    required String password,
    required String fullName,
    required String role,
    String? phone,
  }) async {
    // 1. Create auth user with metadata
    final response = await _client.auth.signUp(
      email: email,
      password: password,
      data: {
        'full_name': fullName,
        'role': role,
        'phone': phone,
      },
    );

    // 2. Insert profile into 'profiles' table
    if (response.user != null) {
      await _client.from('profiles').upsert({
        'id': response.user!.id,
        'email': email,
        'full_name': fullName,
        'role': role,
        'phone': phone,
        'created_at': DateTime.now().toIso8601String(),
      });
    }

    return response;
  }

  /// Login with email & password
  Future<AuthResponse> signIn({
    required String email,
    required String password,
  }) async {
    return await _client.auth.signInWithPassword(
      email: email,
      password: password,
    );
  }

  /// Logout
  Future<void> signOut() async {
    await _client.auth.signOut();
  }

  /// Get the current user's profile from the 'profiles' table
  Future<Map<String, dynamic>?> getUserProfile() async {
    final user = SupabaseService.currentUser;
    if (user == null) return null;

    try {
      final response = await _client
          .from('profiles')
          .select()
          .eq('id', user.id)
          .single();
      return response;
    } catch (e) {
      // Profile might not exist yet, return metadata fallback
      return {
        'id': user.id,
        'email': user.email ?? '',
        'full_name': user.userMetadata?['full_name'] ?? '',
        'role': user.userMetadata?['role'] ?? 'senior',
        'phone': user.userMetadata?['phone'],
        'created_at': DateTime.now().toIso8601String(),
      };
    }
  }
}
