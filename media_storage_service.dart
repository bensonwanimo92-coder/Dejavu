import 'dart:convert';
import 'dart:io';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;

/// Cloudflare R2 uploader for profile photos and Moments, independent of Firebase Storage.
class MediaStorageService {
  MediaStorageService({FirebaseAuth? auth, http.Client? client})
      : _auth = auth ?? FirebaseAuth.instance, _client = client ?? http.Client();
  final FirebaseAuth _auth;
  final http.Client _client;
  static const _endpoint = String.fromEnvironment('DEJAVU_MEDIA_UPLOAD_URL');

  Future<String> upload({required File file, required String contentType, required String scope, void Function(double progress)? onProgress}) async {
    if (_endpoint.isEmpty) throw StateError('Media upload service is not configured. Deploy the De~javu Cloudflare R2 Worker and set DEJAVU_MEDIA_UPLOAD_URL in the Android build.');
    if (!['profiles', 'moments'].contains(scope)) throw ArgumentError('Unsupported media scope.');
    final user = _auth.currentUser;
    if (user == null) throw StateError('Sign in before uploading media.');
    final bytes = await file.length();
    final maxBytes = scope == 'profiles' ? 5 * 1024 * 1024 : 30 * 1024 * 1024;
    if (bytes <= 0 || bytes > maxBytes) throw ArgumentError('File exceeds the ${maxBytes ~/ (1024 * 1024)} MB limit.');
    final token = await user.getIdToken();
    final request = http.StreamedRequest('POST', Uri.parse('$_endpoint/upload'));
    request.contentLength = bytes;
    request.headers.addAll({'Authorization': 'Bearer ${token ?? ''}', 'Content-Type': 'application/octet-stream', 'X-Content-Type': contentType, 'X-Media-Scope': scope});
    var sent = 0;
    final responseFuture = _client.send(request);
    late final http.StreamedResponse response;
    try {
      await for (final chunk in file.openRead()) {
        request.sink.add(chunk);
        sent += chunk.length;
        onProgress?.call((sent / bytes) * 0.95);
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
    return url;
  }
}