import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'sign_in_screen.dart';
import 'home_screen.dart';
import 'profile_setup_screen.dart';

class AuthGate extends StatefulWidget {
  const AuthGate({super.key});
  @override
  State<AuthGate> createState() => _AuthGateState();
}
class _AuthGateState extends State<AuthGate> {
  int _intro = 0;
  @override
  void initState() { super.initState(); _playIntro(); }
  Future<void> _playIntro() async {
    await Future.delayed(const Duration(milliseconds: 1800));
    if (!mounted) return;
    setState(() => _intro = 1);
    await Future.delayed(const Duration(milliseconds: 1800));
    if (!mounted) return;
    setState(() => _intro = 2);
  }
  @override
  Widget build(BuildContext context) {
    if (_intro < 2) return _SplashPage(second: _intro == 1);
    return const _AuthGateContent();
  }
}
class _SplashPage extends StatelessWidget {
  const _SplashPage({required this.second});
  final bool second;
  @override
  Widget build(BuildContext context) {
    const navy = Color(0xff081321), cyan = Color(0xff13c6d8);
    return Scaffold(
      backgroundColor: navy,
      body: AnimatedSwitcher(duration: const Duration(milliseconds: 650), child: Center(
        key: ValueKey(second),
        child: Padding(padding: const EdgeInsets.symmetric(horizontal: 30),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(width: 112, height: 112,
              decoration: BoxDecoration(borderRadius: BorderRadius.circular(32), color: const Color(0xff10263b),
                boxShadow: [BoxShadow(color: cyan.withValues(alpha: .30), blurRadius: 34)], border: Border.all(color: cyan.withValues(alpha: .45))),
              child: const Icon(Icons.bolt_rounded, size: 74, color: cyan)),
            const SizedBox(height: 26),
            const Text('De~javu', style: TextStyle(fontSize: 36, fontWeight: FontWeight.bold, letterSpacing: 1.2, color: Colors.white)),
            const SizedBox(height: 22),
            Text(second ? 'Your conversations.\nYour connections. Your moment.' : 'A new way to stay connected.',
              textAlign: TextAlign.center, style: TextStyle(fontSize: second ? 20 : 16, height: 1.5, color: second ? cyan : Colors.white70)),
            const SizedBox(height: 28),
            const SizedBox(width: 36, height: 36, child: CircularProgressIndicator(strokeWidth: 2, color: cyan)),
          ]))),
    ));
  }
}
class _AuthGateContent extends StatelessWidget {
  const _AuthGateContent();
  @override
  Widget build(BuildContext context) => StreamBuilder<User?>(
    stream: FirebaseAuth.instance.authStateChanges(), builder: (context, auth) {
      if (auth.connectionState == ConnectionState.waiting) return const Scaffold(body: Center(child: CircularProgressIndicator()));
      final user = auth.data;
      if (user == null) return const SignInScreen();
      return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance.collection('users').doc(user.uid).snapshots(), builder: (context, profile) {
          if (profile.connectionState == ConnectionState.waiting) return const Scaffold(body: Center(child: CircularProgressIndicator()));
          final data = profile.data?.data() ?? {};
          final username = data['username'], display = data['displayName'];
          if (username is! String || username.isEmpty || display is! String || display.trim().isEmpty) return const ProfileSetupScreen();
          return const HomeScreen();
        });
    });
}
