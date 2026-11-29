// -------------------------------------------------------
// Models: SOS Event & Notification Attempt
// -------------------------------------------------------

enum SosEventStatus { idle, activating, active, cancelled, completed }

enum LocationDetectionStatus {
  idle,
  detecting,
  available,
  permissionDenied,
  permissionPermanentlyDenied,
  serviceDisabled,
  unavailable,
}

enum NotificationDeliveryStatus {
  pending,
  simulated,
  sent,
  failed,
}

class SmsNotificationResult {
  final String contactId;
  final String recipientName;
  final String recipientPhone;
  final NotificationDeliveryStatus status;
  final bool isSimulated;
  final String providerName;
  final String messagePreview;
  final String? locationUrl;
  final String? detailMessage;
  final DateTime timestamp;

  const SmsNotificationResult({
    required this.contactId,
    required this.recipientName,
    required this.recipientPhone,
    required this.status,
    required this.isSimulated,
    required this.providerName,
    required this.messagePreview,
    this.locationUrl,
    this.detailMessage,
    required this.timestamp,
  });

  Map<String, dynamic> toMap() {
    return {
      'contact_id': contactId,
      'recipient_name': recipientName,
      'recipient_phone': recipientPhone,
      'status': status.name,
      'is_simulated': isSimulated,
      'provider_name': providerName,
      'location_url': locationUrl,
      'detail_message': detailMessage,
      'timestamp': timestamp.toIso8601String(),
    };
  }
}

class SosEventModel {
  final String id;
  final String userId;
  final double? latitude;
  final double? longitude;
  final String? mapsUrl;
  final LocationDetectionStatus locationStatus;
  final SosEventStatus status;
  final DateTime createdAt;
  final DateTime? updatedAt;
  final bool persistedToSupabase;
  final List<SmsNotificationResult> notificationAttempts;

  const SosEventModel({
    required this.id,
    required this.userId,
    this.latitude,
    this.longitude,
    this.mapsUrl,
    required this.locationStatus,
    required this.status,
    required this.createdAt,
    this.updatedAt,
    this.persistedToSupabase = false,
    this.notificationAttempts = const [],
  });

  SosEventModel copyWith({
    String? id,
    String? userId,
    double? latitude,
    double? longitude,
    String? mapsUrl,
    LocationDetectionStatus? locationStatus,
    SosEventStatus? status,
    DateTime? createdAt,
    DateTime? updatedAt,
    bool? persistedToSupabase,
    List<SmsNotificationResult>? notificationAttempts,
  }) {
    return SosEventModel(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      mapsUrl: mapsUrl ?? this.mapsUrl,
      locationStatus: locationStatus ?? this.locationStatus,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      persistedToSupabase: persistedToSupabase ?? this.persistedToSupabase,
      notificationAttempts: notificationAttempts ?? this.notificationAttempts,
    );
  }

  Map<String, dynamic> toSupabaseMap() {
    return {
      'id': id,
      'user_id': userId,
      'latitude': latitude,
      'longitude': longitude,
      'maps_url': mapsUrl,
      'location_status': locationStatus.name,
      'status': status.name,
      'notification_attempts':
          notificationAttempts.map((e) => e.toMap()).toList(),
      'created_at': createdAt.toIso8601String(),
      if (updatedAt != null) 'updated_at': updatedAt!.toIso8601String(),
    };
  }
}
