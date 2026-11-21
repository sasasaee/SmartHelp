import 'package:supabase_flutter/supabase_flutter.dart';
import '../config/supabase_config.dart';

/// -------------------------------------------------------
/// Supabase Service - Handles DB and Auth access
/// -------------------------------------------------------

class SupabaseService {
  static SupabaseClient get client => Supabase.instance.client;

  /// Initialize Supabase (call once in main.dart)
  static Future<void> initialize() async {
    await Supabase.initialize(
      url: SupabaseConfig.supabaseUrl,
      publishableKey: SupabaseConfig.supabaseAnonKey,
    );
  }

  /// Get the current logged-in user
  static User? get currentUser => client.auth.currentUser;

  /// Check if user is logged in
  static bool get isLoggedIn => currentUser != null;
}
