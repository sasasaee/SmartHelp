import 'package:flutter/material.dart';
import '../models/help_request_model.dart';
import '../models/user_model.dart';
import '../services/assistance_service.dart';

/// -------------------------------------------------------
/// Backend Provider: Assistance Provider
/// -------------------------------------------------------
/// Connects the AssistanceService with Flutter UI components.
/// Surfaces live Supabase query results and transparently reports errors.
/// -------------------------------------------------------

class AssistanceProvider extends ChangeNotifier {
  final AssistanceService _service = AssistanceService();

  List<HelpRequestModel> _seniorRequests = [];
  List<HelpRequestModel> _availableRequests = [];
  List<HelpRequestModel> _activeTasks = [];
  List<HelpRequestModel> _history = [];
  final Map<String, UserModel> _volunteerProfiles = {};

  bool _isLoading = false;
  String? _error;

  List<HelpRequestModel> get seniorRequests => _seniorRequests;
  List<HelpRequestModel> get availableRequests => _availableRequests;
  List<HelpRequestModel> get activeTasks => _activeTasks;
  List<HelpRequestModel> get history => _history;
  Map<String, UserModel> get volunteerProfiles => _volunteerProfiles;
  bool get isLoading => _isLoading;
  String? get error => _error;

  // -------------------------------------------------------
  // Senior Operations
  // -------------------------------------------------------

  Future<void> loadSeniorRequests(String seniorId) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      _seniorRequests = await _service.getSeniorRequests(seniorId);
    } catch (e) {
      _error = e.toString().replaceAll('Exception: ', '');
      _seniorRequests = [];
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> submitRequest({
    required String seniorId,
    required String seniorName,
    String? seniorPhone,
    String? address,
    required String category,
    required String urgency,
    required String description,
  }) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final newReq = await _service.createRequest(
        seniorId: seniorId,
        seniorName: seniorName,
        seniorPhone: seniorPhone,
        address: address,
        category: category,
        urgency: urgency,
        description: description,
      );
      _seniorRequests.insert(0, newReq);
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _error = e.toString().replaceAll('Exception: ', '');
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  /// Senior marks task as completed once volunteer finishes
  Future<bool> completeRequest(String requestId, String seniorId) async {
    _error = null;
    try {
      await _service.completeRequest(requestId);
      await loadSeniorRequests(seniorId);
      return true;
    } catch (e) {
      _error = e.toString().replaceAll('Exception: ', '');
      notifyListeners();
      return false;
    }
  }

  Future<bool> cancelRequest(String requestId, String seniorId) async {
    _error = null;
    try {
      await _service.cancelRequest(requestId);
      await loadSeniorRequests(seniorId);
      return true;
    } catch (e) {
      _error = e.toString().replaceAll('Exception: ', '');
      notifyListeners();
      return false;
    }
  }

  /// Fetch and cache assigned volunteer profile for an accepted request
  Future<UserModel?> getVolunteerProfile(String volunteerId) async {
    if (_volunteerProfiles.containsKey(volunteerId)) {
      return _volunteerProfiles[volunteerId];
    }
    try {
      final profile = await _service.getVolunteerProfile(volunteerId);
      if (profile != null) {
        _volunteerProfiles[volunteerId] = profile;
        notifyListeners();
      }
      return profile;
    } catch (_) {
      return null;
    }
  }

  // -------------------------------------------------------
  // Volunteer Operations
  // -------------------------------------------------------

  Future<void> loadAvailableRequests() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      _availableRequests = await _service.getAvailableRequests();
    } catch (e) {
      _error = e.toString().replaceAll('Exception: ', '');
      _availableRequests = [];
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> acceptRequest({
    required String requestId,
    required String volunteerId,
    required String volunteerName,
  }) async {
    _error = null;
    try {
      await _service.acceptRequest(
        requestId: requestId,
        volunteerId: volunteerId,
        volunteerName: volunteerName,
      );
      // Remove from available list and refresh active tasks
      _availableRequests.removeWhere((r) => r.id == requestId);
      await loadActiveTasks(volunteerId);
      notifyListeners();
      return true;
    } catch (e) {
      _error = e.toString().replaceAll('Exception: ', '');
      notifyListeners();
      return false;
    }
  }

  Future<void> loadActiveTasks(String volunteerId) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      _activeTasks = await _service.getVolunteerActiveTasks(volunteerId);
    } catch (e) {
      _error = e.toString().replaceAll('Exception: ', '');
      _activeTasks = [];
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> loadHistory(String volunteerId) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      _history = await _service.getVolunteerHistory(volunteerId);
    } catch (e) {
      _error = e.toString().replaceAll('Exception: ', '');
      _history = [];
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
