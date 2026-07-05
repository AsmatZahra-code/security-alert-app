import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:emailjs/emailjs.dart' as emailjs;

import 'signup_otp_screen.dart';
import 'signup_screen1.dart';

class SignUpScreen2 extends StatefulWidget {
  final String username;
  final String phoneNumber;
  final String gender;

  const SignUpScreen2({
    super.key,
    required this.username,
    required this.phoneNumber,
    required this.gender,
  });

  @override
  State<SignUpScreen2> createState() => _SignUpScreen2State();
}

class _SignUpScreen2State extends State<SignUpScreen2> {
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmpasswordController = TextEditingController();

  bool _passwordVisible = false;
  bool _passwordVisible2 = false;
  bool _isChecked = false;
  bool _isLoading = false;

  // Email validation state
  String? _emailError;
  bool _isEmailValid = false;

  // Password validation state
  String? _passwordError;
  String? _confirmPasswordError;

  // Focus nodes to track focus state
  final FocusNode _emailFocusNode = FocusNode();
  final FocusNode _passwordFocusNode = FocusNode();
  final FocusNode _confirmPasswordFocusNode = FocusNode();

  late String otpCode;

  // Custom primary color
  static const Color _primaryColor = Color(0xFFD20451);

  String _generateSafetyCode() {
    final code = (1000 + Random().nextInt(9000)).toString();
    debugPrint('🎯 Generated OTP Code: $code');
    return code;
  }

  // Email validation function
  bool _isValidEmail(String email) {
    if (email.isEmpty) return false;

    // Regular expression for email validation
    final emailRegex = RegExp(
      r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$',
    );

    return emailRegex.hasMatch(email);
  }

  // Password validation function
  bool _isValidPassword(String password) {
    if (password.isEmpty) return false;

    // Password must be at least 6 characters
    if (password.length < 6) return false;

    // Check for at least one letter and one number
    final hasLetter = RegExp(r'[A-Za-z]').hasMatch(password);
    final hasNumber = RegExp(r'[0-9]').hasMatch(password);

    return hasLetter && hasNumber;
  }

  // Validate email and update error message
  void _validateEmail() {
    final email = _emailController.text.trim();
    setState(() {
      if (email.isEmpty) {
        _emailError = null;
        _isEmailValid = false;
      } else if (!_isValidEmail(email)) {
        _emailError = 'Please enter a valid email address (e.g., name@example.com)';
        _isEmailValid = false;
      } else {
        _emailError = null;
        _isEmailValid = true;
      }
    });
  }

  // Validate password
  void _validatePassword() {
    final password = _passwordController.text;
    setState(() {
      if (password.isNotEmpty && !_isValidPassword(password)) {
        _passwordError = 'Password must be at least 6 characters with letters and numbers';
      } else {
        _passwordError = null;
      }
    });

    // Re-validate confirm password if it has content
    if (_confirmpasswordController.text.isNotEmpty) {
      _validateConfirmPassword();
    }
  }

  // Validate confirm password
  void _validateConfirmPassword() {
    final password = _passwordController.text;
    final confirmPassword = _confirmpasswordController.text;
    setState(() {
      if (confirmPassword.isNotEmpty && password != confirmPassword) {
        _confirmPasswordError = 'Passwords do not match';
      } else {
        _confirmPasswordError = null;
      }
    });
  }

  bool get _isButtonEnabled {
    return _isEmailValid &&
        _passwordController.text.isNotEmpty &&
        _confirmpasswordController.text.isNotEmpty &&
        _passwordController.text == _confirmpasswordController.text &&
        _isValidPassword(_passwordController.text) &&
        _isChecked &&
        !_isLoading;
  }

  void _updateButtonState() {
    setState(() {});
  }

  @override
  void initState() {
    super.initState();
    otpCode = _generateSafetyCode();

    _emailController.addListener(() {
      _updateButtonState();
      _validateEmail();
    });

    _passwordController.addListener(() {
      _updateButtonState();
      _validatePassword();
    });

    _confirmpasswordController.addListener(() {
      _updateButtonState();
      _validateConfirmPassword();
    });

    // Add listeners to update icon colors on focus change
    _emailFocusNode.addListener(() => setState(() {}));
    _passwordFocusNode.addListener(() => setState(() {}));
    _confirmPasswordFocusNode.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _confirmpasswordController.dispose();
    _emailFocusNode.dispose();
    _passwordFocusNode.dispose();
    _confirmPasswordFocusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 25.0, vertical: 40.0),
          child: Column(
            children: [
              Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.arrow_back_ios_new),
                    onPressed: _isLoading ? null : () {
                      Navigator.pushReplacement(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const SignUpScreen1(),
                        ),
                      );
                    },
                  ),
                ],
              ),
              const SizedBox(height: 0),
              SvgPicture.asset(
                'assets/logos/logo.svg',
                height: 60,
              ),
              const SizedBox(height: 30),
              SvgPicture.asset(
                'assets/illustrations/login2.svg',
                height: 45,
              ),
              const SizedBox(height: 30),
              const Text(
                'Set Up an Account',
                style: TextStyle(
                  fontSize: 24,
                  fontFamily: 'Poppins',
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                'Please fill up the form below! A confirmation code will be sent to the provided email.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13,
                  fontFamily: 'Poppins',
                  fontWeight: FontWeight.w300,
                ),
              ),
              const SizedBox(height: 20),

              // Email Field
              const Text(
                'Email                                                                                  ',
                textAlign: TextAlign.left,
                style: TextStyle(
                  fontSize: 13,
                  fontFamily: 'Poppins',
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _emailController,
                focusNode: _emailFocusNode,
                enabled: !_isLoading,
                keyboardType: TextInputType.emailAddress,
                decoration: InputDecoration(
                  hintText: 'Enter your email',
                  hintStyle: const TextStyle(
                    color: Colors.grey,
                    fontSize: 14,
                  ),
                  prefixIcon: Icon(
                    Icons.email,
                    color: _emailFocusNode.hasFocus ? _primaryColor : Colors.grey,
                  ),
                  errorText: _emailError,
                  errorStyle: const TextStyle(
                    fontSize: 11,
                    fontFamily: 'Poppins',
                    height: 1.3, // 👈 IMPORTANT (allows multi-line spacing)
                  ),
                  filled: true,
                  fillColor: Colors.white,
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10.0),
                    borderSide: const BorderSide(
                      color: Colors.grey,
                      width: 1.0,
                    ),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10.0),
                    borderSide: BorderSide(
                      color: _primaryColor,
                      width: 1.5,
                    ),
                  ),
                  errorBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10.0),
                    borderSide: const BorderSide(
                      color: Colors.red,
                      width: 1.0,
                    ),
                  ),
                  focusedErrorBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10.0),
                    borderSide: const BorderSide(
                      color: Colors.red,
                      width: 1.5,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // Password Field
              const Text(
                'Password                                                                          ',
                textAlign: TextAlign.left,
                style: TextStyle(
                  fontSize: 13,
                  fontFamily: 'Poppins',
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _passwordController,
                focusNode: _passwordFocusNode,
                enabled: !_isLoading,
                decoration: InputDecoration(
                  hintText: 'Enter your password',
                  hintStyle: const TextStyle(
                    color: Colors.grey,
                    fontSize: 14,
                  ),
                  prefixIcon: Icon(
                    Icons.lock,
                    color: _passwordFocusNode.hasFocus ? _primaryColor : Colors.grey,
                  ),
                  suffixIcon: IconButton(
                    icon: Icon(
                      _passwordVisible ? Icons.visibility : Icons.visibility_off,
                      color: Colors.grey,
                    ),
                    onPressed: () {
                      setState(() {
                        _passwordVisible = !_passwordVisible;
                      });
                    },
                  ),
                  errorText: _passwordError,

                  errorStyle: const TextStyle(
                    fontSize: 11,
                    fontFamily: 'Poppins',

                  ),
                  filled: true,
                  fillColor: Colors.white,
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10.0),
                    borderSide: const BorderSide(
                      color: Colors.grey,
                      width: 1.0,
                    ),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10.0),
                    borderSide: BorderSide(
                      color: _primaryColor,
                      width: 1.5,
                    ),
                  ),
                  errorBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10.0),
                    borderSide: const BorderSide(
                      color: Colors.red,
                      width: 1.0,
                    ),
                  ),
                  focusedErrorBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10.0),
                    borderSide: const BorderSide(
                      color: Colors.red,
                      width: 1.5,
                    ),
                  ),
                ),
                obscureText: !_passwordVisible,
              ),
              const SizedBox(height: 12),

              // Confirm Password Field
              const Text(
                'Confirm Password                                                         ',
                textAlign: TextAlign.left,
                style: TextStyle(
                  fontSize: 13,
                  fontFamily: 'Poppins',
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _confirmpasswordController,
                focusNode: _confirmPasswordFocusNode,
                enabled: !_isLoading,
                decoration: InputDecoration(
                  hintText: 'Confirm your password',
                  hintStyle: const TextStyle(
                    color: Colors.grey,
                    fontSize: 14,
                  ),
                  prefixIcon: Icon(
                    Icons.lock_outline,
                    color: _confirmPasswordFocusNode.hasFocus ? _primaryColor : Colors.grey,
                  ),
                  suffixIcon: IconButton(
                    icon: Icon(
                      _passwordVisible2 ? Icons.visibility : Icons.visibility_off,
                      color: Colors.grey,
                    ),
                    onPressed: () {
                      setState(() {
                        _passwordVisible2 = !_passwordVisible2;
                      });
                    },
                  ),
                  errorText: _confirmPasswordError,
                  errorStyle: const TextStyle(
                    fontSize: 11,
                    fontFamily: 'Poppins',
                  ),
                  filled: true,
                  fillColor: Colors.white,
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10.0),
                    borderSide: const BorderSide(
                      color: Colors.grey,
                      width: 1.0,
                    ),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10.0),
                    borderSide: BorderSide(
                      color: _primaryColor,
                      width: 1.5,
                    ),
                  ),
                  errorBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10.0),
                    borderSide: const BorderSide(
                      color: Colors.red,
                      width: 1.0,
                    ),
                  ),
                  focusedErrorBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10.0),
                    borderSide: const BorderSide(
                      color: Colors.red,
                      width: 1.5,
                    ),
                  ),
                ),
                obscureText: !_passwordVisible2,
              ),
              const SizedBox(height: 8),

              // Terms and Conditions
              Row(
                children: [
                  Checkbox(
                    value: _isChecked,
                    activeColor: _primaryColor,
                    onChanged: _isLoading ? null : (bool? value) {
                      setState(() {
                        _isChecked = value ?? false;
                        _updateButtonState();
                      });
                    },
                  ),
                  Expanded(
                    child: GestureDetector(
                      onTap: () {
                        // Navigate to Terms and Conditions page
                        _showTermsDialog();
                      },
                      child: const Text(
                        '*I accept to the Terms and Conditions',
                        style: TextStyle(
                          fontSize: 11,
                          fontFamily: 'Poppins',
                          fontWeight: FontWeight.w300,

                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 13),

              // Sign Up Button
              ElevatedButton(
                onPressed: _isButtonEnabled ? _handleSignUp : null,
                style: ElevatedButton.styleFrom(
                  backgroundColor: _isButtonEnabled ? _primaryColor : Colors.grey,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 120,
                    vertical: 14,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                child: _isLoading
                    ? const SizedBox(
                  height: 20,
                  width: 20,
                  child: CircularProgressIndicator(
                    color: Colors.white,
                    strokeWidth: 2,
                  ),
                )
                    : const Text(
                  "Sign Up",
                  style: TextStyle(
                    color: Colors.white,
                    fontFamily: 'Poppins',
                    fontWeight: FontWeight.w500,
                    fontSize: 16,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showTermsDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Terms and Conditions'),
        content: const SingleChildScrollView(
          child: Text(
            'Please read our terms and conditions carefully.\n\n'
                '1. You must be 18 years or older to use this app.\n\n'
                '2. All information provided must be accurate.\n\n'
                '3. Your data will be handled according to our privacy policy.\n\n'
                '4. You agree not to misuse the app or its features.\n\n'
                '5. We reserve the right to terminate accounts that violate terms.\n\n'
                'By checking the box, you agree to these terms.',
            style: TextStyle(fontSize: 14),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Future<void> _handleSignUp() async {
    final email = _emailController.text.trim();

    setState(() {
      _isLoading = true;
    });

    // Final validation before sending
    if (!_isValidEmail(email)) {
      if (mounted) {
        setState(() {
          _emailError = 'Please enter a valid email address';
          _isLoading = false;
        });
      }
      return;
    }

    if (!_isValidPassword(_passwordController.text)) {
      if (mounted) {
        setState(() {
          _passwordError = 'Password must be at least 6 characters with letters and numbers';
          _isLoading = false;
        });
      }
      return;
    }

    debugPrint('📧 Sending OTP to: $email');
    debugPrint('🔐 OTP Code: $otpCode');

    Map<String, dynamic> templateParams = {
      'name': widget.username,
      'email': email,
      'message': otpCode,
    };

    try {
      await emailjs.send(
        'service_7yhjxvg',
        'template_66yihk3',
        templateParams,
        const emailjs.Options(
          publicKey: 'FjbpWqPaNlRVTl0tE',
          privateKey: 'cM4Qmp_XYFBJVfno-RZpX',
        ),
      );

      if (!mounted) return;

      debugPrint('✅ OTP email sent successfully!');

      if (mounted) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => SignUpOTPScreen(
              email: email,
              username: widget.username,
              phoneNumber: widget.phoneNumber,
              gender: widget.gender,
              password: _passwordController.text,
              otpCode: otpCode,
            ),
          ),
        );
      }
    } catch (error) {
      if (!mounted) return;

      debugPrint('❌ Error sending email: $error');

      if (mounted) {
        setState(() {
          _isLoading = false;
        });

        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Error'),
            content: Text(
              'Failed to send confirmation email.\n\nError: ${error.toString()}\n\nPlease check your internet connection and try again.',
            ),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.of(context).pop();
                },
                child: const Text('OK'),
              ),
            ],
          ),
        );
      }
    } finally {
      if (mounted && _isLoading) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }
}