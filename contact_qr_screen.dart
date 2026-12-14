import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:permission_handler/permission_handler.dart';

const _qrPurple = Color(0xFF673DE6);

class ContactQrScreen extends StatefulWidget {
  const ContactQrScreen({super.key});
  @override
  State<ContactQrScreen> createState() => _ContactQrScreenState();
}

class _ContactQrScreenState extends State<ContactQrScreen> {
  String? username;
  bool loading = true;

  @override
  void initState() { super.initState(); _load(); }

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

  String? _usernameFromQr(String value) {
    final raw = value.trim();
    final uri = Uri.tryParse(raw);
    var candidate = raw;
    if (uri != null && uri.hasScheme) {
      if (uri.scheme == 'dejavu' && uri.host == 'user') {
        candidate = uri.pathSegments.isEmpty ? '' : uri.pathSegments.first;
      } else if (uri.host == 'dejavu.app' || uri.host == 'www.dejavu.app') {
        candidate = uri.pathSegments.isEmpty ? '' : uri.pathSegments.last;
      } else {
        return null;
      }
    }
    candidate = candidate.trim().replaceFirst(RegExp(r'^@'), '').toLowerCase();
    return RegExp(r'^[a-z0-9_]{3,24}$').hasMatch(candidate) ? candidate : null;
  }

  Future<void> _scan() async {
    final scanned = await Navigator.push<String>(
      context, MaterialPageRoute(builder: (_) => const _Scanner()),
    );
    if (!mounted || scanned == null) return;
    final handle = _usernameFromQr(scanned);
    if (handle == null) {
      _message('This QR code is not a valid De~javu profile code.');
      return;
    }
    try {
      final result = await FirebaseFunctions.instance.httpsCallable('lookupUsername').call({'username': handle});
      final data = Map<String, dynamic>.from(result.data as Map);
      if (data['found'] != true || data['uid'] is! String) {
        _message('No De~javu account was found for @$handle.');
        return;
      }
      final target = data['uid'] as String;
      if (target == FirebaseAuth.instance.currentUser?.uid) {
        _message('That is your own QR code.');
        return;
      }
      await FirebaseFunctions.instance.httpsCallable('addContactByUid').call({'contactUid': target});
      if (mounted) _message('Contact @${data['username'] ?? handle} added successfully.');
    } on FirebaseFunctionsException catch (error) {
      if (!mounted) return;
      final message = switch (error.code) {
        'already-exists' => 'This person is already in your contacts.',
        'not-found' => 'That De~javu account no longer exists.',
        'permission-denied' => 'This contact cannot be added because one account has blocked the other.',
        'unauthenticated' => 'Please sign in again before adding contacts.',
        'unavailable' => 'The contact service is temporarily unavailable. Try again.',
        _ => error.message ?? 'Could not add this contact (${error.code}).',
      };
      _message(message);
    } catch (error) {
      if (mounted) _message('Could not add contact: $error');
    }
  }

  @override
  Widget build(BuildContext context) {
    final content = loading
        ? const CircularProgressIndicator(color: _qrPurple)
        : Padding(
            padding: const EdgeInsets.all(24),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              const Icon(Icons.qr_code_2, size: 54, color: _qrPurple),
              const SizedBox(height: 12),
              const Text('Your De~javu QR', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
              if (username != null && username!.isNotEmpty) ...[
                const SizedBox(height: 18),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
                  child: QrImageView(data: '@$username', size: 230, version: QrVersions.auto,
                    errorCorrectionLevel: QrErrorCorrectLevel.M),
                ),
                const SizedBox(height: 8),
                Text('@$username', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
                const Text('Let another De~javu user scan this code.', style: TextStyle(color: Colors.black54)),
              ] else
                const Padding(padding: EdgeInsets.all(12), child: Text('Set a username in your profile to generate your QR code.')),
              const SizedBox(height: 28),
              FilledButton.icon(
                onPressed: _scan,
                style: FilledButton.styleFrom(backgroundColor: _qrPurple),
                icon: const Icon(Icons.qr_code_scanner),
                label: const Text('Scan someone’s QR'),
              ),
            ]),
          );
    return Scaffold(appBar: AppBar(title: const Text('Add contacts by QR')), body: Center(child: content));
  }
}

class _Scanner extends StatefulWidget {
  const _Scanner();
  @override
  State<_Scanner> createState() => _ScannerState();
}

class _ScannerState extends State<_Scanner> {
  late final MobileScannerController _controller;
  bool _done = false;
  bool _permissionReady = false;
  bool _permissionDenied = false;

  @override
  void initState() {
    super.initState();
    _controller = MobileScannerController(
      facing: CameraFacing.back,
      detectionSpeed: DetectionSpeed.noDuplicates,
      formats: const [BarcodeFormat.qrCode],
      torchEnabled: false,
      returnImage: false,
      autoStart: false,
    );
    _requestCameraPermission();
  }

  Future<void> _requestCameraPermission() async {
    var status = await Permission.camera.status;
    if (!status.isGranted) status = await Permission.camera.request();
    if (!mounted) return;
    if (status.isGranted) {
      try {
        await _controller.start();
        if (mounted) setState(() { _permissionReady = true; _permissionDenied = false; });
      } catch (_) {
        if (mounted) setState(() { _permissionReady = false; _permissionDenied = true; });
      }
    } else {
      setState(() { _permissionReady = false; _permissionDenied = true; });
    }
  }

  @override
  void dispose() { _controller.dispose(); super.dispose(); }

  void _onDetect(BarcodeCapture capture) {
    if (_done) return;
    for (final barcode in capture.barcodes) {
      final value = barcode.rawValue?.trim();
      if (value == null || value.isEmpty) continue;
      _done = true;
      Navigator.of(context).pop(value);
      return;
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Colors.black,
    appBar: AppBar(
      title: const Text('Scan De~javu QR'),
      backgroundColor: _qrPurple,
      foregroundColor: Colors.white,
      actions: [
        ValueListenableBuilder<MobileScannerState>(
          valueListenable: _controller,
          builder: (context, state, _) => IconButton(
            tooltip: state.torchState == TorchState.on ? 'Turn flash off' : 'Turn flash on',
            onPressed: () => _controller.toggleTorch(),
            icon: Icon(state.torchState == TorchState.on ? Icons.flash_on : Icons.flash_off),
          ),
        ),
        IconButton(tooltip: 'Switch camera', onPressed: () => _controller.switchCamera(),
          icon: const Icon(Icons.cameraswitch)),
      ],
    ),
    body: !_permissionReady
      ? Center(child: Padding(padding: const EdgeInsets.all(24), child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(_permissionDenied ? Icons.no_photography_outlined : Icons.camera_alt_outlined, size: 52),
          const SizedBox(height: 12),
          Text(_permissionDenied ? 'Camera permission is required to scan contacts.' : 'Preparing camera…', textAlign: TextAlign.center),
          const SizedBox(height: 12),
          if (_permissionDenied) ...[
            FilledButton(onPressed: _requestCameraPermission, child: const Text('Try permission again')),
            TextButton(onPressed: openAppSettings, child: const Text('Open Android app settings')),
          ] else const CircularProgressIndicator(),
        ])))
      : Stack(fit: StackFit.expand, children: [
      MobileScanner(
        controller: _controller,
        onDetect: _onDetect,
        errorBuilder: (context, error, child) => Center(
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              const Icon(Icons.no_photography_outlined, color: Colors.white, size: 54),
              const SizedBox(height: 16),
              const Text('Camera unavailable', style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              Text(
                error.errorCode == MobileScannerErrorCode.permissionDenied
                  ? 'Allow De~javu to use the camera in Android Settings, then reopen the scanner.'
                  : 'Check that your camera is available and not being used by another app.\n${error.errorCode.name}',
                textAlign: TextAlign.center, style: const TextStyle(color: Colors.white70)),
              const SizedBox(height: 18),
              OutlinedButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Go back')),
            ]),
          ),
        ),
      ),
      IgnorePointer(child: Center(child: Container(
        width: 260, height: 260,
        decoration: BoxDecoration(border: Border.all(color: Colors.white, width: 3),
          borderRadius: BorderRadius.circular(24)),
      ))),
      Positioned(left: 24, right: 24, bottom: 34, child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
        decoration: BoxDecoration(color: Colors.black.withOpacity(0.62), borderRadius: BorderRadius.circular(16)),
        child: const Text('Place the QR code inside the frame. Keep your phone steady and make sure the code is well lit.',
          textAlign: TextAlign.center, style: TextStyle(color: Colors.white, fontSize: 14)),
      )),
    ]),
  );
}
