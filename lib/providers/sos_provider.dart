import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import '../models/emergency_contact_model.dart';
import '../models/sos_event_model.dart';
import '../services/emergency_contact_service.dart';
import '../services/emergency_notification_service.dart';
import '../services/sos_service.dart';

/// -------------------------------------------------------
/// SOS Provider — End-to-End Emergency SOS State Management
/// -------------------------------------------------------

class SosProvider extends ChangeNotifier {
  final EmergencyContactService _contactService = EmergencyContactService();
  final SosService _sosService = SosService();

  /// Active notification service (Mock until Banglalink API is configured).
  EmergencyNotificationService _notificationService =
      MockEmergencyNotificationService();

  List<EmergencyContactModel> _contacts = [];
  bool _contactsFromSupabase = false;
  String? _contactsNotice;
  bool _isLoadingContacts = false;

  bool _isActivating = false;
  SosEventModel? _activeEvent;
  LocationResult? _locationResult;
  DialerResult? _dialerResult;
  String? _error;

  List<EmergencyContactModel> get contacts => _contacts;
  EmergencyContactModel? get primaryContact {
    if (_contacts.isEmpty) return null;
    return _contacts.firstWhere(
      (c) => c.isPrimary,
      orElse: () => _contacts.first,
    );
  }

  List<EmergencyContactModel> get secondaryContacts {
    final primary = primaryContact;
    if (primary == null) return [];
    return _contacts.where((c) => c.id != primary.id).toList();
  }

  bool get contactsFromSupabase => _contactsFromSupabase;
  String? get contactsNotice => _contactsNotice;
  bool get isLoadingContacts => _isLoadingContacts;

  bool get isActivating => _isActivating;
  SosEventModel? get activeEvent => _activeEvent;
  bool get hasActiveSos =>
      _activeEvent != null && _activeEvent!.status == SosEventStatus.active;
  LocationResult? get locationResult => _locationResult;
  DialerResult? get dialerResult => _dialerResult;
  String? get error => _error;
  EmergencyNotificationService get notificationService => _notificationService;

  void setNotificationService(EmergencyNotificationService service) {
    _notificationService = service;
    notifyListeners();
  }

  Future<void> loadContacts(String userId) async {
    _isLoadingContacts = true;
    _error = null;
    notifyListeners();

    try {
      final res = await _contactService.getContacts(userId);
      _contacts = res.contacts;
      _contactsFromSupabase = res.loadedFromSupabase;
      _contactsNotice = res.notice;
    } catch (e) {
      _error = e.toString().replaceAll('Exception: ', '');
    } finally {
      _isLoadingContacts = false;
      notifyListeners();
    }
  }

  Future<bool> addContact({
    required String userId,
    required String name,
    required String phone,
    required String relationship,
    required bool isPrimary,
  }) async {
    _error = null;
    try {
      await _contactService.addContact(
        userId: userId,
        name: name,
        phone: phone,
        relationship: relationship,
        isPrimary: isPrimary,
      );
      await loadContacts(userId);
      return true;
    } catch (e) {
      _error = e.toString().replaceAll('Exception: ', '');
      notifyListeners();
      return false;
    }
  }

  Future<void> setPrimaryContact(String userId, String contactId) async {
    await _contactService.setPrimaryContact(
      userId: userId,
      contactId: contactId,
    );
    await loadContacts(userId);
  }

  Future<void> deleteContact(String userId, String contactId) async {
    await _contactService.deleteContact(
      userId: userId,
      contactId: contactId,
    );
    await loadContacts(userId);
  }

  /// Triggers the complete SOS workflow:
  /// 1. Guards against repeated accidental triggers
  /// 2. Detects GPS location & generates Google Maps link
  /// 3. Loads emergency contacts
  /// 4. Sends (or simulates) SMS notifications for each contact
  /// 5. Attempts to open the native phone dialer for the primary contact
  /// 6. Records the SOS event
  Future<void> activateSos({
    required String userId,
    required String seniorName,
  }) async {
    if (_isActivating || hasActiveSos) return;

    _isActivating = true;
    _error = null;
    _dialerResult = null;
    _locationResult = const LocationResult(
      status: LocationDetectionStatus.detecting,
      message: 'Detecting GPS location...',
    );
    notifyListeners();

    try {
      // Ensure contacts are loaded
      if (_contacts.isEmpty) {
        await loadContacts(userId);
      }

      // Step 1: Detect GPS location
      final loc = await _sosService.detectLocation();
      _locationResult = loc;
      notifyListeners();

      // Step 2: Send / simulate SMS notifications to all emergency contacts
      final message =
          'EMERGENCY SOS from $seniorName via SmartHelp. Please check on them immediately.';
      final attempts = <SmsNotificationResult>[];

      for (final contact in _contacts) {
        final result = await _notificationService.sendEmergencySms(
          contactId: contact.id,
          recipientName: contact.name,
          recipientPhone: contact.phone,
          message: message,
          locationUrl: loc.mapsUrl,
        );
        attempts.add(result);
      }

      // Step 3: Record SOS event
      final draftEvent = SosEventModel(
        id: 'sos_${DateTime.now().microsecondsSinceEpoch}',
        userId: userId,
        latitude: loc.latitude,
        longitude: loc.longitude,
        mapsUrl: loc.mapsUrl,
        locationStatus: loc.status,
        status: SosEventStatus.active,
        createdAt: DateTime.now(),
        notificationAttempts: attempts,
      );

      _activeEvent = await _sosService.recordSosEvent(draftEvent);

      // Step 4: Open native dialer for primary contact (if valid)
      final primary = primaryContact;
      if (primary != null) {
        _dialerResult = await _sosService.openPhoneDialer(primary.phone);
      } else {
        _dialerResult = const DialerResult(
          status: DialerStatus.invalidPhone,
          message: 'No primary emergency contact configured.',
        );
      }
    } catch (e) {
      _error = 'SOS activation encountered an error: ${e.toString()}';
    } finally {
      _isActivating = false;
      notifyListeners();
    }
  }

  /// Manually open or retry the native phone dialer for the primary contact.
  Future<void> callPrimaryContact() async {
    final primary = primaryContact;
    if (primary == null) {
      _dialerResult = const DialerResult(
        status: DialerStatus.invalidPhone,
        message: 'No primary emergency contact configured.',
      );
      notifyListeners();
      return;
    }

    _dialerResult = await _sosService.openPhoneDialer(primary.phone);
    notifyListeners();
  }

  /// Retry notification for a single contact.
  Future<void> retryNotification({
    required String contactId,
    required String seniorName,
  }) async {
    if (_activeEvent == null) return;
    final contact = _contacts.where((c) => c.id == contactId).firstOrNull;
    if (contact == null) return;

    final message =
        'EMERGENCY SOS from $seniorName via SmartHelp. Please check on them immediately.';
    final retried = await _notificationService.sendEmergencySms(
      contactId: contact.id,
      recipientName: contact.name,
      recipientPhone: contact.phone,
      message: message,
      locationUrl: _activeEvent!.mapsUrl,
    );

    final updatedAttempts = _activeEvent!.notificationAttempts
        .map((a) => a.contactId == contactId ? retried : a)
        .toList();

    _activeEvent = await _sosService.recordSosEvent(
      _activeEvent!.copyWith(
        notificationAttempts: updatedAttempts,
        updatedAt: DateTime.now(),
      ),
    );
    notifyListeners();
  }

  Future<void> cancelSos() async {
    if (_activeEvent == null) return;
    _activeEvent = await _sosService.updateSosEventStatus(
      _activeEvent!,
      SosEventStatus.cancelled,
    );
    notifyListeners();
  }

  Future<void> completeSos() async {
    if (_activeEvent == null) return;
    _activeEvent = await _sosService.updateSosEventStatus(
      _activeEvent!,
      SosEventStatus.completed,
    );
    notifyListeners();
  }

  void resetSosState() {
    _activeEvent = null;
    _locationResult = null;
    _dialerResult = null;
    _error = null;
    notifyListeners();
  }

  Future<void> openDeviceLocationSettings() async {
    await Geolocator.openLocationSettings();
  }

  Future<void> openAppPermissionSettings() async {
    await Geolocator.openAppSettings();
  }
}
