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
    debugPrint('De~javu Firebase startup failed: $error');
    debugPrintStack(stackTrace: stackTrace);
    runApp(FirebaseStartupFailure(
      message: error.toString(),
      onRetry: main,
    ));
  }
}

class FirebaseStartupFailure extends StatelessWidget {
  const FirebaseStartupFailure({
    super.key,
    required this.message,
    required this.onRetry,
  });

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          brightness: Brightness.dark,
          colorScheme: ColorScheme.fromSeed(
            seedColor: const Color(0xffef6c00),
            brightness: Brightness.light,
          ),
          scaffoldBackgroundColor: const Color(0xfffafafa),
          useMaterial3: true,
        ),
        home: Scaffold(
          body: SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(28),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.bolt_rounded,
                        size: 72, color: Color(0xff13c6d8)),
                    const SizedBox(height: 16),
                    const Text('De~javu could not connect',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            fontSize: 24, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 12),
                    const Text(
                      'The app started, but its secure services did not initialize. Check your internet connection and try again.',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 18),
                    SelectableText(message,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                            color: Colors.orangeAccent, fontSize: 12)),
                    const SizedBox(height: 22),
                    FilledButton.icon(
                      onPressed: onRetry,
                      icon: const Icon(Icons.refresh),
                      label: const Text('Try again'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
}

class DeJavuApp extends StatelessWidget {
  const DeJavuApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'De~javu',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(
            seedColor: const Color(0xffef6c00),
            brightness: Brightness.light,
          ).copyWith(primary: const Color(0xffef6c00), secondary: const Color(0xff1565c0), error: const Color(0xffc62828)),
          scaffoldBackgroundColor: const Color(0xfffafafa),
          useMaterial3: true,
        ),
        home: const AuthGate(),
      );
}
