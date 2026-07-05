
import 'package:cloud_firestore/cloud_firestore.dart';
import 'alert_model.dart';
import 'emergency_contact_model.dart';
import 'unsafe_place_model.dart';

class User {
  final String name;
  final String pwd;
  final String profilePic;
  final String email;
  final String dob;
  final List<EmergencyContact> emergencyContacts;
  final List<Alert>? myAlerts;
  final List<UnsafePlace>? unsafePlaces;
  final List<String>? emergencyContactOf;
  final List<Alert>? myEmergencyContactAlerts;
  final DocumentReference documentRef;

  User({
    required this.name,
    required this.pwd,
    required this.profilePic,
    required this.email,
    required this.dob,
    this.emergencyContacts = const [],
    this.myAlerts = const [],
    this.myEmergencyContactAlerts = const [],
    this.unsafePlaces = const [],
    this.emergencyContactOf = const [],
    required this.documentRef,
  });

  // Factory constructor for an empty user (Safe for initial Riverpod state)
  factory User.empty() {
    return User(
      name: 'User',
      pwd: '',
      // FIXED: Use a local asset instead of the old project URL
      profilePic: 'assets/placeholders/default_profile_pic.png',
      email: '',
      dob: '',
      documentRef: FirebaseFirestore.instance.collection('users').doc('empty'),
    );
  }

  factory User.fromFirestore(Map<String, dynamic> data, DocumentReference docRef) {
    return User(
      name: data['name'] ?? 'User',
      pwd: data['pwd'] ?? '',
      profilePic: data['profilePicUrl'] ?? 'assets/placeholders/default_profile_pic.png',
      email: data['email'] ?? '',
      dob: data['DOB'] ?? '',

      // Safe mapping for Emergency Contacts
      emergencyContacts: (data['emergency_contacts'] as List<dynamic>? ?? [])
          .map((contact) => EmergencyContact.fromFirestore(contact as Map<String, dynamic>))
          .toList(),

      // Note: myAlerts is usually fetched as a separate collection in auth_provider.dart
      myAlerts: [],

      // Safe mapping for Unsafe Places
      unsafePlaces: (data['unsafe_places'] as List<dynamic>? ?? [])
          .map((place) => UnsafePlace.fromFirestore(place as Map<String, dynamic>))
          .toList(),

      // Safe mapping for list of strings (phone numbers)
      emergencyContactOf: (data['emergency_contact_of'] as List<dynamic>? ?? [])
          .map((contactNumber) => contactNumber.toString())
          .toList(),

      documentRef: docRef,
      myEmergencyContactAlerts: [],
    );
  }
}