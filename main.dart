import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'screens/auth_gate.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await Firebase.initializeApp(
      options: const FirebaseOptions(
        apiKey: 'AIzaSyCT4YPv8fPrel57orbqKflo_WUG_apaEwc',
        appId: '1:943074147045:android:99f2a4d65febb114cab20c',
        messagingSenderId: '943074147045',
        projectId: 'dejavu-94bc5',
        storageBucket: 'dejavu-94bc5.firebasestorage.app',
      ),
    );
    runApp(const DeJavuApp());
  } catch (error, stackTrace) {
    debugPrint('Dejavu startup failed: $error');
    debugPrintStack(stackTrace: stackTrace);
    runApp(const _StartupFailure());
  }
}

class DeJavuApp extends StatelessWidget {
  const DeJavuApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Dejavu',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      scaffoldBackgroundColor: const Color(0xFFF8F6EE),
      colorScheme: ColorScheme.fromSeed(
        seedColor: const Color(0xFF205D3B),
        brightness: Brightness.light,
        surface: const Color(0xFFF8F6EE),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Color(0xFFF8F6EE),
        foregroundColor: Color(0xFF203B2C),
        elevation: 0,
        centerTitle: false,
      ),
      cardTheme: const CardThemeData(
        color: Colors.white,
        elevation: 0,
        margin: EdgeInsets.symmetric(vertical: 5),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
      ),
    ),
    home: const AuthGate(),
  );
}

class _StartupFailure extends StatelessWidget {
  const _StartupFailure();
  @override
  Widget build(BuildContext context) => MaterialApp(
    theme: ThemeData.light(),
    home: Scaffold(
      backgroundColor: const Color(0xFFF8F6EE),
      body: Center(child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Icon(Icons.eco_outlined, size: 64, color: Color(0xFF205D3B)),
          const SizedBox(height: 16),
          const Text('Dejavu could not connect', style: TextStyle(fontSize: 23, fontWeight: FontWeight.bold)),
          const SizedBox(height: 10),
          const Text('Check your connection and reopen the app.', textAlign: TextAlign.center),
        ]),
      )),
    ),
  );
}
