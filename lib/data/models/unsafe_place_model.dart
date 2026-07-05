import 'package:cloud_firestore/cloud_firestore.dart';

class UnsafePlace {
  final String type;
  final String description;
  final GeoPoint location;

  UnsafePlace({
    required this.type,
    required this.description,
    required this.location,
  });

  factory UnsafePlace.fromFirestore(Map<String, dynamic> data) {
    return UnsafePlace(
      // Safely handle strings to avoid null errors
      type: data['type']?.toString() ?? '',
      description: data['description']?.toString() ?? '',

      // Safely handle the GeoPoint. If missing, it defaults to (0,0)
      location: data['geopoint'] as GeoPoint? ?? const GeoPoint(0, 0),
    );
  }
}