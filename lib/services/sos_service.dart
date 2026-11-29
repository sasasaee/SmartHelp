import 'package:geolocator/geolocator.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/emergency_contact_model.dart';
import '../models/sos_event_model.dart';
import 'supabase_service.dart';

/// -------------------------------------------------------
/// SOS Service: GPS Location, Native Dialer, and Event Logging
/// -------------------------------------------------------

class LocationResult {
  final LocationDetectionStatus status;
  final double? latitude;
  final double? longitude;
  final String? mapsUrl;
  final String message;

  const LocationResult({
    required this.status,
    this.latitude,
    this.longitude,
    this.mapsUrl,
    required this.message,
  });
}

enum DialerStatus {
  idle,
  dialerOpened,
  invalidPhone,
  unsupportedPlatform,
  failed,
}

class DialerResult {
  final DialerStatus status;
  final String message;

  const DialerResult({required this.status, required this.message});
}

class SosService {
  static const String _sosTableName = 'sos_events';
  final SupabaseClient _client = SupabaseService.client;

  /// Generates a Google Maps location URL from GPS coordinates.
  static String buildGoogleMapsUrl(double latitude, double longitude) {
    final lat = latitude.toStringAsFixed(6);
    final lng = longitude.toStringAsFixed(6);
    return 'https://www.google.com/maps/search/?api=1&query=$lat,$lng';
  }

  /// Retrieves the user's current GPS position, requesting permission if needed.
  /// Never throws; returns a structured [LocationResult] so the SOS flow can
  /// continue gracefully even if GPS or permissions are unavailable.
  Future<LocationResult> detectLocation() async {
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        return const LocationResult(
          status: LocationDetectionStatus.serviceDisabled,
          message:
              'Location services (GPS) are turned off. SOS continued without GPS coordinates.',
        );
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          return const LocationResult(
            status: LocationDetectionStatus.permissionDenied,
            message:
                'Location permission was denied. SOS continued without GPS coordinates.',
          );
        }
      }

      if (permission == LocationPermission.deniedForever) {
        return const LocationResult(
          status: LocationDetectionStatus.permissionPermanentlyDenied,
          message:
              'Location permission is permanently denied. Enable it in device/browser settings.',
        );
      }

      Position? position;
      try {
        position = await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.high,
            timeLimit: Duration(seconds: 10),
          ),
        );
      } catch (_) {
        // Fallback to last known position if live GPS times out
        position = await Geolocator.getLastKnownPosition();
      }

      if (position == null) {
        return const LocationResult(
          status: LocationDetectionStatus.unavailable,
          message:
              'Unable to determine GPS coordinates right now. SOS continued without location.',
        );
      }

      final url = buildGoogleMapsUrl(position.latitude, position.longitude);
      return LocationResult(
        status: LocationDetectionStatus.available,
        latitude: position.latitude,
        longitude: position.longitude,
        mapsUrl: url,
        message: 'GPS location captured.',
      );
    } catch (e) {
      return LocationResult(
        status: LocationDetectionStatus.unavailable,
        message:
            'Location unavailable (${e.toString()}). SOS continued without location.',
      );
    }
  }

  /// Opens the device's native phone dialer with [phoneNumber].
  /// Does NOT claim that a call was placed or completed.
  Future<DialerResult> openPhoneDialer(String? phoneNumber) async {
    if (phoneNumber == null || !EmergencyContactModel.isValidPhone(phoneNumber)) {
      return const DialerResult(
        status: DialerStatus.invalidPhone,
        message: 'No valid primary contact phone number is available to dial.',
      );
    }

    final sanitized = EmergencyContactModel.sanitizeForDialer(phoneNumber);
    final uri = Uri(scheme: 'tel', path: sanitized);

    try {
      final supported = await canLaunchUrl(uri);
      if (!supported) {
        return const DialerResult(
          status: DialerStatus.unsupportedPlatform,
          message:
              'Native phone dialer is not supported on this device/browser.',
        );
      }

      final launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );

      if (launched) {
        return DialerResult(
          status: DialerStatus.dialerOpened,
          message:
              'Phone dialer opened for $phoneNumber. Please confirm and complete the call on your device.',
        );
      }

      return const DialerResult(
        status: DialerStatus.unsupportedPlatform,
        message: 'Could not open the phone dialer on this device.',
      );
    } catch (_) {
      return const DialerResult(
        status: DialerStatus.failed,
        message: 'Unable to launch phone dialer on this platform.',
      );
    }
  }

  /// Persists an SOS event to Supabase `sos_events` if that table exists.
  /// Returns the updated [SosEventModel] with `persistedToSupabase` set
  /// accurately so we never fail the SOS flow if the schema hasn't added `sos_events`.
  Future<SosEventModel> recordSosEvent(SosEventModel event) async {
    try {
      final inserted = await _client
          .from(_sosTableName)
          .upsert(event.toSupabaseMap())
          .select()
          .single();

      return event.copyWith(
        id: inserted['id']?.toString() ?? event.id,
        persistedToSupabase: true,
      );
    } catch (_) {
      // Table not present in existing schema or network offline:
      // Return event marked persistedToSupabase: false so UI informs user transparently.
      return event.copyWith(persistedToSupabase: false);
    }
  }

  /// Updates an existing SOS event status in Supabase if persisted.
  Future<SosEventModel> updateSosEventStatus(
    SosEventModel event,
    SosEventStatus newStatus,
  ) async {
    final updated = event.copyWith(
      status: newStatus,
      updatedAt: DateTime.now(),
    );

    if (!event.persistedToSupabase) {
      return updated;
    }

    try {
      await _client
          .from(_sosTableName)
          .update({
            'status': newStatus.name,
            'updated_at': updated.updatedAt!.toIso8601String(),
          })
          .eq('id', event.id)
          .eq('user_id', event.userId);
      return updated.copyWith(persistedToSupabase: true);
    } catch (_) {
      return updated;
    }
  }
}
