import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'signup_screen2.dart';
import 'login_info_screen.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      debugShowCheckedModeBanner: false,
      home: SignUpScreen1(),
    );
  }
}

class SignUpScreen1 extends StatefulWidget {
  const SignUpScreen1({super.key});

  @override
  State<SignUpScreen1> createState() => _SignUpScreen1State();
}

class _SignUpScreen1State extends State<SignUpScreen1> {
  final TextEditingController _usernameController = TextEditingController();
  final TextEditingController _phoneNumberController = TextEditingController();

  String? _selectedGender;
  IconData _genderIcon = Icons.female;

  bool _isUsernameField = false;
  bool _isPhoneNumberField = false;
  bool _isGenderField = false;
  bool _isCheckingPhone = false;

  final FocusNode _usernameFocusNode = FocusNode();
  final FocusNode _phoneNumberFocusNode = FocusNode();
  final FocusNode _genderFocusNode = FocusNode();

  static const Color _primaryColor = Color(0xFFD20451);

  bool get _isButtonEnabled =>
      _isUsernameField && _isPhoneNumberField && _isGenderField;

  @override
  void initState() {
    super.initState();

    _usernameController.addListener(_updateFields);
    _phoneNumberController.addListener(_updateFields);

    _usernameFocusNode.addListener(() => setState(() {}));
    _phoneNumberFocusNode.addListener(() => setState(() {}));
    _genderFocusNode.addListener(() => setState(() {}));
  }

  void _updateFields() {
    setState(() {
      _isUsernameField = _usernameController.text.trim().isNotEmpty;
      _isPhoneNumberField = _phoneNumberController.text.trim().isNotEmpty;
    });
  }

  void _updateGenderField(String? newValue) {
    setState(() {
      _selectedGender = newValue;
      _isGenderField = newValue != null;

      if (newValue == 'Male') {
        _genderIcon = Icons.male;
      } else if (newValue == 'Female') {
        _genderIcon = Icons.female;
      } else {
        _genderIcon = Icons.transgender;
      }
    });
  }

  @override
  void dispose() {
    _usernameController.dispose();
    _phoneNumberController.dispose();

    _usernameFocusNode.dispose();
    _phoneNumberFocusNode.dispose();
    _genderFocusNode.dispose();

    super.dispose();
  }

  /// ⚡ FAST VERSION (NO SLOW QUERY)
  /// Best practice: use document id = phone number
  Future<bool> _isPhoneNumberExists(String phoneNumber) async {
    try {
      setState(() => _isCheckingPhone = true);

      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(phoneNumber) // 🔥 FAST LOOKUP
          .get();

      if (!mounted) return false;

      setState(() => _isCheckingPhone = false);

      return doc.exists;
    } catch (e) {
      if (mounted) {
        setState(() => _isCheckingPhone = false);
      }
      return false;
    }
  }

  void _checkAndProceed() async {
    final phoneNumber = _phoneNumberController.text.trim();

    if (phoneNumber.isEmpty) return;

    final exists = await _isPhoneNumberExists(phoneNumber);

    if (!mounted) return;

    if (exists) {
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Phone Number In Use'),
          content: const Text(
            'The phone number you entered is already registered.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('OK'),
            ),
          ],
        ),
      );
    } else {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => SignUpScreen2(
            username: _usernameController.text.trim(),
            phoneNumber: phoneNumber,
            gender: _selectedGender ?? 'Not specified',
          ),
        ),
      );
    }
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
              Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.arrow_back_ios_new),
                    onPressed: () {
                      Navigator.pushReplacement(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const LoginInfoScreen(),
                        ),
                      );
                    },
                  ),
                ],
              ),

              SvgPicture.asset('assets/logos/logo.svg', height: 60),
              const SizedBox(height: 30),

              SvgPicture.asset('assets/illustrations/login1.svg', height: 45),
              const SizedBox(height: 30),

              const Text(
                'User Information',
                style: TextStyle(
                  fontSize: 24,
                  fontFamily: 'Poppins',
                  fontWeight: FontWeight.w600,
                ),
              ),

              const SizedBox(height: 10),

              const Text(
                'Please fill up some basic information and we can set up your account on SafeGuardHer!',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13,
                  fontFamily: 'Poppins',
                  fontWeight: FontWeight.w300,
                ),
              ),

              const SizedBox(height: 20),

              const Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Username',
                  style: TextStyle(
                    fontSize: 13,
                    fontFamily: 'Poppins',
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),

              const SizedBox(height: 8),

              TextField(
                controller: _usernameController,
                focusNode: _usernameFocusNode,
                decoration: InputDecoration(
                  hintText: 'Enter your username',
                  prefixIcon: Icon(
                    Icons.person,
                    color: _usernameFocusNode.hasFocus
                        ? _primaryColor
                        : Colors.grey,
                  ),
                  filled: true,
                  fillColor: Colors.white,
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: const BorderSide(color: Colors.grey),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: const BorderSide(
                      color: _primaryColor,
                      width: 1.5,
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 20),

              const Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Phone Number',
                  style: TextStyle(
                    fontSize: 13,
                    fontFamily: 'Poppins',
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),

              const SizedBox(height: 8),

              TextField(
                controller: _phoneNumberController,
                focusNode: _phoneNumberFocusNode,
                keyboardType: TextInputType.phone,
                decoration: InputDecoration(
                  hintText: 'Enter your phone number',
                  prefixIcon: Icon(
                    Icons.phone_android,
                    color: _phoneNumberFocusNode.hasFocus
                        ? _primaryColor
                        : Colors.grey,
                  ),
                  filled: true,
                  fillColor: Colors.white,
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: const BorderSide(color: Colors.grey),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: const BorderSide(
                      color: _primaryColor,
                      width: 1.5,
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 20),

              const Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Gender',
                  style: TextStyle(
                    fontSize: 13,
                    fontFamily: 'Poppins',
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),

              const SizedBox(height: 8),

              DropdownButtonFormField<String>(
                value: _selectedGender,
                focusNode: _genderFocusNode,
                decoration: InputDecoration(
                  prefixIcon: Icon(
                    _genderIcon,
                    color: _genderFocusNode.hasFocus
                        ? _primaryColor
                        : Colors.grey,
                  ),
                  filled: true,
                  fillColor: Colors.white,
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: const BorderSide(color: Colors.grey),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: const BorderSide(
                      color: _primaryColor,
                      width: 1.5,
                    ),
                  ),
                ),
                items: const [
                  DropdownMenuItem(value: 'Male', child: Text('Male')),
                  DropdownMenuItem(value: 'Female', child: Text('Female')),
                  DropdownMenuItem(value: 'Others', child: Text('Others')),
                ],
                onChanged: _updateGenderField,
              ),

              const SizedBox(height: 35),

              ElevatedButton(
                onPressed:
                _isButtonEnabled && !_isCheckingPhone
                    ? _checkAndProceed
                    : null,
                style: ElevatedButton.styleFrom(
                  backgroundColor:
                  _isButtonEnabled ? _primaryColor : Colors.grey,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 110,
                    vertical: 14,
                  ),
                ),
                child:
                _isCheckingPhone
                    ? const SizedBox(
                  height: 20,
                  width: 20,
                  child: CircularProgressIndicator(
                    color: Colors.white,
                    strokeWidth: 2,
                  ),
                )
                    : const Text(
                  "Continue",
                  style: TextStyle(
                    color: Colors.white,
                    fontFamily: 'Poppins',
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