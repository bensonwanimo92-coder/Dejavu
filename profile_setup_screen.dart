import 'dart:async';
import 'package:flutter/material.dart';
import '../services/profile_service.dart';
import '../models/profile.dart';

class ProfileSetupScreen extends StatefulWidget {
  const ProfileSetupScreen({super.key});
  @override
  State<ProfileSetupScreen> createState() => _ProfileSetupScreenState();
}
class _ProfileSetupScreenState extends State<ProfileSetupScreen> {
  final name = TextEditingController(), username = TextEditingController(), bio = TextEditingController();
  Timer? _checkTimer;
  bool busy = false, checking = false;
  bool? available;
  String? error;

  void _checkUsername(String value) {
    _checkTimer?.cancel();
    final normalized = DeJavuProfile.normalizeUsername(value);
    setState(() { available = null; error = null; checking = false; });
    if (!DeJavuProfile.validUsername(normalized)) return;
    setState(() => checking = true);
    _checkTimer = Timer(const Duration(milliseconds: 350), () async {
      try {
        final result = await ProfileService().isUsernameAvailable(normalized);
        if (mounted && username.text == value) setState(() { available = result; checking = false; });
      } catch (e) {
        if (mounted) setState(() { checking = false; error = 'Could not check username: $e'; });
      }
    });
  }

  Future<void> submit() async {
    final n = name.text.trim(), u = DeJavuProfile.normalizeUsername(username.text);
    if (!DeJavuProfile.validDisplayName(n)) { setState(() => error = 'Enter a display name.'); return; }
    if (!DeJavuProfile.validUsername(u)) { setState(() => error = 'Username must be 3–24 characters.'); return; }
    setState(() { busy = true; error = null; });
    try {
      final service = ProfileService();
      if (!await service.isUsernameAvailable(u)) throw StateError('Username @$u is already taken.');
      await service.reserveUsername(u);
      await service.saveProfile(displayName: n, bio: bio.text);
      if (mounted) Navigator.of(context).maybePop(true);
    } catch (e) {
      if (mounted) setState(() => error = e.toString().replaceFirst('Bad state: ', '').replaceFirst('StateError: ', ''));
    } finally { if (mounted) setState(() => busy = false); }
  }

  @override
  void dispose() { _checkTimer?.cancel(); name.dispose(); username.dispose(); bio.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(child: Center(child: SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const Icon(Icons.bolt, size: 60, color: Color(0xff13c6d8)),
        const SizedBox(height: 10),
        const Text('Set up your De~javu identity', textAlign: TextAlign.center, style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        const Text('Choose a username so people can find you.', textAlign: TextAlign.center),
        const SizedBox(height: 24),
        TextField(controller: name, maxLength: 60, decoration: const InputDecoration(labelText: 'Display name')),
        const SizedBox(height: 12),
        TextField(controller: username, decoration: const InputDecoration(prefixText: '@', labelText: 'Username'),
          onChanged: (v) { final t = v.toLowerCase(); if (t != v) username.value = username.value.copyWith(text: t, selection: TextSelection.collapsed(offset: t.length)); _checkUsername(t); }),
        if (checking) const Text('Checking availability…'),
        if (available == true) const Text('✓ Username is available', style: TextStyle(color: Colors.greenAccent)),
        if (available == false) const Text('✕ Username is already taken', style: TextStyle(color: Colors.redAccent)),
        const SizedBox(height: 12),
        TextField(controller: bio, maxLength: 160, maxLines: 3, decoration: const InputDecoration(labelText: 'Bio (optional)')),
        if (error != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text(error!, style: const TextStyle(color: Colors.redAccent))),
        const SizedBox(height: 16),
        FilledButton(onPressed: busy || checking || available == false ? null : submit, child: Text(busy ? 'Saving…' : 'Finish setup')),
      ]),
    ))),
  );
}
