import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'package:geocoding/geocoding.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'package:safestep/screens/tracking_screen/track_others_screen.dart';
import '../../core/constants/app_colors.dart';
import 'package:safestep/data/models/alert_model.dart';

class TrackOthersBottomDrawer extends StatefulWidget {
  final String panickedPersonName;
  final String panickedPersonProfilePic;
  final String panickedPersonSafetyCode;
  final Alert panickedPersonAlertDetails;

  const TrackOthersBottomDrawer({
    super.key,
    required this.panickedPersonName,
    required this.panickedPersonProfilePic,
    required this.panickedPersonSafetyCode,
    required this.panickedPersonAlertDetails,
  });

  @override
  State<TrackOthersBottomDrawer> createState() =>
      _TrackCloseContactState();
}

class _TrackCloseContactState extends State<TrackOthersBottomDrawer> {
  double _currentChildSize = 0.18;

  String _userLocationStart = '';
  String _formattedTimestamp = '';

  @override
  void initState() {
    super.initState();
    _fetchDetails();
  }

  Future<void> _fetchDetails() async {
    _formattedTimestamp =
        _formatTimestamp(widget.panickedPersonAlertDetails.alertStart);

    _userLocationStart = await _convertGeoPointToString(
      widget.panickedPersonAlertDetails.userLocationStart,
    );

    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          TrackOthersScreen(
            panickedPersonName: widget.panickedPersonName,
            panickedPersonProfilePic: widget.panickedPersonProfilePic,
            panickedPersonSafetyCode: widget.panickedPersonSafetyCode,
          ),

          DraggableScrollableSheet(
            initialChildSize: 0.18,
            minChildSize: 0.18,
            maxChildSize: 0.44,
            expand: true,
            builder: (context, scrollController) {
              return NotificationListener<DraggableScrollableNotification>(
                onNotification: (notification) {
                  setState(() {
                    _currentChildSize = notification.extent;
                  });
                  return true;
                },
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(30),
                      topRight: Radius.circular(30),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.grey.withValues(alpha: 0.5),
                        blurRadius: 7,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: ListView(
                    controller: scrollController,
                    children: [
                      if (_currentChildSize <= 0.18)
                        _buildMinimizedUI()
                      else
                        _buildExpandedUI(),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  // ---------------- MINIMIZED UI ----------------

  Widget _buildMinimizedUI() {
    return Padding(
      padding: const EdgeInsets.only(
        right: 15,
        left: 8,
        bottom: 10,
      ),
      child: Column(
        children: [
          Container(
            height: 5,
            width: 45,
            decoration: BoxDecoration(
              color: Colors.grey[300],
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          const SizedBox(height: 10),

          Row(
            children: [
              CircleAvatar(
                radius: 30,
                backgroundImage: widget.panickedPersonProfilePic.isNotEmpty
                    ? NetworkImage(widget.panickedPersonProfilePic)
                    : const NetworkImage(
                  'https://firebasestorage.googleapis.com/.../default.png',
                ),
              ),
              const SizedBox(width: 10),

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.panickedPersonName,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      'has triggered panic alert!',
                      style: TextStyle(
                        color: Colors.grey[700],
                        fontSize: 10,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ---------------- EXPANDED UI ----------------

  Widget _buildExpandedUI() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ListTile(
            leading: CircleAvatar(
              radius: 33,
              backgroundImage: widget.panickedPersonProfilePic.isNotEmpty
                  ? NetworkImage(widget.panickedPersonProfilePic)
                  : const NetworkImage(
                'https://firebasestorage.googleapis.com/.../default.png',
              ),
            ),
            title: Text(
              widget.panickedPersonName,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 15,
              ),
            ),
            subtitle: Text(
              'Alert sent on $_formattedTimestamp from $_userLocationStart',
              style: const TextStyle(fontSize: 12),
            ),
          ),

          const SizedBox(height: 10),

          ElevatedButton.icon(
            onPressed: () {},
            icon: SvgPicture.asset(
              'assets/icons/view_image.svg',
              width: 30,
              height: 30,
            ),
            label: const Text('View captured images'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.white,
              side: BorderSide(color: AppColors.secondary),
            ),
          ),

          const SizedBox(height: 10),

          ElevatedButton(
            onPressed: () {},
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.secondary,
              minimumSize: const Size(double.infinity, 50),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                SvgPicture.asset(
                  'assets/icons/directions.svg',
                  width: 24,
                  height: 24,
                ),
                const SizedBox(width: 10),
                const Text(
                  'Get Directions',
                  style: TextStyle(color: Colors.white),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ---------------- HELPERS ----------------

  String _formatTimestamp(Timestamp timestamp) {
    return DateFormat('MMMM d, yyyy h:mm a').format(timestamp.toDate());
  }

  Future<String> _convertGeoPointToString(GeoPoint geoPoint) async {
    final placemarks = await placemarkFromCoordinates(
      geoPoint.latitude,
      geoPoint.longitude,
    );

    if (placemarks.isEmpty) return "Unknown location";

    final place = placemarks.first;
    return '${place.name ?? ""}, ${place.locality ?? ""}';
  }
}