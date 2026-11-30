import 'dart:convert';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;

/// Requests short-lived TURN credentials from the authenticated Cloudflare Worker.
class CallRelayService {
  static const _endpoint = String.fromEnvironment('DEJAVU_MEDIA_UPLOAD_URL');
  final FirebaseAuth _auth = FirebaseAuth.instance;
  Future<List<Map<String, dynamic>>> iceServers() async {
    final fallback = <Map<String, dynamic>>[
      {'urls': 'stun:stun.l.google.com:19302'},
      {'urls': 'stun:stun1.l.google.com:19302'},
    ];
    if (_endpoint.isEmpty || _auth.currentUser == null) return fallback;
    try {
      final token = await _auth.currentUser!.getIdToken();
      final response = await http.post(Uri.parse(_endpoint + '/turn-credentials'),
        headers: {'Authorization': 'Bearer ' + (token ?? ''), 'Content-Type': 'application/json'}, body: '{}');
      if (response.statusCode != 200) return fallback;
      final body = jsonDecode(response.body) as Map<String, dynamic>;
      final value = body['iceServers'];
      if (value is List) {
        final servers = value.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
        if (servers.isNotEmpty) return servers;
      }
      if (value is Map) return [...fallback, Map<String, dynamic>.from(value)];
    } catch (_) {}
    return fallback;
  }
}