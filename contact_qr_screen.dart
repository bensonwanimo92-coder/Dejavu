import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

class ContactQrScreen extends StatefulWidget {
  const ContactQrScreen({super.key});
  @override
  State<ContactQrScreen> createState() => _ContactQrScreenState();
}

class _ContactQrScreenState extends State<ContactQrScreen> {
  String? username;
  bool loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid != null) {
      try {
        final doc = await FirebaseFirestore.instance.collection('users').doc(uid).get();
        username = (doc.data()?['username'] as String?)?.trim();
      } catch (_) {}
    }
    if (mounted) setState(() => loading = false);
  }

  void _message(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _scan() async {
    final scanned = await Navigator.push<String>(
      context,
      MaterialPageRoute(builder: (_) => const _Scanner()),
    );
    if (!mounted || scanned == null) return;
    final handle = scanned.trim().replaceFirst(RegExp(r'^@'), '').toLowerCase();
    if (!RegExp(r'^[a-z0-9_]{3,24}$').hasMatch(handle)) {
      _message('This QR code is not a De~javu username.');
      return;
    }
    try {
      final result = await FirebaseFunctions.instance
          .httpsCallable('lookupUsername')
          .call({'username': handle});
      final data = Map<String, dynamic>.from(result.data as Map);
      if (data['found'] != true || data['uid'] is! String) {
        _message('De~javu user not found.');
        return;
      }
      final target = data['uid'] as String;
      if (target == FirebaseAuth.instance.currentUser?.uid) {
        _message('That is your own QR code.');
        return;
      }
      await FirebaseFunctions.instance
          .httpsCallable('addContactByUid')
          .call({'contactUid': target});
      if (mounted) _message('Contact @${data['username'] ?? handle} added!');
    } catch (_) {
      if (mounted) _message('Unable to add contact. They may already be added or blocked.');
    }
  }

  @override
  Widget build(BuildContext context) {
    Widget content;
    if (loading) {
      content = const CircularProgressIndicator();
    } else {
      content = Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.qr_code_2, size: 54),
            const SizedBox(height: 12),
            const Text('Your De~javu QR',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            if (username != null && username!.isNotEmpty) ...[
              const SizedBox(height: 18),
              QrImageView(data: username!, size: 230),
              Text('@$username', style: const TextStyle(fontSize: 18)),
            ] else
              const Padding(
                padding: EdgeInsets.all(12),
                child: Text('Set a username in your profile to generate your QR code.'),
              ),
            const SizedBox(height: 28),
            FilledButton.icon(
              onPressed: _scan,
              icon: const Icon(Icons.qr_code_scanner),
              label: const Text('Scan someone’s QR'),
            ),
          ],
        ),
      );
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Add contacts by QR')),
      body: Center(child: content),
    );
  }
}

class _Scanner extends StatefulWidget {
  const _Scanner();
  @override
  State<_Scanner> createState() => _ScannerState();
}

class _ScannerState extends State<_Scanner> {
  bool done = false;
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Scan De~javu QR')),
      body: MobileScanner(
        onDetect: (capture) {
          if (done) return;
          final raw = capture.barcodes.isEmpty ? null : capture.barcodes.first.rawValue;
          if (raw == null) return;
          done = true;
          Navigator.pop(context, raw);
        },
      ),
    );
  }
}
