import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';

/// Report intake is server-authoritative; the callable verifies chat membership,
/// target identity and reported-message consistency before storing the report.
class ReportService {
  ReportService({FirebaseFunctions? functions, FirebaseAuth? auth})
      : _functions = functions ?? FirebaseFunctions.instance,
        _auth = auth ?? FirebaseAuth.instance;
  final FirebaseFunctions _functions;
  final FirebaseAuth _auth;

  Future<void> submit({required String targetUid, required String reason,
      String? conversationId, String? messageId, String? details}) async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) throw StateError('Sign in first');
    if (targetUid.trim().isEmpty || targetUid == uid) throw ArgumentError('Invalid report target');
    const allowed = {'spam', 'harassment', 'impersonation', 'scam', 'other'};
    if (!allowed.contains(reason)) throw ArgumentError('Invalid report reason');
    final cleanDetails = details?.trim() ?? '';
    if (cleanDetails.length > 1000) throw ArgumentError('Details too long');
    await _functions.httpsCallable('submitMessageReport').call({
      'targetUid': targetUid.trim(), 'reason': reason, 'details': cleanDetails,
      'conversationId': conversationId, 'messageId': messageId,
    });
  }
}
