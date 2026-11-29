import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'screens/auth_gate.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(); // Android config is supplied by google-services.json.
  runApp(const DeJavuApp());
}

class DeJavuApp extends StatelessWidget {
  const DeJavuApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'De~javu', debugShowCheckedModeBanner: false,
    theme: ThemeData(colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xff13c6d8), brightness: Brightness.dark), scaffoldBackgroundColor: const Color(0xff081321), useMaterial3: true),
    home: const AuthGate(),
  );
}
