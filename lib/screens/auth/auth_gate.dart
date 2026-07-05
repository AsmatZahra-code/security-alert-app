import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';


import '../home/home_screen.dart';
import 'login_screen.dart';

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {

        /// 🔄 Loading state
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        /// 🔥 USER LOGGED IN → HOME
        if (snapshot.hasData) {
          return const HomeScreen();
        }

        /// 🚪 USER NOT LOGGED IN → LOGIN
        return const LoginScreen();
      },
    );
  }
}