import 'dart:async';
import 'dart:math';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sensors_plus/sensors_plus.dart';

import '../../core/helper_functions.dart';
import '../../core/logger.dart';
import '../../providers/auth_provider.dart';

import '../map_screen/map_screen.dart';
import '../panic_button_screen/ten_second_panic_screen/ten_second_panic_screen.dart';
import '../../screens/record/record_screen.dart';
import '../../screens/tracking_screen/track_me_active_screen.dart';
import '../../widgets/navigations/app_bar.dart';
import '../../widgets/navigations/bottom_navbar.dart';

final AppHelperFunctions appHelperFunctions = AppHelperFunctions();

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  int _currentIndex = 0;
  int _shakeCount = 0;

  DateTime? _lastShakeTime;
  StreamSubscription? _sensorSubscription;

  static const double shakeThreshold = 18.0;

  @override
  void initState() {
    super.initState();
    _startShakeDetection();
  }

  // ---------------- SHAKE DETECTION ----------------
  void _startShakeDetection() {
    _sensorSubscription = accelerometerEvents.listen((event) {
      final double gForce = sqrt(
        event.x * event.x + event.y * event.y + event.z * event.z,
      );

      if (gForce > shakeThreshold) {
        final now = DateTime.now();

        if (_lastShakeTime == null ||
            now.difference(_lastShakeTime!) > const Duration(milliseconds: 800)) {
          _lastShakeTime = now;
          _onShakeDetected();
        }
      }
    });
  }

  void _onShakeDetected() {
    setState(() {
      _shakeCount++;
    });

    logger.d("Shake detected: $_shakeCount");

    if (_shakeCount >= 3) {
      _triggerPanic();
    }
  }

  void _triggerPanic() {
    logger.d("Panic triggered");

    appHelperFunctions.goToScreenAndComeBack(
      context,
      const TenSecondPanicScreen(),
    );

    setState(() {
      _shakeCount = 0;
    });
  }

  @override
  void dispose() {
    _sensorSubscription?.cancel();
    super.dispose();
  }

  // Handle back button to prevent going back to onboarding/splash
  Future<bool> _onWillPop() async {
    if (_currentIndex != 0) {
      setState(() {
        _currentIndex = 0;
      });
      return false;
    }
    
    // Show exit confirmation or just minimize
    return await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Exit SafeStep?'),
        content: const Text('Are you sure you want to close the app?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('No'),
          ),
          TextButton(
            onPressed: () {
              if (Platform.isAndroid) {
                SystemNavigator.pop();
              } else {
                exit(0);
              }
            },
            child: const Text('Yes'),
          ),
        ],
      )
    ) ?? false;
  }

  // ---------------- UI ----------------
  @override
  Widget build(BuildContext context) {
    ref.listen(myTrackMeAlertsActiveProvider, (previous, next) {
      next.when(
        data: (trackMeAlert) {
          if (!mounted) return;

          if (trackMeAlert.alertId.isNotEmpty && trackMeAlert.isActive) {
            logger.d("Active TrackMe detected! Navigating...");
            
            Navigator.pushAndRemoveUntil(
              context,
              MaterialPageRoute(
                builder: (context) => TrackMeActiveScreen(alert: trackMeAlert),
              ),
              (route) => false, 
            );
          }
        },
        loading: () => logger.d("TrackMe loading..."),
        error: (error, stack) => logger.e("TrackMe error: $error"),
      );
    });

    return PopScope(
      canPop: false, // Prevents default back navigation
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        
        // If we're not on the first tab, go back to it
        if (_currentIndex != 0) {
          setState(() {
            _currentIndex = 0;
          });
          return;
        }

        // Otherwise show the exit dialog
        final shouldPop = await _onWillPop();
        if (shouldPop && context.mounted) {
          SystemNavigator.pop();
        }
      },
      child: Scaffold(
        backgroundColor: Colors.white,
        appBar: const CustomAppBar(),

        body: SafeArea(
          child: IndexedStack(
            index: _currentIndex,
            children: const [
              MapScreen(),
              RecordScreen(),
            ],
          ),
        ),

        bottomNavigationBar: CustomBottomNavigationBar(
          currentIndex: _currentIndex,
          onTap: (index) {
            setState(() {
              _currentIndex = index;
            });
          },
        ),
      ),
    );
  }
}
