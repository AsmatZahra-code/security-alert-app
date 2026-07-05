import 'package:cloud_firestore/cloud_firestore.dart';

class Alert {
  final String alertId;
  final String alertType;
  final String safetyCode;
  final bool isActive;
  final Timestamp alertStart;
  final Timestamp alertEnd;
  final Report report;
  final GeoPoint userLocationStart;
  final GeoPoint userLocationEnd;

  Alert({
    required this.alertId,
    required this.alertType,
    required this.safetyCode,
    required this.isActive,
    required this.alertStart,
    required this.alertEnd,
    required this.report,
    required this.userLocationStart,
    required this.userLocationEnd,
  });

  factory Alert.empty() {
    return Alert(
      alertId: '',
      alertType: '',
      safetyCode: '',
      isActive: false,
      alertStart: Timestamp.now(),
      alertEnd: Timestamp.now(),
      report: Report.empty(),
      userLocationStart: const GeoPoint(0, 0),
      userLocationEnd: const GeoPoint(0, 0),
    );
  }

  factory Alert.fromFirestore(Map<String, dynamic> data, String id) {
    // Safety check for nested Map objects
    final duration = data['alert_duration'] as Map<String, dynamic>? ?? {};
    final locations = data['user_locations'] as Map<String, dynamic>? ?? {};

    return Alert(
      alertId: id,
      alertType: data['type'] ?? '',
      safetyCode: data['safety_code'] ?? '',
      isActive: data['isActive'] ?? false,

      // Pulling from nested 'alert_duration' safely
      alertStart: duration['alert_start'] as Timestamp? ?? Timestamp.now(),
      alertEnd: duration['alert_end'] as Timestamp? ?? Timestamp.now(),

      report: Report.fromFirestore(data['report'] as Map<String, dynamic>? ?? {}),

      // Pulling from nested 'user_locations' safely
      userLocationStart: locations['user_location_start'] as GeoPoint? ?? const GeoPoint(0, 0),
      userLocationEnd: locations['user_location_end'] as GeoPoint? ?? const GeoPoint(0, 0),
    );
  }
}

class Report {
  final String reportDescription;
  final String reportType;
  final GeoPoint? reportGeopoint;

  Report({
    required this.reportDescription,
    required this.reportType,
    this.reportGeopoint,
  });

  factory Report.fromFirestore(Map<String, dynamic> data) {
    return Report(
      reportDescription: data['report_description'] ?? '',
      reportType: data['report_type'] ?? '',
      // Ensure the cast is safe
      reportGeopoint: data['report_geopoint'] as GeoPoint?,
    );
  }

  factory Report.empty() {
    return Report(
      reportDescription: '',
      reportType: '',
      reportGeopoint: const GeoPoint(0, 0),
    );
  }
}