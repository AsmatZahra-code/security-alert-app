import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:async';
import 'signup_screen2.dart';
import 'signup_done_screen.dart';
import 'package:flutter/services.dart';
import '../../providers/auth_provider.dart';

class SignUpOTPScreen extends ConsumerStatefulWidget {
  final String username;
  final String phoneNumber;
  final String gender;
  final String email;
  final String password;
  final String otpCode;

  const SignUpOTPScreen({
    super.key,
    required this.username,
    required this.phoneNumber,
    required this.gender,
    required this.email,
    required this.password,
    required this.otpCode,
  });

  @override
  ConsumerState<SignUpOTPScreen> createState() => _SignUpOTPScreenState();
}

class _SignUpOTPScreenState extends ConsumerState<SignUpOTPScreen> {
  final List<TextEditingController> _controllers =
  List.generate(4, (index) => TextEditingController());

  final List<FocusNode> _focusNodes = List.generate(4, (index) => FocusNode());

  static const Color _primaryColor = Color(0xFFD20451);

  int _resendCountdown = 30;
  Timer? _resendTimer;
  bool _isVerifying = false;
  bool _isResending = false;
  String? _errorMessage;

  String _getOtpInput() {
    return _controllers.map((controller) => controller.text).join();
  }

  bool get _isButtonEnabled {
    return _controllers.every((controller) => controller.text.isNotEmpty) &&
        !_isVerifying;
  }

  @override
  void initState() {
    super.initState();
    startResendTimer();
  }

  @override
  void dispose() {
    _resendTimer?.cancel();
    for (var controller in _controllers) {
      controller.dispose();
    }
    for (var focusNode in _focusNodes) {
      focusNode.dispose();
    }
    super.dispose();
  }

  void startResendTimer() {
    _resendTimer?.cancel();
    _resendCountdown = 30;
    _resendTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_resendCountdown > 0) {
        if (mounted) {
          setState(() {
            _resendCountdown--;
          });
        }
      } else {
        timer.cancel();
      }
    });
  }

  Future<void> resendOTP() async {
    if (_resendCountdown == 0 && !_isResending) {
      setState(() {
        _isResending = true;
        _errorMessage = null;
      });

      try {
        await Future.delayed(const Duration(seconds: 1));

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('OTP has been resent to your email'),
              backgroundColor: Colors.green,
            ),
          );
          startResendTimer();
        }
      } finally {
        if (mounted) setState(() => _isResending = false);
      }
    }
  }

  Future<void> _addUserToFirestore() async {
    setState(() {
      _isVerifying = true;
      _errorMessage = null;
    });

    try {
      final firestore = FirebaseFirestore.instance;
      final docSnapshot = await firestore.collection('users').doc(widget.phoneNumber).get();

      if (docSnapshot.exists) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('User already exists! Please login.'), backgroundColor: Colors.orange),
          );
        }
        setState(() => _isVerifying = false);
        return;
      }

      // Cleanup: Deactivate any stale alerts from old tests
      try {
        final activeAlerts = await firestore
            .collection('users')
            .doc(widget.phoneNumber)
            .collection('alerts')
            .where('isActive', isEqualTo: true)
            .get();
        
        if (activeAlerts.docs.isNotEmpty) {
          final batch = firestore.batch();
          for (var doc in activeAlerts.docs) {
            batch.update(doc.reference, {'isActive': false});
          }
          await batch.commit();
        }
      } catch (e) {
        debugPrint("Signup Cleanup Error: $e");
      }

      await firestore.collection('users').doc(widget.phoneNumber).set({
        'name': widget.username,
        'phone': widget.phoneNumber,
        'gender': widget.gender,
        'email': widget.email,
        'pwd': widget.password,
        'createdAt': FieldValue.serverTimestamp(),
        'isVerified': true,
        'emergency_contacts': [],
        'emergency_contact_of': [],
      });

      final SharedPreferences prefs = await SharedPreferences.getInstance();
      await prefs.setString('phoneNumber', widget.phoneNumber);
      
      // Notify the app about the new phone number session
      ref.read(phoneNumberProvider.notifier).state = widget.phoneNumber;

      if (mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const SignUpDoneScreen()),
        );
      }
    } catch (e) {
      debugPrint('Firestore Error: $e');
      if (mounted) {
        setState(() => _isVerifying = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to create account. Check your connection.'), backgroundColor: Colors.red),
        );
      }
    }
  }

  void _verifyOTP() {
    if (_getOtpInput() == widget.otpCode) {
      _addUserToFirestore();
    } else {
      setState(() => _errorMessage = 'Invalid OTP. Please try again.');
      for (var c in _controllers) {
        c.clear();
      }
      FocusScope.of(context).requestFocus(_focusNodes[0]);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 25.0),
            child: Column(
              children: [
                Align(
                  alignment: Alignment.topLeft,
                  child: IconButton(
                    icon: const Icon(Icons.arrow_back_ios_new, size: 18),
                    onPressed: () => Navigator.pop(context),
                  ),
                ),
                const SizedBox(height: 40),
                SvgPicture.asset('assets/logos/logo.svg', height: 60),
                const SizedBox(height: 30),
                const Text('Verify OTP', style: TextStyle(fontSize: 28, fontWeight: FontWeight.w700)),
                const SizedBox(height: 10),
                Text('Enter the 4-digit code sent to ${widget.email}', textAlign: TextAlign.center, style: TextStyle(color: Colors.grey[600])),
                const SizedBox(height: 30),
                if (_errorMessage != null)
                   Text(_errorMessage!, style: const TextStyle(color: Colors.red, fontSize: 12)),
                const SizedBox(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(4, (index) => _buildOtpBox(index)),
                ),
                const SizedBox(height: 40),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    onPressed: _isButtonEnabled ? _verifyOTP : null,
                    style: ElevatedButton.styleFrom(backgroundColor: _primaryColor),
                    child: _isVerifying 
                      ? const CircularProgressIndicator(color: Colors.white) 
                      : const Text("Verify & Create Account", style: TextStyle(color: Colors.white)),
                  ),
                ),
                const SizedBox(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      "Didn't receive code? ",
                      style: TextStyle(color: Colors.grey[600], fontSize: 14),
                    ),
                    GestureDetector(
                      onTap: _resendCountdown == 0 ? resendOTP : null,
                      child: Text(
                        _resendCountdown > 0
                            ? "Resend in ${_resendCountdown}s"
                            : "Resend Code",
                        style: TextStyle(
                          color: _resendCountdown > 0 ? Colors.grey : _primaryColor,
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildOtpBox(int index) {
    return Container(
      width: 50, height: 50, margin: const EdgeInsets.symmetric(horizontal: 5),
      decoration: BoxDecoration(border: Border.all(color: Colors.grey.shade300), borderRadius: BorderRadius.circular(8)),
      child: TextField(
        controller: _controllers[index], focusNode: _focusNodes[index],
        textAlign: TextAlign.center, maxLength: 1, keyboardType: TextInputType.number,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        decoration: const InputDecoration(counterText: '', border: InputBorder.none),
        onChanged: (v) {
          if (v.isNotEmpty && index < 3) {
            FocusScope.of(context).requestFocus(_focusNodes[index+1]);
          } else if (v.isEmpty && index > 0) {
            FocusScope.of(context).requestFocus(_focusNodes[index-1]);
          }
        },
      ),
    );
  }
}
