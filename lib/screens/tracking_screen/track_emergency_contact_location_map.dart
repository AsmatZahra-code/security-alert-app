import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'package:safestep/data/models/alert_model.dart';
import 'package:safestep/data/models/alert_with_contact_model.dart';
import 'package:safestep/providers/auth_provider.dart';
import 'custom_marker.dart';

class TrackEmergencyContactLocationMap extends ConsumerStatefulWidget {
  final String panickedPersonName;
  final Alert panickedPersonAlertDetails;
  final String panickedPersonProfilePic;

  const TrackEmergencyContactLocationMap({
    super.key,
    required this.panickedPersonName,
    required this.panickedPersonAlertDetails,
    required this.panickedPersonProfilePic,
  });

  @override
  ConsumerState<TrackEmergencyContactLocationMap> createState() =>
      _TrackEmergencyContactLocationMapState();
}

class _TrackEmergencyContactLocationMapState
    extends ConsumerState<TrackEmergencyContactLocationMap> {
  final MapController _mapController = MapController();
  LatLng? _startLocation;
  LatLng? _currentLocation;
  final CustomMarker _customMarker = CustomMarker();

  @override
  void initState() {
    super.initState();
    _initializeLocations();
  }

  void _initializeLocations() {
    final startGeo = widget.panickedPersonAlertDetails.userLocationStart;
    final endGeo = widget.panickedPersonAlertDetails.userLocationEnd;

    if (startGeo != null && endGeo != null) {
      setState(() {
        _startLocation = LatLng(startGeo.latitude, startGeo.longitude);
        _currentLocation = LatLng(endGeo.latitude, endGeo.longitude);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    // Listen for live updates from Firestore
    ref.listen<AsyncValue<List<AlertWithContact>>>(
      emergencyContactAlertsStreamProvider,
      (previous, next) {
        next.whenData((alerts) {
          try {
            final alertWithContact = alerts.firstWhere(
              (a) => a.alert.alertId == widget.panickedPersonAlertDetails.alertId,
            );
            
            final endGeo = alertWithContact.alert.userLocationEnd;
            if (endGeo != null && mounted) {
              final newPos = LatLng(endGeo.latitude, endGeo.longitude);
              setState(() {
                _currentLocation = newPos;
              });
              _mapController.move(newPos, 15.0);
            }
          } catch (_) {}
        });
      },
    );

    return Scaffold(
      appBar: AppBar(
        title: Text('${widget.panickedPersonName} - Tracker'),
        centerTitle: true,
      ),
      body: (_startLocation == null || _currentLocation == null)
          ? const Center(child: CircularProgressIndicator())
          : Stack(
              children: [
                FlutterMap(
                  mapController: _mapController,
                  options: MapOptions(
                    initialCenter: _currentLocation!,
                    initialZoom: 15,
                  ),
                  children: [
                    TileLayer(
                      urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                      userAgentPackageName: 'com.example.just',
                    ),
                    PolylineLayer(
                      polylines: [
                        Polyline(
                          points: [_startLocation!, _currentLocation!],
                          color: Colors.blue,
                          strokeWidth: 4,
                        ),
                      ],
                    ),
                    MarkerLayer(
                      markers: [
                        // Start Marker
                        Marker(
                          point: _startLocation!,
                          width: 40,
                          height: 40,
                          child: const Icon(Icons.flag, color: Colors.green, size: 40),
                        ),
                        // Live User Marker
                        Marker(
                          point: _currentLocation!,
                          width: 80,
                          height: 80,
                          child: _customMarker.buildTeardropMarker(
                            imageUrl: widget.panickedPersonProfilePic,
                            color: Colors.blue,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                Positioned(
                  top: 10,
                  left: 10,
                  right: 10,
                  child: _buildAlertInfo(),
                ),
              ],
            ),
    );
  }

  Widget _buildAlertInfo() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 6)],
      ),
      child: Row(
        children: [
          CircleAvatar(
            backgroundImage: widget.panickedPersonProfilePic.startsWith('http')
                ? NetworkImage(widget.panickedPersonProfilePic)
                : const AssetImage('assets/placeholders/profile.png') as ImageProvider,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(widget.panickedPersonName, style: const TextStyle(fontWeight: FontWeight.bold)),
                const Text("Live location tracking active", style: TextStyle(fontSize: 12, color: Colors.grey)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
