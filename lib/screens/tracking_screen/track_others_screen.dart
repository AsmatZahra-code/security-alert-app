import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart'; // Correct import path
import 'package:geolocator/geolocator.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/app_colors.dart';
import '../../widgets/custom_widgets/track_others_app_bar.dart';
import 'package:safestep/screens/home/home_screen.dart';

import 'custom_marker.dart';
import 'networking.dart';
import 'package:safestep/providers/auth_provider.dart';

class TrackOthersScreen extends ConsumerStatefulWidget {
  const TrackOthersScreen({
    super.key,
    required this.panickedPersonName,
    required this.panickedPersonProfilePic,
    required this.panickedPersonSafetyCode,
  });

  final String panickedPersonName;
  final String panickedPersonProfilePic;
  final String panickedPersonSafetyCode;

  @override
  ConsumerState<TrackOthersScreen> createState() =>
      _TrackOthersScreenState();
}

class _TrackOthersScreenState
    extends ConsumerState<TrackOthersScreen>
    with SingleTickerProviderStateMixin {
  final MapController _mapController = MapController();

  LatLng destination = const LatLng(23.775236, 90.389920);

  List<LatLng> polylineCoordinates = [];
  LatLng? currentLocationOfTheUser;
  bool loading = true;
  bool shownOnce = false;

  final CustomMarker customMarker = CustomMarker();
  StreamSubscription<Position>? _positionStreamSubscription;

  @override
  void initState() {
    super.initState();
    _initTracking();
  }

  @override
  void dispose() {
    _positionStreamSubscription?.cancel();
    super.dispose();
  }

  // ---------------- LOCATION ----------------

  Future<void> _initTracking() async {
    try {
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.deniedForever) {
        if (mounted) setState(() => loading = false);
        return;
      }

      Position position = await Geolocator.getCurrentPosition();
      if (mounted) {
        setState(() {
          currentLocationOfTheUser = LatLng(position.latitude, position.longitude);
          loading = false;
        });
        await _getRouteData();
      }

      _positionStreamSubscription = Geolocator.getPositionStream(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          distanceFilter: 10,
        ),
      ).listen((Position position) {
        if (!mounted) return;
        setState(() {
          currentLocationOfTheUser = LatLng(position.latitude, position.longitude);
        });
        _getRouteData();
      });
    } catch (e) {
      debugPrint("Location error: $e");
      if (mounted) setState(() => loading = false);
    }
  }

  // ---------------- ROUTE ----------------

  Future<void> _getRouteData() async {
    if (currentLocationOfTheUser == null) return;

    final alerts = ref.read(emergencyContactAlertsStreamProvider).value;
    final alert = alerts?.isNotEmpty == true ? alerts!.first : null;

    if (alert != null) {
      destination = LatLng(
        alert.alert.userLocationEnd.latitude,
        alert.alert.userLocationEnd.longitude,
      );
    }

    try {
      final network = NetworkHelper(
        startLat: currentLocationOfTheUser!.latitude,
        startLng: currentLocationOfTheUser!.longitude,
        endLat: destination.latitude,
        endLng: destination.longitude,
      );

      final data = await network.getData();

      if (data == null || data['features'] == null || data['features'].isEmpty) return;

      final coords = data['features'][0]['geometry']['coordinates'];

      if (mounted) {
        setState(() {
          polylineCoordinates = coords
              .map<LatLng>((p) => LatLng(p[1] as double, p[0] as double))
              .toList();
        });
      }
    } catch (e) {
      debugPrint("Route error: $e");
    }
  }

  // ---------------- CAMERA ----------------

  void _goToUserLocation() {
    if (currentLocationOfTheUser == null) return;
    _mapController.move(currentLocationOfTheUser!, 14);
  }

  // ---------------- BUILD ----------------

  @override
  Widget build(BuildContext context) {
    final userProfile = ref.watch(userStreamProvider).value;
    final unsafePlaces = ref.watch(unsafePlacesStreamProvider).value ?? [];

    return Scaffold(
      appBar: TrackOthersAppBar(
        panickedPersonName: widget.panickedPersonName,
        userEndLocation: GeoPoint(destination.latitude, destination.longitude),
        currentLocation: GeoPoint(
          currentLocationOfTheUser?.latitude ?? 0,
          currentLocationOfTheUser?.longitude ?? 0,
        ),
      ),

      body: loading
          ? const Center(child: CircularProgressIndicator())
          : Stack(
        children: [
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: currentLocationOfTheUser ?? destination,
              initialZoom: 14,
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.example.just',
              ),
              if (polylineCoordinates.isNotEmpty)
                PolylineLayer(
                  polylines: [
                    Polyline(
                      points: polylineCoordinates,
                      color: Colors.blue,
                      strokeWidth: 5,
                    ),
                  ],
                ),
              MarkerLayer(
                markers: [
                  // SOURCE MARKER (You)
                  if (currentLocationOfTheUser != null)
                    Marker(
                      point: currentLocationOfTheUser!,
                      width: 80,
                      height: 80,
                      child: customMarker.buildTeardropMarker(
                        imageUrl: userProfile?.profilePic ?? '',
                        color: const Color(0xFF6393F2),
                      ),
                    ),

                  // DESTINATION (Panicked Person)
                  Marker(
                    point: destination,
                    width: 80,
                    height: 80,
                    child: customMarker.buildTeardropMarker(
                      imageUrl: widget.panickedPersonProfilePic,
                      color: const Color(0xFFF4327B),
                    ),
                  ),

                  // DANGER PLACES
                  ...unsafePlaces.map((place) => Marker(
                    point: LatLng(place.location.latitude, place.location.longitude),
                    width: 40,
                    height: 40,
                    child: customMarker.buildDangerMarker(),
                  )),
                ],
              ),
            ],
          ),

          Positioned(
            top: 20,
            left: 20,
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.secondary,
                borderRadius: BorderRadius.circular(30),
                boxShadow: [BoxShadow(color: Colors.black26, blurRadius: 4)],
              ),
              child: Text(
                "Safe Code: ${widget.panickedPersonSafetyCode}",
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),

          Positioned(
            bottom: 30,
            right: 30,
            child: GestureDetector(
              onTap: _goToUserLocation,
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: const BoxDecoration(
                  color: AppColors.secondary,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.my_location,
                  color: Colors.white,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
