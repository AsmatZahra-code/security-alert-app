import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:async';
import '../../data/models/alert_with_contact_model.dart';
import '../../core/logger.dart';
import '../../data/models/alert_model.dart';
import '../../data/models/emergency_contact_model.dart';
import '../../data/models/track_me_alert_model.dart';
import '../../data/models/user_model.dart';
import '../../data/models/unsafe_place_model.dart';

final FirebaseFirestore firestore = FirebaseFirestore.instance;

/* -------------------------------
   1. Phone Number Storage
--------------------------------*/
// Changed to StateProvider to allow immediate updates upon login/logout
final phoneNumberProvider = StateProvider<String?>((ref) {
  // Try to load the initial value from SharedPreferences
  _initializePhone(ref);
  return null;
});

// Helper function to load initial phone number
Future<void> _initializePhone(Ref ref) async {
  final prefs = await SharedPreferences.getInstance();
  final phone = prefs.getString('phoneNumber');
  if (phone != null) {
    ref.read(phoneNumberProvider.notifier).state = phone;
  }
}

/* -------------------------------
   2. Unsafe Places Stream
--------------------------------*/
final unsafePlacesStreamProvider = StreamProvider<List<UnsafePlace>>((ref) {
  return firestore
      .collection('unsafe_places')
      .doc('unsafe_places')
      .snapshots()
      .map((snapshot) {
    if (!snapshot.exists) return [];
    final data = snapshot.data();
    if (data == null) return [];
    final list = data['place'] as List<dynamic>? ?? [];
    return list.map((e) => UnsafePlace.fromFirestore(e)).toList();
  });
});

/* -------------------------------
   3. Main User Data Stream (UNIFIED)
--------------------------------*/
final userStreamProvider = StreamProvider<User?>((ref) async* {
  // Now watching the StateProvider directly
  final phone = ref.watch(phoneNumberProvider);

  if (phone == null) {
    logger.w("Phone number in providers is null");
    yield null;
    return;
  }

  logger.d("Phone number in providers is $phone");
  final userDocRef = firestore.collection('users').doc(phone);

  await for (final snapshot in userDocRef.snapshots()) {
    if (!snapshot.exists) {
      yield User.empty();
      continue;
    }

    try {
      final data = snapshot.data();
      if (data == null) {
        yield User.empty();
        continue;
      }

      // Fetch emergency contacts
      final emergencyContactsRaw = data['emergency_contacts'] as List<dynamic>? ?? [];
      final emergencyContacts = emergencyContactsRaw
          .whereType<Map<String, dynamic>>()
          .map((e) => EmergencyContact.fromFirestore(e))
          .toList();

      // Fetch unsafe places
      final unsafePlaces = await fetchUnsafePlaces();

      // Fetch user's alerts from sub-collection
      final myAlerts = await fetchUserAlerts(phone);

      // Fetch emergency contact alerts
      List<String> emergencyContactOf = [];
      if (data.containsKey('emergency_contact_of')) {
        final contactOfData = data['emergency_contact_of'];
        if (contactOfData is List) {
          emergencyContactOf = List<String>.from(contactOfData);
        } else if (contactOfData is String) {
          emergencyContactOf = [contactOfData];
        }
      }

      final myEmergencyContactAlerts = await fetchEmergencyContactAlerts(emergencyContactOf);

      yield User(
        name: data['name'] ?? '',
        pwd: data['pwd'] ?? '',
        profilePic: data['profilePicUrl'] ?? 'assets/placeholders/default_profile_pic.png',
        email: data['email'] ?? '',
        dob: data['DOB'] ?? '',
        emergencyContacts: emergencyContacts,
        myAlerts: myAlerts,
        myEmergencyContactAlerts: myEmergencyContactAlerts,
        unsafePlaces: unsafePlaces,
        documentRef: userDocRef,
        emergencyContactOf: emergencyContactOf,
      );
    } catch (e) {
      logger.e("User data sync error: $e");
      yield User.empty();
    }
  }
});

/* -------------------------------
   4. Active TrackMe Alerts
--------------------------------*/
final myTrackMeAlertsActiveProvider = StreamProvider<TrackMeAlert>((ref) async* {
  final phone = ref.watch(phoneNumberProvider);

  if (phone == null) {
    yield TrackMeAlert.empty();
    return;
  }

  final stream = firestore
      .collection('users')
      .doc(phone)
      .collection('alerts')
      .where('isActive', isEqualTo: true)
      .where('type', isEqualTo: 'trackMe')
      .snapshots();

  await for (final snapshot in stream) {
    if (snapshot.docs.isNotEmpty) {
      final doc = snapshot.docs.first;
      logger.d("Found active alerts: ${snapshot.docs.length}");
      yield TrackMeAlert.fromFirestore(doc.data(), doc.id);
    } else {
      yield TrackMeAlert.empty();
    }
  }
});

/* -------------------------------
   5. Emergency Contact Alerts Stream
--------------------------------*/
final emergencyContactAlertsStreamProvider = StreamProvider<List<AlertWithContact>>((ref) async* {
  final userAsyncValue = ref.watch(userStreamProvider);

  if (userAsyncValue.value == null) {
    yield [];
    return;
  }

  final List<String> emergencyContactOf = userAsyncValue.value?.emergencyContactOf ?? [];

  if (emergencyContactOf.isEmpty) {
    yield [];
    return;
  }

  final streams = emergencyContactOf.map((contactNumber) {
    return firestore
        .collection('users')
        .doc(contactNumber)
        .collection('alerts')
        .where('isActive', isEqualTo: true)
        .snapshots()
        .asyncMap((snapshot) async {
      logger.d('Fetched alerts for $contactNumber: ${snapshot.docs.length}');
      final alerts = snapshot.docs.map((doc) {
        final alertData = doc.data();
        return Alert.fromFirestore(alertData, doc.id);
      }).toList();

      // Fetch contact details
      final contactDoc = await firestore
          .collection('users')
          .doc(contactNumber)
          .get();
      final contactData = contactDoc.data();
      final contactName = contactData?['name'] ?? 'Unknown';
      final contactProfilePic = contactData?['profilePicUrl'] ?? 'assets/placeholders/default_profile_pic.png';

      logger.d('Contact details: $contactName');

      // Combine alerts with contact details
      return alerts.map((alert) => AlertWithContact(
        alert: alert,
        contactName: contactName,
        contactProfilePic: contactProfilePic,
      )).toList();
    });
  }).toList();

  yield* CombineLatestStream.list<List<AlertWithContact>>(streams).map((listOfAlertsLists) {
    logger.d('Combined alerts list length: ${listOfAlertsLists.length}');
    return listOfAlertsLists.expand((alerts) => alerts).toList();
  });
});

/* -------------------------------
   6. Helper Functions
--------------------------------*/
// Fetch unsafe places data
Future<List<UnsafePlace>> fetchUnsafePlaces() async {
  try {
    final snapshot = await firestore
        .collection('unsafe_places')
        .doc('unsafe_places')
        .get();

    if (snapshot.exists) {
      final data = snapshot.data();
      if (data == null) return [];
      final placesList = data['place'] as List<dynamic>? ?? [];
      return placesList.map((place) => UnsafePlace.fromFirestore(place)).toList();
    } else {
      logger.w('No unsafe places document found.');
      return [];
    }
  } catch (e) {
    logger.e('Error fetching unsafe places: $e');
    return [];
  }
}

// Fetch user alerts function
Future<List<Alert>> fetchUserAlerts(String phoneNumber) async {
  try {
    final alertsCollection = firestore
        .collection('users')
        .doc(phoneNumber)
        .collection('alerts');

    // Check if the collection exists
    final collectionSnapshot = await alertsCollection.limit(1).get();

    if (collectionSnapshot.docs.isEmpty) {
      logger.d('No alerts collection found for user $phoneNumber.');
      return [];
    }

    final alertsSnapshot = await alertsCollection.get();
    final alertsList = alertsSnapshot.docs.map((doc) {
      final alertData = doc.data();
      if (alertData == null) {
        logger.w('No data found in alert document ${doc.id}');
        return null;
      }
      return Alert.fromFirestore(alertData, doc.id);
    }).whereType<Alert>().toList();

    return alertsList;
  } catch (e) {
    logger.e('Error fetching user alerts: $e');
    return [];
  }
}

// Fetch emergency contact alerts
Future<List<Alert>> fetchEmergencyContactAlerts(List<String> emergencyContactOf) async {
  List<Alert> emergencyContactAlerts = [];
  for (String contactNumber in emergencyContactOf) {
    try {
      final contactAlertsSnapshot = await firestore
          .collection('users')
          .doc(contactNumber)
          .collection('alerts')
          .get();

      if (contactAlertsSnapshot.docs.isEmpty) {
        logger.d('No alerts found for emergency contact $contactNumber.');
      }
      emergencyContactAlerts.addAll(
        contactAlertsSnapshot.docs.map((doc) {
          final alertData = doc.data();
          if (alertData == null) {
            logger.w('No data found in alert document ${doc.id}');
            return null;
          }
          return Alert.fromFirestore(alertData, doc.id);
        }).whereType<Alert>().toList(),
      );
    } catch (e) {
      logger.e('Error fetching alerts for contact $contactNumber: $e');
    }
  }
  return emergencyContactAlerts;
}

/* -------------------------------
   7. UI State Management Providers
--------------------------------*/
final selectedContactsProvider = StateProvider<List<int>>((ref) => []);
final searchQueryProvider = StateProvider<String>((ref) => '');
final selectedOptionProvider = StateProvider<int>((ref) => 1);

// Provider for emergency contacts
final emergencyContactsProvider = Provider<List<EmergencyContact>>((ref) {
  final userAsyncValue = ref.watch(userStreamProvider);

  return userAsyncValue.when(
    data: (user) => user?.emergencyContacts ?? [],
    loading: () => [],
    error: (error, stack) {
      logger.e('Error fetching emergency contacts: $error');
      return [];
    },
  );
});


/* -------------------------------
   9. CombineLatestStream Helper
--------------------------------*/
class CombineLatestStream<T> {
  static Stream<List<T>> list<T>(List<Stream<T>> streams) {
    if (streams.isEmpty) {
      return Stream.value([]);
    }

    final controller = StreamController<List<T>>();
    final List<T?> latestValues = List<T?>.filled(streams.length, null);
    final List<bool> isCompleted = List<bool>.filled(streams.length, false);
    int completedCount = 0;

    for (int i = 0; i < streams.length; i++) {
      final index = i;
      streams[i].listen(
            (value) {
          latestValues[index] = value;
          // Check if all streams have at least one value
          if (latestValues.every((v) => v != null) && !controller.isClosed) {
            controller.add(latestValues.map((v) => v!).toList());
          }
        },
        onError: (error) {
          if (!controller.isClosed) {
            controller.addError(error);
          }
        },
        onDone: () {
          if (!isCompleted[index]) {
            isCompleted[index] = true;
            completedCount++;

            // Only close when all streams are done
            if (completedCount == streams.length && !controller.isClosed) {
              controller.close();
            }
          }
        },
      );
    }

    return controller.stream;
  }
}
