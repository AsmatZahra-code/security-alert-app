import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:safestep/screens/home/home_screen.dart';
import '../../providers/auth_provider.dart';
import 'package:safestep/core/constants/app_colors.dart';
import 'package:safestep/core/constants/image_strings.dart';
import 'package:safestep/core/helper_functions.dart';

AppHelperFunctions appHelperFunctions = AppHelperFunctions();

class ReportIncidentPage extends ConsumerStatefulWidget {
  final String? userId;
  final String? alertId;

  const ReportIncidentPage({super.key, this.userId, this.alertId});

  @override
  ConsumerState<ReportIncidentPage> createState() => _ReportIncidentPageState();
}

class _ReportIncidentPageState extends ConsumerState<ReportIncidentPage> {
  final TextEditingController _descriptionController = TextEditingController();
  String _selectedReportType = 'Harassment';
  bool _isSubmitting = false;

  @override
  void dispose() {
    _descriptionController.dispose();
    super.dispose();
  }

  Future<Map<String, dynamic>?> _fetchAlertData(String userId, String alertID) async {
    try {
      final alertDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(userId)
          .collection('alerts')
          .doc(alertID)
          .get();
      return alertDoc.data();
    } catch (e) {
      debugPrint('Error fetching alert data: $e');
      return null;
    }
  }

  Future<void> _submitReport() async {
    if (_isSubmitting) return;

    setState(() => _isSubmitting = true);
    final String reportType = _selectedReportType;
    final String reportDescription = _descriptionController.text;

    try {
      // 1. Robust User ID retrieval
      String? userId = widget.userId;
      if (userId == null || userId.isEmpty) {
        userId = ref.read(phoneNumberProvider);
      }
      if (userId == null || userId.isEmpty) {
        final prefs = await SharedPreferences.getInstance();
        userId = prefs.getString('phoneNumber');
      }

      if (userId == null || userId.isEmpty) {
        throw "User identity (phone number) not found. Please log in again.";
      }

      final String? alertId = widget.alertId;
      GeoPoint geolocation = const GeoPoint(0, 0);

      // 2. Geolocation retrieval
      if (alertId != null && alertId.isNotEmpty) {
        final alertData = await _fetchAlertData(userId, alertId);
        if (alertData != null && alertData['user_locations'] is Map) {
          final locations = alertData['user_locations'] as Map;
          final geo = locations['user_location_start'] ?? locations['user_location_end'];
          if (geo is GeoPoint) {
            geolocation = geo;
          }
        }
      }

      // Fallback location if necessary
      if (geolocation.latitude == 0 && geolocation.longitude == 0) {
        try {
          Position position = await Geolocator.getCurrentPosition(
            desiredAccuracy: LocationAccuracy.low,
            timeLimit: const Duration(seconds: 3),
          ).timeout(const Duration(seconds: 4));
          geolocation = GeoPoint(position.latitude, position.longitude);
        } catch (e) {
          debugPrint("Location fallback failed: $e");
        }
      }

      // 3. Update the specific alert record
      if (alertId != null && alertId.isNotEmpty) {
        try {
          await FirebaseFirestore.instance
              .collection('users')
              .doc(userId)
              .collection('alerts')
              .doc(alertId)
              .set({
            'report': {
              'report_type': reportType,
              'report_description': reportDescription,
              'report_geopoint': geolocation,
            },
          }, SetOptions(merge: true));
          debugPrint("User alert $alertId updated successfully.");
        } catch (e) {
          debugPrint("Non-critical: Failed to update user alert record: $e");
          // Not throwing here, as the global map update is often more important
        }
      }

      // 4. Update global unsafe_places document
      try {
        await FirebaseFirestore.instance
            .collection('unsafe_places')
            .doc('unsafe_places')
            .set({
          'place': FieldValue.arrayUnion([
            {
              'type': reportType,
              'description': reportDescription,
              'geopoint': geolocation,
              'reportedAt': Timestamp.now(),
            }
          ]),
        }, SetOptions(merge: true));
        debugPrint("Global safety map updated successfully.");
      } catch (e) {
        debugPrint("Global map update failed: $e");
        throw "Global safety map update failed. Please check your connection or permissions. Details: ${e.toString()}";
      }

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Your report has been submitted!'),
          backgroundColor: Colors.green,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          duration: const Duration(seconds: 1),
        ),
      );

      await Future.delayed(const Duration(seconds: 1));
      if (mounted) {
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (context) => const HomeScreen()),
          (Route<dynamic> route) => false,
        );
      }
    } catch (e) {
      debugPrint("SUBMISSION ERROR: $e");
      if (!mounted) return;

      String errorMsg = e.toString().replaceAll("Exception: ", "");
      if (errorMsg.contains("permission-denied")) {
        errorMsg = "Access Denied: You don't have permission to update the safety map.";
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: $errorMsg'),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          duration: const Duration(seconds: 5),
        ),
      );
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundDark,
      appBar: AppBar(
        toolbarHeight: 90,
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        title: Padding(
          padding: const EdgeInsets.only(top: 20.0),
          child: SvgPicture.asset(
            ImageStrings.darkAppLogo,
            height: 70,
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Container(
          padding: const EdgeInsets.all(30.0),
          decoration: BoxDecoration(
            color: AppColors.backgroundLight,
            borderRadius: BorderRadius.circular(30.0),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Report Incident',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: Colors.black,
                  fontFamily: 'Poppins',
                ),
              ),
              const SizedBox(height: 16.0),
              const Text(
                'Kindly take a few minutes to report the incident you faced. It will help us mark unsafe places for other users.',
                style: TextStyle(
                  fontSize: 11,
                  color: Colors.black54,
                  fontFamily: 'Poppins',
                ),
              ),
              const SizedBox(height: 24.0),
              const Text(
                'Type of Incident',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: Colors.black,
                  fontFamily: 'Poppins',
                ),
              ),
              const SizedBox(height: 8.0),
              DropdownButtonFormField<String>(
                value: _selectedReportType,
                onChanged: (String? newValue) {
                  if (newValue != null) {
                    setState(() => _selectedReportType = newValue);
                  }
                },
                items: ['Harassment', 'Assault', 'Robbery', 'Violence', 'Other']
                    .map<DropdownMenuItem<String>>((String value) {
                  return DropdownMenuItem<String>(
                    value: value,
                    child: Text(value, style: const TextStyle(fontFamily: 'Poppins', fontSize: 13)),
                  );
                }).toList(),
                decoration: InputDecoration(
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(15.0)),
                  filled: true,
                  fillColor: Colors.white,
                ),
              ),
              const SizedBox(height: 24.0),
              const Text(
                'Additional Remarks',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: Colors.black,
                  fontFamily: 'Poppins',
                ),
              ),
              const SizedBox(height: 8.0),
              TextField(
                controller: _descriptionController,
                maxLines: 5,
                decoration: InputDecoration(
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(15.0)),
                  filled: true,
                  fillColor: Colors.white,
                ),
              ),
              const SizedBox(height: 24.0),
              Center(
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.buttonPrimary,
                    padding: const EdgeInsets.symmetric(vertical: 14.0),
                    minimumSize: const Size(double.infinity, 50),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(25.0)),
                  ),
                  onPressed: _isSubmitting ? null : _submitReport,
                  child: _isSubmitting
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                        )
                      : const Text('Submit', style: TextStyle(fontFamily: 'Poppins', color: Colors.white)),
                ),
              ),
              const SizedBox(height: 15.0),
              Center(
                child: TextButton(
                  onPressed: () => Navigator.pushAndRemoveUntil(
                    context,
                    MaterialPageRoute(builder: (context) => const HomeScreen()),
                    (route) => false,
                  ),
                  child: const Text(
                    'Go Back',
                    style: TextStyle(fontFamily: 'Poppins', fontSize: 16, color: AppColors.buttonPrimary),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
