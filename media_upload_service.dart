import 'dart:convert';
import 'dart:io';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;
import 'package:uuid/uuid.dart';
import 'media_policy.dart';

/// Chat media uploads are routed through the De~javu Cloudflare R2 Worker.
class MediaUploadService {
  MediaUploadService({FirebaseAuth? auth, http.Client? client})
      : _auth = auth ?? FirebaseAuth.instance, _client = client ?? http.Client();
  final FirebaseAuth _auth;
  final http.Client _client;
  static const _endpoint = String.fromEnvironment('DEJAVU_MEDIA_UPLOAD_URL');

  Future<MediaUploadResult> upload({
    required String conversationId,
    required File file,
    required String contentType,
    void Function(double progress)? onProgress,
  }) async {
    final user = _auth.currentUser;
    if (user == null) throw StateError('Sign in to upload.');
    if (_endpoint.isEmpty) throw StateError('De~javu R2 upload endpoint is not configured in this build.');
    if (conversationId.trim().isEmpty) throw ArgumentError('Conversation is required.');
    if (!MediaPolicy.allowedType(contentType)) throw ArgumentError('File type is not supported.');
    final size = await file.length();
    if (size <= 0 || size > MediaPolicy.maxFor(contentType)) throw ArgumentError('File is empty or exceeds the allowed size.');
    final token = await user.getIdToken();
    final id = const Uuid().v4();
    final request = http.StreamedRequest('POST', Uri.parse('$_endpoint/upload'));
    request.contentLength = size;
    request.headers.addAll({
      'Authorization': 'Bearer ${token ?? ''}',
      'Content-Type': 'application/octet-stream',
      'X-Content-Type': contentType,
      'X-Media-Scope': 'conversations',
      'X-Conversation-Id': conversationId,
    });
    var sent = 0;
    final responseFuture = _client.send(request);
    late final http.StreamedResponse response;
    try {
      await for (final chunk in file.openRead()) {
        request.sink.add(chunk);
        sent += chunk.length;
        onProgress?.call((sent / size) * 0.95);
      }
      await request.sink.close();
      response = await responseFuture.timeout(const Duration(minutes: 3));
    } catch (_) {
      try { await request.sink.close(); } catch (_) {}
      rethrow;
    }
    final body = await response.stream.bytesToString().timeout(const Duration(minutes: 2));
    if (response.statusCode < 200 || response.statusCode >= 300) {
      var message = body;
      try { message = (jsonDecode(body) as Map<String, dynamic>)['error']?.toString() ?? body; } catch (_) {}
      throw StateError('Media upload failed (${response.statusCode}): $message');
    }
    final result = jsonDecode(body) as Map<String, dynamic>;
    final url = result['url'] as String?;
    if (url == null || url.isEmpty) throw StateError('Media server returned no public URL.');
    onProgress?.call(1);
    return MediaUploadResult(id: id, url: url, contentType: contentType, bytes: size);
  }
}

class MediaUploadResult {
  const MediaUploadResult({required this.id, required this.url, required this.contentType, required this.bytes});
  final String id;
  final String url;
  final String contentType;
  final int bytes;
}
