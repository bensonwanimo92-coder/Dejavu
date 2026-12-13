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
    const purple = Color(0xFF673DE6);
    const blue = Color(0xFF4778F5);
    const canvas = Color(0xFFFBF9FF);
    final scheme = ColorScheme.fromSeed(
      seedColor: purple,
      brightness: Brightness.light,
      surface: Colors.white,
    );
    return MaterialApp(
      title: 'Dejavu',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.light,
        colorScheme: scheme.copyWith(
          primary: purple,
          secondary: blue,
          surface: Colors.white,
          onSurface: const Color(0xFF202033),
        ),
        scaffoldBackgroundColor: canvas,
        appBarTheme: const AppBarTheme(
          backgroundColor: purple,
          foregroundColor: Colors.white,
          elevation: 0,
          centerTitle: false,
        ),
        cardTheme: CardThemeData(
          color: Colors.white,
          elevation: 1,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: const Color(0xFFEDE8FF),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide.none,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide.none,
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: purple, width: 1.5),
          ),
        ),
      ),
      home: const AuthGate(),
    );
  }
}
