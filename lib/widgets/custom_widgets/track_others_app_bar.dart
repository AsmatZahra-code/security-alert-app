import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:geocoding/geocoding.dart';
import 'package:latlong2/latlong.dart'; // Corrected import for OpenStreetMap coordination
import 'package:safestep/core/constants/app_colors.dart';

class TrackOthersAppBar extends StatefulWidget implements PreferredSizeWidget {
  final String panickedPersonName;
  final GeoPoint userEndLocation;
  final GeoPoint? currentLocation;

  const TrackOthersAppBar({
    super.key,
    required this.panickedPersonName,
    required this.userEndLocation,
    this.currentLocation,
  });

  @override
  _TrackOthersAppBarState createState() => _TrackOthersAppBarState();

  @override
  Size get preferredSize => const Size.fromHeight(150);
}

class _TrackOthersAppBarState extends State<TrackOthersAppBar> {
  String address = "Loading...";

  @override
  void initState() {
    super.initState();
    _getAddress();
  }

  Future<void> _getAddress() async {
    try {
      List<Placemark> placemarks = await placemarkFromCoordinates(
        widget.userEndLocation.latitude,
        widget.userEndLocation.longitude,
      );

      if (placemarks.isNotEmpty) {
        Placemark placemark = placemarks[0];
        List<String> addressComponents = [];
        if (placemark.thoroughfare?.isNotEmpty == true) addressComponents.add(placemark.thoroughfare!);
        if (placemark.subLocality?.isNotEmpty == true) addressComponents.add(placemark.subLocality!);
        if (placemark.locality?.isNotEmpty == true) addressComponents.add(placemark.locality!);
        
        if (mounted) {
          setState(() {
            address = addressComponents.isEmpty ? "No address found" : addressComponents.join(', ');
          });
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() { address = "Address unavailable"; });
      }
      debugPrint("Geocoding Error: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    final LatLng userEndLatLng = LatLng(widget.userEndLocation.latitude, widget.userEndLocation.longitude);
    final LatLng currentLatLng = LatLng(widget.currentLocation?.latitude ?? 0, widget.currentLocation?.longitude ?? 0);
    
    // Distance calculation using latlong2
    final distanceInKm = const Distance().as(LengthUnit.Kilometer, currentLatLng, userEndLatLng);
    final distanceText = distanceInKm < 1 
        ? "${(distanceInKm * 1000).toInt()} meters" 
        : "${distanceInKm.toStringAsFixed(2)} km";

    return AppBar(
      elevation: 0,
      backgroundColor: Colors.transparent,
      flexibleSpace: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.1),
              blurRadius: 10,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        padding: const EdgeInsets.only(top: 10.0, left: 16.0, right: 16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 60),
            Text(
              "${widget.panickedPersonName}’s Current Location",
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                const Icon(Icons.my_location_rounded, color: AppColors.secondary, size: 18),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    "$address ($distanceText away)",
                    style: TextStyle(color: Colors.black.withOpacity(0.7), fontSize: 12),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                const Icon(Icons.access_time, color: AppColors.secondary, size: 18),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    "Live tracking active",
                    style: TextStyle(color: Colors.black.withOpacity(0.7), fontSize: 12),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
