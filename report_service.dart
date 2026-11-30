import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

/// Report intake stored directly in Firestore and validated by security rules.
class ReportService {
  ReportService({FirebaseFirestore? firestore, FirebaseAuth? auth})
      : _db = firestore ?? FirebaseFirestore.instance, _auth = auth ?? FirebaseAuth.instance;
  final FirebaseFirestore _db; final FirebaseAuth _auth;
  Future<void> submit({required String targetUid, required String reason, String? conversationId, String? messageId, String? details}) async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) throw StateError('Sign in first');
    if (targetUid.trim().isEmpty || targetUid == uid) throw ArgumentError('Invalid report target');
    const allowed = {'spam','harassment','impersonation','scam','other'};
    if (!allowed.contains(reason)) throw ArgumentError('Invalid report reason');
    final cleanDetails = details?.trim() ?? '';
    if (cleanDetails.length > 1000) throw ArgumentError('Details too long');
    await _db.collection('reports').add({'reporterUid':uid,'targetUid':targetUid.trim(),'reason':reason,'details':cleanDetails,'conversationId':conversationId,'messageId':messageId,'createdAt':FieldValue.serverTimestamp(),'status':'submitted'});
  }
}
