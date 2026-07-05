import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'firebase_options.dart';
import 'screens/splash/splash_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  FirebaseFirestore.instance.settings = const Settings(
    persistenceEnabled: true,
    cacheSizeBytes: Settings.CACHE_SIZE_UNLIMITED,
  );

  runApp(const ProviderScope(child: SafeStepApp()));
}

class SafeStepApp extends StatelessWidget {
  const SafeStepApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SafeStep',
      debugShowCheckedModeBanner: false,

      theme: ThemeData(
        fontFamily: 'Poppins',

        // 🔥 PRIMARY COLOR UPDATED
        primaryColor: const Color(0xFFD20451),

        // 🔥 GLOBAL COLOR SYSTEM
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFFD20451),
        ),

        // 🔥 CURSOR + TEXT SELECTION COLOR
        textSelectionTheme: const TextSelectionThemeData(
          cursorColor: Color(0xFFD20451),
          selectionColor: Color(0x33D20451),
          selectionHandleColor: Color(0xFFD20451),
        ),

        // 🔥 GLOBAL INPUT FIELD STYLE (FOCUS BORDER FIX)
        inputDecorationTheme: const InputDecorationTheme(
          focusedBorder: OutlineInputBorder(
            borderSide: BorderSide(
              color: Color(0xFFD20451),
              width: 1.5,
            ),
          ),
          enabledBorder: OutlineInputBorder(
            borderSide: BorderSide(
              color: Colors.grey,
              width: 1.0,
            ),
          ),
          errorBorder: OutlineInputBorder(
            borderSide: BorderSide(
              color: Colors.red,
              width: 1.0,
            ),
          ),
          focusedErrorBorder: OutlineInputBorder(
            borderSide: BorderSide(
              color: Colors.red,
              width: 1.5,
            ),
          ),
        ),
      ),

      home: const SplashScreen(),
    );
  }
}