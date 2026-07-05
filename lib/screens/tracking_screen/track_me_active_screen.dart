import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:geolocator/geolocator.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:safestep/data/models/track_me_alert_model.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/custom_widgets/track_me_countdown_widget.dart';
import '../../widgets/navigations/bottom_navbar.dart';
import 'package:safestep/screens/home/home_screen.dart';
import 'custom_marker.dart';

class TrackMeActiveScreen extends ConsumerStatefulWidget {
  final TrackMeAlert alert;

  const TrackMeActiveScreen({Key? key, required this.alert}) : super(key: key);

  @override
  _TrackMeActiveScreenState createState() => _TrackMeActiveScreenState();
}

class _TrackMeActiveScreenState extends ConsumerState<TrackMeActiveScreen> {
  final MapController _mapController = MapController();
  LatLng? _currentLocation;
  late LatLng _startLocation;
  StreamSubscription<Position>? _locationSubscription;
  final CustomMarker _customMarker = CustomMarker();

  @override
  void initState() {
    super.initState();
    _startLocation = LatLng(
      widget.alert.userLocationStart.latitude,
      widget.alert.userLocationStart.longitude,
    );
    _initializeLocationListener();
  }

  void _initializeLocationListener() {
    const locationSettings = LocationSettings(
      accuracy: LocationAccuracy.high,
      distanceFilter: 10,
    );

    _locationSubscription = Geolocator.getPositionStream(locationSettings: locationSettings)
        .listen((Position position) {
      if (!mounted) return;
      
      final newPos = LatLng(position.latitude, position.longitude);
      setState(() {
        _currentLocation = newPos;
      });

      _mapController.move(newPos, 15.0);
      _updateLocationInFirestore(position);
    });
  }

  Future<void> _updateLocationInFirestore(Position position) async {
    final SharedPreferences pref = await SharedPreferences.getInstance();
    final String? phoneNumber = pref.getString("phoneNumber");

    if (phoneNumber != null) {
      try {
        await FirebaseFirestore.instance
            .collection("users")
            .doc(phoneNumber)
            .collection('alerts')
            .doc(widget.alert.alertId)
            .update({
          'user_locations.user_location_end': GeoPoint(position.latitude, position.longitude),
          'alert_duration.alert_end': Timestamp.now()
        });
      } catch (e) {
        debugPrint('Firestore Update Error: $e');
      }
    }
  }

  void _navigateToHome() {
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (context) => const HomeScreen()),
      (route) => false,
    );
  }

  @override
  void dispose() {
    _locationSubscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(userStreamProvider).value;

    return Scaffold(
      body: SafeArea(
        child: Stack(
          children: [
            FlutterMap(
              mapController: _mapController,
              options: MapOptions(
                initialCenter: _currentLocation ?? _startLocation,
                initialZoom: 15,
              ),
              children: [
                TileLayer(
                  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'com.example.just',
                ),
                MarkerLayer(
                  markers: [
                    // Start Location
                    Marker(
                      point: _startLocation,
                      width: 40,
                      height: 40,
                      child: const Icon(Icons.flag, color: Colors.green, size: 40),
                    ),
                    // Current Location
                    if (_currentLocation != null && user != null)
                      Marker(
                        point: _currentLocation!,
                        width: 80,
                        height: 80,
                        child: _customMarker.buildTeardropMarker(
                          imageUrl: user.profilePic,
                          color: Colors.blue,
                        ),
                      ),
                  ],
                ),
              ],
            ),
            Positioned(
              top: 10,
              right: 10,
              left: 10,
              child: TrackMeCountdownWidget(
                alertedContacts: widget.alert.alertedContacts,
                alertLimit: widget.alert.trackMeLimit,
                alertId: widget.alert.alertId,
                onConfirm: _navigateToHome,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
