import 'dart:io';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:uuid/uuid.dart';
import 'media_policy.dart';

/// Upload helper with progress/cancellation surface for media workflows.
/// MIME type must be derived from inspected content, not merely a file extension.
class MediaUploadService {
  MediaUploadService({FirebaseStorage? storage, FirebaseAuth? auth})
      : _storage = storage ?? FirebaseStorage.instance,
        _auth = auth ?? FirebaseAuth.instance;
  final FirebaseStorage _storage;
  final FirebaseAuth _auth;

  Future<MediaUploadResult> upload({
    required String conversationId,
    required File file,
    required String contentType,
    void Function(double progress)? onProgress,
  }) async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) throw StateError('Sign in to upload.');
    if (conversationId.trim().isEmpty) throw ArgumentError('Conversation is required.');
    if (!MediaPolicy.allowedType(contentType)) throw ArgumentError('File type is not supported.');
    final size = await file.length();
    if (size <= 0 || size > MediaPolicy.maxFor(contentType)) throw ArgumentError('File is empty or exceeds the allowed size.');
    final id = const Uuid().v4();
    final ref = _storage.ref('conversations/$conversationId/$uid/$id');
    final task = ref.putFile(file, SettableMetadata(contentType: contentType,
      customMetadata: {'uploaderUid': uid, 'conversationId': conversationId, 'mediaId': id}));
    final subscription = task.snapshotEvents.listen((snapshot) {
      if (snapshot.totalBytes > 0) onProgress?.call(snapshot.bytesTransferred / snapshot.totalBytes);
    });
    try {
      final snapshot = await task;
      if (snapshot.state != TaskState.success) throw StateError('Upload did not complete.');
      final url = await ref.getDownloadURL();
      return MediaUploadResult(id: id, url: url, contentType: contentType, bytes: size);
    } finally {
      await subscription.cancel();
    }
  }
}

class MediaUploadResult {
  const MediaUploadResult({required this.id, required this.url, required this.contentType, required this.bytes});
  final String id;
  final String url;
  final String contentType;
  final int bytes;
}
