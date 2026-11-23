import 'package:supabase_flutter/supabase_flutter.dart';
import 'supabase_service.dart';

/// -------------------------------------------------------
/// Auth Service - Sign up, Login, Logout, Profile Sync
/// -------------------------------------------------------

class AuthService {
  final _client = SupabaseService.client;

  /// Sign up with email & password, metadata, and insert into 'profiles' table
  Future<AuthResponse> signUp({
    required String email,
    required String password,
    required String fullName,
    required String role,
    required String phone,
    String? address,
  }) async {
    // 1. Create auth user with metadata
    final response = await _client.auth.signUp(
      email: email,
      password: password,
      data: {
        'full_name': fullName,
        'role': role,
        'phone': phone,
        if (address != null && address.isNotEmpty) 'address': address,
      },
    );

    // 2. Insert profile into 'profiles' table if user was created
    if (response.user != null) {
      try {
        await _client.from('profiles').upsert({
          'id': response.user!.id,
          'email': email,
          'full_name': fullName,
          'role': role,
          'phone': phone,
          'address': address,
          'created_at': DateTime.now().toIso8601String(),
        });
      } catch (e) {
        // If RLS prevents unconfirmed signup insertion, log and continue;
        // The profile will be synced on first login if email confirmation is enabled.
        // If email confirmation is disabled, this upsert succeeds.
      }
    }

    return response;
  }

  /// Login with email & password
  Future<AuthResponse> signIn({
    required String email,
    required String password,
  }) async {
    final response = await _client.auth.signInWithPassword(
      email: email,
      password: password,
    );

    // After sign-in, ensure profile row exists in 'profiles'
    if (response.user != null) {
      await _ensureProfileExists(response.user!);
    }

    return response;
  }

  /// Logout
  Future<void> signOut() async {
    await _client.auth.signOut();
  }

  /// Update user profile details (e.g. phone, address, full_name)
  Future<void> updateProfile({
    String? fullName,
    String? phone,
    String? address,
  }) async {
    final user = SupabaseService.currentUser;
    if (user == null) return;

    final updates = <String, dynamic>{};
    if (fullName != null) updates['full_name'] = fullName;
    if (phone != null) updates['phone'] = phone;
    if (address != null) updates['address'] = address;

    if (updates.isNotEmpty) {
      await _client.from('profiles').update(updates).eq('id', user.id);
    }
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
    } catch (_) {
      // If table query fails, fallback to user metadata from auth token
      return {
        'id': user.id,
        'email': user.email ?? '',
        'full_name': user.userMetadata?['full_name'] ?? '',
        'role': user.userMetadata?['role'] ?? 'senior',
        'phone': user.userMetadata?['phone'],
        'address': user.userMetadata?['address'],
        'created_at': DateTime.now().toIso8601String(),
      };
    }
  }

  /// Ensure a profile row exists in 'profiles' table once user is authenticated
  Future<void> _ensureProfileExists(User user) async {
    try {
      final existing = await _client
          .from('profiles')
          .select('id')
          .eq('id', user.id)
          .maybeSingle();

      if (existing == null) {
        await _client.from('profiles').insert({
          'id': user.id,
          'email': user.email ?? '',
          'full_name': user.userMetadata?['full_name'] ?? '',
          'role': user.userMetadata?['role'] ?? 'senior',
          'phone': user.userMetadata?['phone'],
          'address': user.userMetadata?['address'],
          'created_at': DateTime.now().toIso8601String(),
        });
      }
    } catch (_) {
      // Non-fatal if RLS blocks or row already exists
    }
  }
}
