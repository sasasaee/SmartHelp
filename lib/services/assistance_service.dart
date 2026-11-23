import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/help_request_model.dart';
import '../models/user_model.dart';
import 'supabase_service.dart';

/// -------------------------------------------------------
/// Backend Service: Assistance Service
/// -------------------------------------------------------
/// Communicates directly with Supabase database & secure RPC functions.
/// Enforces database-side verification for user roles, ownership,
/// and race-condition prevention. All state transitions (accept, complete, cancel)
/// and privacy-filtered available requests are routed through secure PostgreSQL RPC functions.
/// -------------------------------------------------------

class AssistanceService {
  final SupabaseClient _client = SupabaseService.client;
  static const String _tableName = 'help_requests';

  /// Submit a new help request from a senior citizen to Supabase
  /// Stores senior phone and request-specific address in help_requests.
  Future<HelpRequestModel> createRequest({
    required String seniorId,
    required String seniorName,
    String? seniorPhone,
    String? address,
    required String category,
    required String urgency,
    required String description,
  }) async {
    final response = await _client
        .from(_tableName)
        .insert({
          'senior_id': seniorId,
          'senior_name': seniorName,
          'senior_phone': seniorPhone,
          'address': address,
          'category': category,
          'urgency': urgency,
          'description': description,
          'status': 'pending',
          'created_at': DateTime.now().toIso8601String(),
        })
        .select()
        .single();

    return HelpRequestModel.fromMap(response);
  }

  /// Get all requests created by a specific senior citizen from Supabase
  Future<List<HelpRequestModel>> getSeniorRequests(String seniorId) async {
    final response = await _client
        .from(_tableName)
        .select()
        .eq('senior_id', seniorId)
        .order('created_at', ascending: false);

    return (response as List)
        .map((item) => HelpRequestModel.fromMap(item as Map<String, dynamic>))
        .toList();
  }

  /// Get all available pending requests waiting for volunteers
  /// Routed through secure RPC 'get_available_help_requests' which strictly
  /// redacts senior_phone and address at the database level for privacy prior to acceptance.
  Future<List<HelpRequestModel>> getAvailableRequests() async {
    final response = await _client.rpc('get_available_help_requests');

    return (response as List)
        .map((item) => HelpRequestModel.fromMap(item as Map<String, dynamic>))
        .toList();
  }

  /// Volunteer accepts a help request via secure atomic RPC function
  /// Prevents race conditions (two volunteers accepting the same request)
  /// and verifies volunteer role on the database side.
  Future<void> acceptRequest({
    required String requestId,
    String? volunteerId,
    String? volunteerName,
  }) async {
    await _client.rpc(
      'accept_help_request',
      params: {'p_request_id': requestId},
    );
  }

  /// Senior citizen marks accepted task as completed via secure RPC
  /// Verifies senior ownership and accepted status on the database side.
  Future<void> completeRequest(String requestId) async {
    await _client.rpc(
      'complete_help_request',
      params: {'p_request_id': requestId},
    );
  }

  /// Senior cancels their request via secure RPC
  /// Allowed as long as the task has not already been completed or cancelled.
  Future<void> cancelRequest(String requestId) async {
    await _client.rpc(
      'cancel_help_request',
      params: {'p_request_id': requestId},
    );
  }

  /// Get active accepted tasks for a volunteer from Supabase
  /// Allowed by RLS because volunteer_id matches auth.uid(). Returns senior contact and address.
  Future<List<HelpRequestModel>> getVolunteerActiveTasks(
    String volunteerId,
  ) async {
    final response = await _client
        .from(_tableName)
        .select()
        .eq('volunteer_id', volunteerId)
        .eq('status', 'accepted')
        .order('created_at', ascending: false);

    return (response as List)
        .map((item) => HelpRequestModel.fromMap(item as Map<String, dynamic>))
        .toList();
  }

  /// Get completed tasks history for a volunteer from Supabase
  Future<List<HelpRequestModel>> getVolunteerHistory(String volunteerId) async {
    final response = await _client
        .from(_tableName)
        .select()
        .eq('volunteer_id', volunteerId)
        .eq('status', 'completed')
        .order('created_at', ascending: false);

    return (response as List)
        .map((item) => HelpRequestModel.fromMap(item as Map<String, dynamic>))
        .toList();
  }

  /// Fetch assigned volunteer's profile
  /// Allowed by RLS only after a request has been accepted by this volunteer.
  Future<UserModel?> getVolunteerProfile(String volunteerId) async {
    try {
      final response = await _client
          .from('profiles')
          .select()
          .eq('id', volunteerId)
          .maybeSingle();

      if (response != null) {
        return UserModel.fromMap(response);
      }
      return null;
    } catch (_) {
      return null;
    }
  }
}
