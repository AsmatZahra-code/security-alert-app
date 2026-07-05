import 'package:cloud_firestore/cloud_firestore.dart';
import 'emergency_contact_model.dart';

class TrackMeAlert {
  final String alertId;
  final String alertType;
  final bool isActive;
  final String trackMeLimit;
  final Timestamp alertStart;
  final Timestamp alertEnd;
  final List<EmergencyContact> alertedContacts;
  final GeoPoint userLocationStart;
  final GeoPoint userLocationEnd;

  TrackMeAlert({
    required this.alertId,
    required this.alertType,
    required this.isActive,
    required this.trackMeLimit,
    required this.alertStart,
    required this.alertEnd,
    required this.userLocationStart,
    required this.userLocationEnd,
    required this.alertedContacts,
  });

  // Factory constructor to create an empty alert for safe Riverpod initialization
  factory TrackMeAlert.empty() {
    return TrackMeAlert(
      alertId: '',
      alertType: '',
      isActive: false,
      trackMeLimit: "1",
      alertStart: Timestamp.now(),
      alertEnd: Timestamp.now(),
      alertedContacts: [],
      userLocationStart: const GeoPoint(0, 0),
      userLocationEnd: const GeoPoint(0, 0),
    );
  }

  factory TrackMeAlert.fromFirestore(Map<String, dynamic> data, String id) {
    // 1. Safely handle nested Map objects to prevent null-pointer errors
    final duration = data['alert_duration'] as Map<String, dynamic>? ?? {};
    final locations = data['user_locations'] as Map<String, dynamic>? ?? {};

    return TrackMeAlert(
      alertId: id,
      alertType: data['type'] ?? '',
      isActive: data['isActive'] ?? false,
      trackMeLimit: data['track_me_limit'] ?? "1",

      // 2. Parse contacts list safely
      alertedContacts: (data['alerted_contacts'] as List<dynamic>?)
          ?.map((contactData) => EmergencyContact.fromFirestore(contactData as Map<String, dynamic>))
          .toList() ?? [],

      // 3. Pulling from nested 'alert_duration'
      alertStart: duration['alert_start'] as Timestamp? ?? Timestamp.now(),
      alertEnd: duration['alert_end'] as Timestamp? ?? Timestamp.now(),

      // 4. Pulling from nested 'user_locations' safely
      userLocationStart: locations['user_location_start'] as GeoPoint? ?? const GeoPoint(0, 0),
      userLocationEnd: locations['user_location_end'] as GeoPoint? ?? const GeoPoint(0, 0),
    );
  }
}