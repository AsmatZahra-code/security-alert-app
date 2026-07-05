import 'dart:async';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:safestep/data/models/emergency_contact_model.dart';
import 'package:safestep/screens/home/home_screen.dart';
import 'package:latlong2/latlong.dart'; // Use free LatLng from latlong2

class TrackMeCountdownWidget extends StatefulWidget {
  final List<EmergencyContact> alertedContacts;
  final String alertLimit;
  final String alertId;
  final VoidCallback onConfirm;
  final LatLng? userCurrentLocation;

  const TrackMeCountdownWidget({
    super.key,
    required this.alertedContacts,
    required this.alertLimit,
    required this.alertId,
    required this.onConfirm,
    this.userCurrentLocation,
  });

  @override
  _TrackMeCountdownWidgetState createState() => _TrackMeCountdownWidgetState();
}

class _TrackMeCountdownWidgetState extends State<TrackMeCountdownWidget> {
  late Timer _timer;
  int _secondsElapsed = 0;
  bool _isCounting = true;

  @override
  void initState() {
    super.initState();
    _startTimer();
  }

  void _startTimer() {
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (mounted) {
        setState(() {
          _secondsElapsed++;
        });
      }
    });
  }

  void _stopTimer() {
    if (_isCounting) {
      _timer.cancel();
      _isCounting = false;
    }
  }

  String _formatTime(int totalSeconds) {
    int hours = totalSeconds ~/ 3600;
    int minutes = (totalSeconds % 3600) ~/ 60;
    int seconds = totalSeconds % 60;
    return '${hours.toString().padLeft(2, '0')}:${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }

  Future<void> _updateAlertStatus() async {
    final firestore = FirebaseFirestore.instance;
    SharedPreferences pref = await SharedPreferences.getInstance();
    String? phoneNumber = pref.getString("phoneNumber");

    if (phoneNumber == null) return;

    try {
      await firestore
          .collection('users')
          .doc(phoneNumber)
          .collection('alerts')
          .doc(widget.alertId)
          .update({'isActive': false});
      
      debugPrint('Alert status updated successfully');
    } catch (e) {
      debugPrint('Error updating alert status: $e');
    }
  }

  void _showStopTrackingDialog() {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text(
            'Stop Live Location Tracking',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          content: const Text('Do you want to stop live location tracking to your emergency contacts?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              style: TextButton.styleFrom(foregroundColor: Colors.pink),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                Navigator.of(context).pop();
                _stopTimer();

                await _updateAlertStatus();
                widget.onConfirm();
              },
              style: ElevatedButton.styleFrom(
                foregroundColor: Colors.white,
                backgroundColor: Colors.pink,
              ),
              child: const Text('Confirm'),
            ),
          ],
        );
      },
    );
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 150.0,
      padding: const EdgeInsets.all(15.0),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20.0),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            spreadRadius: 5,
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            flex: 2,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Text(
                  'Track Me Triggered',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Colors.black87),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Your live location is being tracked by',
                  style: TextStyle(fontSize: 11, color: Colors.grey),
                ),
                const SizedBox(height: 10),
                Row(
                  children: List.generate(widget.alertedContacts.length, (index) {
                    final contact = widget.alertedContacts[index];
                    return Padding(
                      padding: const EdgeInsets.only(right: 6.0),
                      child: CircleAvatar(
                        radius: 16,
                        backgroundColor: Colors.grey.shade200,
                        backgroundImage: (contact.profilePic.startsWith('http') || contact.profilePic.startsWith('https'))
                            ? NetworkImage(contact.profilePic)
                            : AssetImage(contact.profilePic.isEmpty ? 'assets/placeholders/profile.png' : contact.profilePic) as ImageProvider,
                      ),
                    );
                  }),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            flex: 1,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Text('Elapsed Time', style: TextStyle(fontSize: 10, color: Colors.grey)),
                const SizedBox(height: 4),
                Text(
                  _formatTime(_secondsElapsed),
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.black87),
                ),
                const SizedBox(height: 15),
                ElevatedButton(
                  onPressed: _showStopTrackingDialog,
                  style: ElevatedButton.styleFrom(
                    foregroundColor: Colors.white,
                    backgroundColor: Colors.redAccent,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12.0)),
                    padding: const EdgeInsets.symmetric(vertical: 8.0, horizontal: 8.0),
                    elevation: 3,
                  ),
                  child: const Text('Stop Tracking', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
