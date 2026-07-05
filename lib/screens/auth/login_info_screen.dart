import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'signup_screen1.dart';
import '../home/home_screen.dart';
import 'login_screen.dart';
import '../../providers/auth_provider.dart';

class LoginInfoScreen extends ConsumerStatefulWidget {
  const LoginInfoScreen({super.key});

  @override
  ConsumerState<LoginInfoScreen> createState() => _LoginInfoScreenState();
}

class _LoginInfoScreenState extends ConsumerState<LoginInfoScreen> {
  final TextEditingController _phoneNumberController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  final FocusNode _phoneFocus = FocusNode();
  final FocusNode _passwordFocus = FocusNode();

  bool _passwordVisible = false;
  bool _isLoading = false;
  bool _signupPressed = false;
  bool _backPressed = false;
  static const String demoPhone = "12345";
  static const String demoPassword = "password123";

  static const Color primaryColor = Color(0xD7673AB7);

  bool get _isButtonEnabled =>
      _phoneNumberController.text.isNotEmpty &&
          _passwordController.text.isNotEmpty;

  @override
  void initState() {
    super.initState();

    _phoneNumberController.addListener(() => setState(() {}));
    _passwordController.addListener(() => setState(() {}));

    _phoneFocus.addListener(() => setState(() {}));
    _passwordFocus.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _phoneFocus.dispose();
    _passwordFocus.dispose();
    _phoneNumberController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  OutlineInputBorder _border(Color color, {double width = 1}) {
    return OutlineInputBorder(
      borderRadius: BorderRadius.circular(10),
      borderSide: BorderSide(color: color, width: width),
    );
  }

  Color _iconColor(FocusNode node) {
    return node.hasFocus ? primaryColor : Colors.grey;
  }

  Future<void> _handleLogin() async {
    final phoneNumber = _phoneNumberController.text.trim();
    final password = _passwordController.text.trim();

    setState(() => _isLoading = true);

    try {
      if (phoneNumber == demoPhone && password == demoPassword) {
        await _completeLogin(phoneNumber);
        return;
      }

      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(phoneNumber)
          .get();

      if (!mounted) return;

      if (!doc.exists) {
        _showError("Phone number not found");
        return;
      }

      final data = doc.data();
      final storedPassword = data?['pwd']?.toString().trim();

      if (storedPassword == password) {
        await _completeLogin(phoneNumber);
      } else {
        _showError("Incorrect password");
      }
    } catch (e) {
      _showError("Something went wrong. Try again.");
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _completeLogin(String phoneNumber) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('phoneNumber', phoneNumber);

    // CLEANUP: Deactivate any old active alerts so tracking doesn't start automatically
    try {
      final activeAlerts = await FirebaseFirestore.instance
          .collection('users')
          .doc(phoneNumber)
          .collection('alerts')
          .where('isActive', isEqualTo: true)
          .get();
      
      if (activeAlerts.docs.isNotEmpty) {
        final batch = FirebaseFirestore.instance.batch();
        for (var doc in activeAlerts.docs) {
          batch.update(doc.reference, {'isActive': false});
        }
        await batch.commit();
      }
    } catch (e) {
      debugPrint("Cleanup Error: $e");
    }

    // Update the provider state
    ref.read(phoneNumberProvider.notifier).state = phoneNumber;

    if (!mounted) return;

    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const HomeScreen()),
      (route) => false,
    );
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).clearSnackBars();

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: primaryColor,
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.all(12),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 25, vertical: 40),
          child: Column(
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: GestureDetector(
                  onTapDown: (_) => setState(() => _backPressed = true),
                  onTapUp: (_) => setState(() => _backPressed = false),
                  onTapCancel: () => setState(() => _backPressed = false),
                  onTap: () {
                    Navigator.pushReplacement(
                      context,
                      MaterialPageRoute(builder: (_) => const LoginScreen()),
                    );
                  },
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: _backPressed
                          ? Colors.grey.withOpacity(0.2)
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(
                      Icons.arrow_back_ios_new,
                      color: _backPressed ? primaryColor : Colors.grey,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 60),
              SvgPicture.asset('assets/logos/logo.svg', height: 60),
              const SizedBox(height: 30),
              const Text(
                'Login YOUR info',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 20),
              TextField(
                controller: _phoneNumberController,
                focusNode: _phoneFocus,
                keyboardType: TextInputType.number,
                cursorColor: primaryColor,
                decoration: InputDecoration(
                  hintText: 'Enter phone number',
                  prefixIcon: Icon(
                    Icons.phone,
                    color: _iconColor(_phoneFocus),
                  ),
                  enabledBorder: _border(Colors.grey),
                  focusedBorder: _border(primaryColor, width: 2),
                ),
              ),
              const SizedBox(height: 20),
              TextField(
                controller: _passwordController,
                focusNode: _passwordFocus,
                obscureText: !_passwordVisible,
                cursorColor: primaryColor,
                decoration: InputDecoration(
                  hintText: 'Enter password',
                  prefixIcon: Icon(
                    Icons.lock,
                    color: _iconColor(_passwordFocus),
                  ),
                  suffixIcon: IconButton(
                    icon: Icon(
                      _passwordVisible
                          ? Icons.visibility
                          : Icons.visibility_off,
                      color: _passwordFocus.hasFocus
                          ? primaryColor
                          : Colors.grey,
                    ),
                    onPressed: () {
                      setState(() =>
                      _passwordVisible = !_passwordVisible);
                    },
                  ),
                  enabledBorder: _border(Colors.grey),
                  focusedBorder: _border(primaryColor, width: 2),
                ),
              ),
              const SizedBox(height: 12),

              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: _isButtonEnabled && !_isLoading
                    ? _handleLogin
                    : null,
                style: ElevatedButton.styleFrom(
                  backgroundColor: primaryColor,
                  padding: const EdgeInsets.symmetric(
                      horizontal: 120, vertical: 13),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                child: _isLoading
                    ? const CircularProgressIndicator(color: Colors.white)
                    : const Text("LOGIN",
                    style: TextStyle(color: Colors.white)),
              ),
              const SizedBox(height: 20),
              GestureDetector(
                onTapDown: (_) => setState(() => _signupPressed = true),
                onTapUp: (_) => setState(() => _signupPressed = false),
                onTapCancel: () =>
                    setState(() => _signupPressed = false),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const SignUpScreen1(),
                    ),
                  );
                },
                child: AnimatedDefaultTextStyle(
                  duration: const Duration(milliseconds: 150),
                  style: TextStyle(
                    color: primaryColor,
                    fontWeight: FontWeight.w600,
                    decoration: _signupPressed
                        ? TextDecoration.underline
                        : TextDecoration.none,
                    shadows: _signupPressed
                        ? [
                      const Shadow(
                        color: Colors.black26,
                        blurRadius: 6,
                        offset: Offset(2, 2),
                      )
                    ]
                        : [],
                  ),
                  child: const Text(
                    "Don't have an account? Sign up",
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
