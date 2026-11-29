import '../models/emergency_contact_model.dart';
import '../models/sos_event_model.dart';

/// -------------------------------------------------------
/// Emergency Notification Service Abstraction
/// -------------------------------------------------------
/// Defines the contract for sending emergency SMS alerts.
/// Current active implementation: [MockEmergencyNotificationService]
/// Future production implementation: [BanglalinkEmergencyNotificationService]
/// -------------------------------------------------------

abstract class EmergencyNotificationService {
  /// Human-readable name of the notification provider.
  String get providerName;

  /// Whether this implementation is simulated (does NOT send real SMS).
  bool get isSimulated;

  /// Whether this provider is currently enabled and ready to send.
  bool get isEnabled;

  /// Sends (or simulates sending) an emergency SMS to [recipientPhone].
  Future<SmsNotificationResult> sendEmergencySms({
    required String contactId,
    required String recipientName,
    required String recipientPhone,
    required String message,
    String? locationUrl,
  });
}

/// -------------------------------------------------------
/// Mock / Simulated Emergency Notification Service
/// -------------------------------------------------------
/// Used while Banglalink SMS API credentials & Edge Function are not yet active.
/// Always returns [NotificationDeliveryStatus.simulated] and [isSimulated: true].
/// Never claims that a real SMS was delivered.
/// -------------------------------------------------------

class MockEmergencyNotificationService implements EmergencyNotificationService {
  @override
  String get providerName => 'Simulated SMS (Mock)';

  @override
  bool get isSimulated => true;

  @override
  bool get isEnabled => true;

  @override
  Future<SmsNotificationResult> sendEmergencySms({
    required String contactId,
    required String recipientName,
    required String recipientPhone,
    required String message,
    String? locationUrl,
  }) async {
    // Brief simulated network delay
    await Future.delayed(const Duration(milliseconds: 350));

    if (!EmergencyContactModel.isValidPhone(recipientPhone)) {
      return SmsNotificationResult(
        contactId: contactId,
        recipientName: recipientName,
        recipientPhone: recipientPhone,
        status: NotificationDeliveryStatus.failed,
        isSimulated: true,
        providerName: providerName,
        messagePreview: message,
        locationUrl: locationUrl,
        detailMessage: 'Invalid phone number format. Cannot simulate SMS.',
        timestamp: DateTime.now(),
      );
    }

    final fullBody = locationUrl != null && locationUrl.isNotEmpty
        ? '$message Location: $locationUrl'
        : message;

    return SmsNotificationResult(
      contactId: contactId,
      recipientName: recipientName,
      recipientPhone: recipientPhone,
      status: NotificationDeliveryStatus.simulated,
      isSimulated: true,
      providerName: providerName,
      messagePreview: fullBody,
      locationUrl: locationUrl,
      detailMessage:
          'Simulated only — no real SMS was sent. Configure Banglalink API to enable real delivery.',
      timestamp: DateTime.now(),
    );
  }
}

/// -------------------------------------------------------
/// Banglalink Emergency Notification Service (Placeholder)
/// -------------------------------------------------------
/// IMPORTANT:
/// - Keep disabled ([isEnabled] == false) until official Banglalink SMS API
///   documentation, Sender ID, and credentials are available.
/// - NEVER store Banglalink API keys, usernames, or secrets in Flutter code.
/// - Route all real requests through a Supabase Edge Function (e.g.
///   `functions.invoke('send-sos-sms', ...)`), where Banglalink credentials live
///   safely in server-side environment secrets.
/// -------------------------------------------------------

class BanglalinkEmergencyNotificationService
    implements EmergencyNotificationService {
  /// Disabled until official Banglalink API documentation & credentials exist.
  final bool _enabled;

  /// Integration point: Supabase Edge Function name or secure backend proxy URL.
  /// Example when activated: 'send-banglalink-sos-sms'
  static const String _edgeFunctionName = 'UNCONFIGURED_EDGE_FUNCTION';

  /// Integration point: Approved Banglalink Sender ID / masking name.
  /// Populated on the backend Edge Function from environment secrets.
  static const String _senderIdNote = 'BACKEND_SECRET_SENDER_ID';

  const BanglalinkEmergencyNotificationService({bool enabled = false})
      : _enabled = enabled;

  @override
  String get providerName => 'Banglalink SMS API (Placeholder)';

  @override
  bool get isSimulated => false;

  @override
  bool get isEnabled => _enabled;

  @override
  Future<SmsNotificationResult> sendEmergencySms({
    required String contactId,
    required String recipientName,
    required String recipientPhone,
    required String message,
    String? locationUrl,
  }) async {
    if (!_enabled) {
      return SmsNotificationResult(
        contactId: contactId,
        recipientName: recipientName,
        recipientPhone: recipientPhone,
        status: NotificationDeliveryStatus.failed,
        isSimulated: false,
        providerName: providerName,
        messagePreview: message,
        locationUrl: locationUrl,
        detailMessage:
            'Banglalink SMS integration is currently disabled. Official API endpoint, credentials, and Sender ID are required.',
        timestamp: DateTime.now(),
      );
    }

    if (!EmergencyContactModel.isValidPhone(recipientPhone)) {
      return SmsNotificationResult(
        contactId: contactId,
        recipientName: recipientName,
        recipientPhone: recipientPhone,
        status: NotificationDeliveryStatus.failed,
        isSimulated: false,
        providerName: providerName,
        messagePreview: message,
        locationUrl: locationUrl,
        detailMessage: 'Invalid recipient phone number.',
        timestamp: DateTime.now(),
      );
    }

    // -------------------------------------------------------------------------
    // FUTURE INTEGRATION POINTS (Do NOT activate until official Banglalink
    // API documentation and credentials are provided):
    //
    // 1. API Endpoint (Server-side only inside Supabase Edge Function):
    //    The Edge Function `$_edgeFunctionName` will call the official
    //    Banglalink SMS Gateway endpoint from Deno/server runtime.
    //
    // 2. Authentication Credentials (Server-side secrets only):
    //    Store Banglalink API key / token / username / password in Supabase
    //    Edge Function secrets (`supabase secrets set BANGLALINK_API_KEY=...`).
    //    The Flutter client only passes the user's Supabase JWT session.
    //
    // 3. Sender ID:
    //    Configured on the backend (`$_senderIdNote`) per Banglalink approval.
    //
    // 4. Request Payload (to Supabase Edge Function):
    //    {
    //      'recipient_phone': EmergencyContactModel.sanitizeForDialer(recipientPhone),
    //      'recipient_name': recipientName,
    //      'message': message,
    //      'location_url': locationUrl,
    //    }
    //
    // 5. API Response Handling:
    //    Parse Edge Function JSON response (e.g. `{ success, message_id, error }`)
    //    and handle HTTP 4xx/5xx or network timeouts gracefully.
    //
    // 6. Delivery Status:
    //    Map gateway acceptance to [NotificationDeliveryStatus.sent] or
    //    [NotificationDeliveryStatus.failed] with gateway message ID/error.
    // -------------------------------------------------------------------------

    return SmsNotificationResult(
      contactId: contactId,
      recipientName: recipientName,
      recipientPhone: recipientPhone,
      status: NotificationDeliveryStatus.failed,
      isSimulated: false,
      providerName: providerName,
      messagePreview: message,
      locationUrl: locationUrl,
      detailMessage:
          'Banglalink Edge Function ($_edgeFunctionName) is not yet deployed.',
      timestamp: DateTime.now(),
    );
  }
}
