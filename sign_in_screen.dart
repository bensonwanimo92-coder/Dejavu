import 'dart:async';

import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

class SignInScreen extends StatefulWidget {
  const SignInScreen({super.key});

  @override
  State<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends State<SignInScreen> {
  final email = TextEditingController();
  final password = TextEditingController();
  bool create = false;
  bool busy = false;
  String? error;

  Future<void> submit() async {
    final address = email.text.trim();
    if (address.isEmpty || password.text.isEmpty) {
      setState(() => error = 'Enter your email and password.');
      return;
    }
    setState(() { busy = true; error = null; });
    try {
      final auth = FirebaseAuth.instance;
      if (create) {
        await auth.createUserWithEmailAndPassword(
          email: address, password: password.text,
        ).timeout(const Duration(seconds: 20));
      } else {
        await auth.signInWithEmailAndPassword(
          email: address, password: password.text,
        ).timeout(const Duration(seconds: 20));
      }
    } on TimeoutException {
      if (mounted) {
        setState(() => error = 'Firebase login is taking too long. Check your connection and try again.');
      }
    } on FirebaseAuthException catch (e) {
      if (mounted) {
        setState(() => error = switch (e.code) {
        'invalid-credential' || 'wrong-password' || 'user-not-found' =>
          'Email or password is incorrect.',
        'invalid-email' => 'Enter a valid email address.',
        'user-disabled' => 'This account has been disabled.',
        'too-many-requests' => 'Too many attempts. Wait a little, then try again.',
        'network-request-failed' => 'Network error. Check your internet connection.',
        'operation-not-allowed' => 'Email/password sign-in is not enabled in Firebase.',
        _ => e.message ?? 'Sign-in failed (${e.code}).',
        });
      }
    } catch (e) {
      if (mounted) setState(() => error = 'Could not sign in. Please try again.');
      debugPrint('Dejavu sign-in error: $e');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  void dispose() { email.dispose(); password.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(child: Center(child: SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const Icon(Icons.forum_rounded, size: 64, color: Color(0xff13c6d8)),
        const SizedBox(height: 12),
        const Text('De~javu', textAlign: TextAlign.center,
          style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold)),
        const Text('Every connection. A better experience.', textAlign: TextAlign.center),
        const SizedBox(height: 30),
        TextField(controller: email, keyboardType: TextInputType.emailAddress,
          autofillHints: const [AutofillHints.username, AutofillHints.email],
          decoration: const InputDecoration(labelText: 'Email', border: OutlineInputBorder())),
        const SizedBox(height: 12),
        TextField(controller: password, obscureText: true,
          autofillHints: const [AutofillHints.password],
          onSubmitted: (_) { if (!busy) submit(); },
          decoration: const InputDecoration(labelText: 'Password', border: OutlineInputBorder())),
        if (error != null) Padding(padding: const EdgeInsets.all(8),
          child: Text(error!, style: const TextStyle(color: Colors.redAccent))),
        const SizedBox(height: 16),
        FilledButton(onPressed: busy ? null : submit,
          child: Text(busy ? 'Connecting…' : create ? 'Create account' : 'Sign in')),
        TextButton(onPressed: busy ? null : () => setState(() { create = !create; error = null; }),
          child: Text(create ? 'Already have an account? Sign in' : 'New here? Create an account')),
        TextButton(
          onPressed: busy ? null : () async {
            final address = email.text.trim();
            if (address.isEmpty) {
              setState(() => error = 'Enter your email first to reset your password.');
              return;
            }
            try {
              await FirebaseAuth.instance.sendPasswordResetEmail(email: address)
                  .timeout(const Duration(seconds: 20));
              if (mounted) setState(() => error = 'Password reset email sent. Check your inbox.');
            } on FirebaseAuthException catch (e) {
              if (mounted) setState(() => error = e.message ?? 'Password reset failed.');
            } on TimeoutException {
              if (mounted) setState(() => error = 'Password reset timed out. Try again.');
            }
          },
          child: const Text('Reset password')),
      ]),
    ))),
  );
}
