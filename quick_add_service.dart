import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';

/// Quick-add flow: QR payloads contain a short-lived signed invite token,
/// not a raw UID or email. Token verification and contact creation are server-side.
class QuickAddService {
  QuickAddService({FirebaseFunctions? functions}) : _functions = functions ?? FirebaseFunctions.instance;
  final FirebaseFunctions _functions;

  String get _uid => FirebaseAuth.instance.currentUser?.uid ?? (throw StateError('Sign in first'));

  Future<String> createQrInvite({Duration lifetime = const Duration(minutes: 10)}) async {
    if (_uid.isEmpty) throw StateError('Sign in first');
    final minutes = lifetime.inMinutes.clamp(1, 30);
    final result = await _functions.httpsCallable('createQuickAddInvite').call({'minutes': minutes});
    final data = Map<String, dynamic>.from(result.data as Map);
    final token = data['token'];
    if (token is! String || token.isEmpty) throw StateError('Invite could not be created');
    return token;
  }

  Future<Map<String, dynamic>> scanPayloadAndAdd(String payload) async {
    final cleaned = payload.trim();
    if (cleaned.isEmpty || cleaned.length > 2048) throw ArgumentError('Invalid QR payload');
    final result = await _functions.httpsCallable('acceptQuickAddInvite').call({'token': cleaned});
    return Map<String, dynamic>.from(result.data as Map);
  }
}
