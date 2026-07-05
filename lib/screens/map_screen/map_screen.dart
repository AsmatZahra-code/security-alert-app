import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../providers/auth_provider.dart';
import '../../data/models/track_me_alert_model.dart';
import '../tracking_screen/track_me_active_screen.dart';
import '../tracking_screen/custom_marker.dart';

class MapScreen extends ConsumerStatefulWidget {
  const MapScreen({super.key});

  @override
  ConsumerState<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends ConsumerState<MapScreen> {
  final MapController _mapController = MapController();
  LatLng? _currentPosition;
  bool _isLoading = true;
  bool _isStartingTracking = false;
  final CustomMarker _customMarker = CustomMarker();

  @override
  void initState() {
    super.initState();
    _checkPermissionsAndGetLocation();
  }

  Future<void> _checkPermissionsAndGetLocation() async {
    try {
      bool serviceEnabled;
      LocationPermission permission;

      serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        if (mounted) setState(() => _isLoading = false);
        return;
      }

      permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          if (mounted) setState(() => _isLoading = false);
          return;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        if (mounted) setState(() => _isLoading = false);
        return;
      }

      final position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high
      );
      
      if (mounted) {
        setState(() {
          _currentPosition = LatLng(position.latitude, position.longitude);
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint("Error getting location: $e");
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _startTrackMe() async {
    final user = ref.read(userStreamProvider).value;
    if (user == null) {
       _showError('User session error. Please log in again.');
       return;
    }
    
    if (_currentPosition == null) {
       _showError('Waiting for GPS location...');
       return;
    }

    if (user.emergencyContacts.isEmpty) {
      _showError('Please add emergency contacts first!');
      return;
    }

    setState(() => _isStartingTracking = true);

    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      final String? phone = prefs.getString('phoneNumber');
      
      if (phone == null) throw Exception("User not authenticated locally");

      // 1. Deactivate any existing active alerts first to ensure clean state
      final existingAlerts = await FirebaseFirestore.instance
          .collection('users')
          .doc(phone)
          .collection('alerts')
          .where('isActive', isEqualTo: true)
          .get();
      
      final batch = FirebaseFirestore.instance.batch();
      for (var doc in existingAlerts.docs) {
        batch.update(doc.reference, {'isActive': false});
      }
      await batch.commit();

      // 2. Create new alert
      final alertId = FirebaseFirestore.instance.collection('users').doc(phone).collection('alerts').doc().id;

      final alertData = {
        'isActive': true,
        'type': 'trackMe',
        'track_me_limit': '60',
        'alerted_contacts': user.emergencyContacts.map((c) => c.toFirestore()).toList(),
        'alert_duration': {
          'alert_start': Timestamp.now(),
          'alert_end': Timestamp.now(),
        },
        'user_locations': {
          'user_location_start': GeoPoint(_currentPosition!.latitude, _currentPosition!.longitude),
          'user_location_end': GeoPoint(_currentPosition!.latitude, _currentPosition!.longitude),
        },
      };

      await FirebaseFirestore.instance
          .collection('users')
          .doc(phone)
          .collection('alerts')
          .doc(alertId)
          .set(alertData);

      // 3. Navigate directly to the tracking screen
      if (mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) => TrackMeActiveScreen(
              alert: TrackMeAlert.fromFirestore(alertData, alertId),
            ),
          ),
        );
      }
    } catch (e) {
      debugPrint("TrackMe Start Error: $e");
      if (mounted) {
        _showError('Failed to start tracking: Check your connection.');
      }
    } finally {
      if (mounted) setState(() => _isStartingTracking = false);
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.red),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final unsafePlaces = ref.watch(unsafePlacesStreamProvider).value ?? [];
    final user = ref.watch(userStreamProvider).value;

    return Scaffold(
      body: Stack(
        children: [
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: _currentPosition ?? const LatLng(23.685, 90.3563),
              initialZoom: 15,
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.example.just',
              ),
              MarkerLayer(
                markers: [
                  ...unsafePlaces.map((place) => Marker(
                    point: LatLng(place.location.latitude, place.location.longitude),
                    width: 40,
                    height: 40,
                    child: _customMarker.buildDangerMarker(),
                  )),
                  if (_currentPosition != null && user != null)
                    Marker(
                      point: _currentPosition!,
                      width: 80,
                      height: 80,
                      child: _customMarker.buildTeardropMarker(
                        imageUrl: user.profilePic,
                        color: const Color(0xFF6393F2),
                      ),
                    ),
                ],
              ),
            ],
          ),

          Positioned(
            bottom: 30,
            left: 20,
            right: 20,
            child: ElevatedButton(
              onPressed: _isStartingTracking ? null : _startTrackMe,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFD20451),
                padding: const EdgeInsets.symmetric(vertical: 15),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                elevation: 8,
              ),
              child: _isStartingTracking
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                    )
                  : const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.security, color: Colors.white),
                        SizedBox(width: 10),
                        Text(
                          'START TRACK ME',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1.2,
                          ),
                        ),
                      ],
                    ),
            ),
          ),

          Positioned(
            top: 20,
            right: 20,
            child: FloatingActionButton(
              mini: true,
              backgroundColor: Colors.white,
              onPressed: () {
                if (_currentPosition != null) {
                  _mapController.move(_currentPosition!, 15.0);
                }
              },
              child: const Icon(Icons.my_location, color: Colors.black54),
            ),
          ),
        ],
      ),
    );
  }
}
