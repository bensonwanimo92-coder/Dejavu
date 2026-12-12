import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import 'services/spark_app.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: const FirebaseOptions(
      apiKey: 'AIzaSyCT4YPv8fPrel57orbqKflo_WUG_apaEwc',
      appId: '1:943074147045:android:99f2a4d65febb114cab20c',
      messagingSenderId: '943074147045',
      projectId: 'dejavu-94bc5',
    ),
  );

  // Firestore's Android persistence cache keeps reads and queued writes
  // available across temporary network loss. The SDK syncs pending writes
  // automatically when connectivity returns.
  FirebaseFirestore.instance.settings = const Settings(
    persistenceEnabled: true,
    cacheSizeBytes: Settings.CACHE_SIZE_UNLIMITED,
  );

  runApp(const DeJavuApp());
}

class DeJavuApp extends StatelessWidget {
  const DeJavuApp({super.key});

  static const navy = Color(0xFF0A1A2F);
  static const cyan = Color(0xFF4DD0E1);

  @override
  Widget build(BuildContext context) {
    final scheme = ColorScheme.fromSeed(
      seedColor: cyan,
      brightness: Brightness.dark,
      surface: const Color(0xFF11243B),
    );
    return MaterialApp(
      title: 'De~javu',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        colorScheme: scheme.copyWith(
          primary: cyan,
          secondary: cyan,
          surface: const Color(0xFF11243B),
        ),
        scaffoldBackgroundColor: navy,
        appBarTheme: const AppBarTheme(
          backgroundColor: navy,
          foregroundColor: Colors.white,
          elevation: 0,
          centerTitle: false,
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: const Color(0xFF142A43),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide.none,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide(color: Colors.white.withOpacity(.06)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: cyan),
          ),
        ),
        cardTheme: CardTheme(
          color: const Color(0xFF11243B),
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: BorderSide(color: Colors.white.withOpacity(.05)),
          ),
        ),
      ),
      home: const AuthGate(),
    );
  }
}
