import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:shared_preferences/shared_preferences.dart';

// Project imports
import '../../core/constants/app_colors.dart';
import '../../core/constants/image_strings.dart';
import '../onboarding/onboarding_screen.dart';
import '../home/home_screen.dart';

class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  SplashScreenState createState() => SplashScreenState();
}

class SplashScreenState extends ConsumerState<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _startTimer();
  }

  Future<void> _startTimer() async {
    final prefs = await SharedPreferences.getInstance();

    // 3-second delay to show the brand logo
    await Future.delayed(const Duration(seconds: 3));

    bool appOpenedBefore = prefs.getBool('appOpenedBefore') ?? false;

    if (!mounted) return;

    if (appOpenedBefore) {
      // Directing to Home if they have used the app
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => const HomeScreen()),
      );
    } else {
      // Directing to Onboarding for first-time users
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) =>  OnboardingScreen()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.primary, // Using the Maroon from constants
      body: Stack(
        children: [
          Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Your SVG Logo
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 40),
                  child: SvgPicture.asset(
                    ImageStrings.splashLogo,
                    height: 200,
                  ),
                ),
                const SizedBox(height: 40),
                // The loading indicator shown in image_5504db.png
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 60),
                  child: LinearProgressIndicator(
                    color: Colors.white,
                    backgroundColor: Colors.white24,
                  ),
                ),
              ],
            ),
          ),
          // Footer Copyright text
          const Align(
            alignment: Alignment.bottomCenter,
            child: Padding(
              padding: EdgeInsets.all(24.0),
              child: Text(
                '© 2026 SafeStepApp',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w300,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}