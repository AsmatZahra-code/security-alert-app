import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:geolocator/geolocator.dart';

import 'package:safestep/core/helper_functions.dart';

import '../../report_incident_screen/report_incident_screen.dart';

AppHelperFunctions appHelperFunctions = AppHelperFunctions();

class SafetyCodeScreen extends StatefulWidget {
  final String safetyCode;
  final String userId;
  final String alertId;

  const SafetyCodeScreen({
    super.key,
    required this.safetyCode,
    required this.userId,
    required this.alertId,
  });

  @override
  SafetyCodeScreenState createState() => SafetyCodeScreenState();
}

class SafetyCodeScreenState extends State<SafetyCodeScreen> {
  final List<TextEditingController> _controllers =
  List.generate(4, (index) => TextEditingController());
  final List<FocusNode> _focusNodes =
  List.generate(4, (index) => FocusNode());
  int _correctCodeEntered = -1;
  late Position _userLocation;
  Timer? _locationUpdateTimer;

  @override
  void initState() {
    super.initState();
    _focusNodes[0].requestFocus();
    _startLocationUpdates();
  }

  @override
  void dispose() {
    for (var controller in _controllers) {
      controller.dispose();
    }
    for (var focusNode in _focusNodes) {
      focusNode.dispose();
    }
    _locationUpdateTimer?.cancel();
    super.dispose();
  }

  void _startLocationUpdates() {
    _locationUpdateTimer = Timer.periodic(const Duration(seconds: 10), (timer) async {
      try {
        Position position = await Geolocator.getCurrentPosition(
          desiredAccuracy: LocationAccuracy.high,
        );
        _userLocation = position;
        await _updateUserLocationInFirestore();
      } catch (e) {
        debugPrint("Location update error: $e");
      }
    });
  }

  Future<void> _updateUserLocationInFirestore() async {
    try {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(widget.userId)
          .collection('alerts')
          .doc(widget.alertId)
          .update({
        'user_locations.user_location_end': GeoPoint(
          _userLocation.latitude,
          _userLocation.longitude,
        ),
      });
    } catch (e) {
      debugPrint('Error updating user location: $e');
    }
  }

  Future<void> navigateToReportIncidentPage(BuildContext context) async {
    await Future.delayed(const Duration(seconds: 2));
    if (context.mounted) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => ReportIncidentPage(
            userId: widget.userId,
            alertId: widget.alertId,
          ),
        ),
      );
    }
  }

  void _verifyCode() {
    String inputCode = _controllers.map((e) => e.text).join();
    setState(() {
      if (widget.safetyCode == inputCode) {
        _correctCodeEntered = 1;
        _locationUpdateTimer?.cancel(); 
        _markAlertAsResolved();  
        navigateToReportIncidentPage(context);
      } else {
        _correctCodeEntered = 0;
        for (var controller in _controllers) {
          controller.clear();
        }
        _focusNodes[0].requestFocus();
      }
    });
  }

  void _checkAndVerifyCode() {
    String inputCode = _controllers.map((e) => e.text).join();
    if (inputCode.length == 4) {
      _verifyCode();
    }
  }

  Future<void> _markAlertAsResolved() async {
    try {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(widget.userId)
          .collection('alerts')
          .doc(widget.alertId)
          .update({
        'alert_duration.alert_end': Timestamp.now(),
        'isActive' : false
      });
    } catch (e) {
      debugPrint('Error marking alert as resolved: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF6C022A),
      appBar: AppBar(
        toolbarHeight: 80,
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        title: SvgPicture.asset(
          'assets/logos/logo_dark_theme.svg',
          height: 50,
          fit: BoxFit.contain,
        ),
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 10.0),
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(25),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(20.0),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 110,
                        height: 110,
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          color: Color(0xFFFD4C00),
                        ),
                        child: Center(
                          child: SvgPicture.asset(
                            'assets/icons/bell_ring.svg',
                            height: 60,
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                      Text(
                        _correctCodeEntered != 1
                            ? 'Your close contacts have been notified and help will arrive soon'
                            : 'Safety code verified! Redirecting to report incident page...',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.black,
                          fontSize: 14,
                          fontFamily: 'Poppins',
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 20),
                      if (_correctCodeEntered != 1)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 25.0),
                          decoration: BoxDecoration(
                            color: const Color(0xFF6C022A),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Column(
                            children: [
                              const Text(
                                'Enter Safe Code',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 18,
                                  fontFamily: 'Poppins',
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 10),
                              Text(
                                _correctCodeEntered == 0
                                    ? 'Wrong safety code. Please try again.'
                                    : 'To stop panic alert, please enter the safe code sent to your close contacts',
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontFamily: 'Poppins',
                                  fontSize: 12,
                                ),
                              ),
                              const SizedBox(height: 20),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: List.generate(4, (index) {
                                  return Flexible(
                                    child: Container(
                                      constraints: const BoxConstraints(maxWidth: 45),
                                      height: 50,
                                      margin: const EdgeInsets.symmetric(horizontal: 4.0),
                                      decoration: BoxDecoration(
                                        color: Colors.white,
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: TextField(
                                        controller: _controllers[index],
                                        focusNode: _focusNodes[index],
                                        keyboardType: TextInputType.number,
                                        cursorColor: const Color(0xFF6C022A),
                                        style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                                        maxLength: 1,
                                        textAlign: TextAlign.center,
                                        decoration: const InputDecoration(
                                          counterText: '',
                                          border: InputBorder.none,
                                        ),
                                        onChanged: (value) {
                                          if (value.length == 1 && index < 3) {
                                            FocusScope.of(context).nextFocus();
                                          } else if (value.isEmpty && index > 0) {
                                            FocusScope.of(context).previousFocus();
                                          }
                                          if (_getOtpInput().length == 4) {
                                            _verifyCode();
                                          }
                                        },
                                      ),
                                    ),
                                  );
                                }),
                              ),
                            ],
                          ),
                        ),
                      const SizedBox(height: 10),
                      if (_correctCodeEntered != 1)
                        TextButton(
                          onPressed: () {},
                          child: const Text(
                            'Resend safe OTP',
                            style: TextStyle(
                              color: Color(0xFF6C022A),
                              fontFamily: 'Poppins',
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  String _getOtpInput() {
    return _controllers.map((e) => e.text).join();
  }
}
