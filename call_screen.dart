import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';

class DeJavuCallService {
  DeJavuCallService({FirebaseFirestore? firestore, FirebaseAuth? auth})
      : db = firestore ?? FirebaseFirestore.instance,
        auth = auth ?? FirebaseAuth.instance;
  final FirebaseFirestore db;
  final FirebaseAuth auth;
  String get uid => auth.currentUser?.uid ?? (throw StateError('Sign in to call.'));
  CollectionReference<Map<String, dynamic>> get calls => db.collection('calls');

  Future<String> createCall({required String peerUid, required String peerName, required bool video}) async {
    if (peerUid.isEmpty || peerUid == uid) throw ArgumentError('Invalid call recipient.');
    final ref = calls.doc();
    await ref.set({
      'callerUid': uid, 'calleeUid': peerUid,
      'callerName': auth.currentUser?.displayName ?? '',
      'calleeName': peerName, 'media': video ? 'video' : 'audio',
      'status': 'ringing', 'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
    return ref.id;
  }
}

class DeJavuCallScreen extends StatefulWidget {
  const DeJavuCallScreen({super.key, required this.callId, required this.peerUid, required this.peerName, required this.video, required this.isCaller});
  final String callId, peerUid, peerName;
  final bool video, isCaller;
  @override
  State<DeJavuCallScreen> createState() => _DeJavuCallScreenState();
}

class _DeJavuCallScreenState extends State<DeJavuCallScreen> {
  final RTCVideoRenderer _local = RTCVideoRenderer(), _remote = RTCVideoRenderer();
  RTCPeerConnection? _peer;
  MediaStream? _localStream;
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _callSub;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _candidateSub;
  bool _ready = false, _muted = false, _cameraOff = false, _ended = false, _remoteDescriptionSet = false;
  String _status = 'Connecting…';
  DocumentReference<Map<String, dynamic>> get _call => FirebaseFirestore.instance.collection('calls').doc(widget.callId);

  @override
  void initState() { super.initState(); _start(); }

  Future<void> _start() async {
    try {
      await _local.initialize();
      await _remote.initialize();
      final iceServers = <Map<String, dynamic>>[
        {'urls': 'stun:stun.l.google.com:19302'},
        {'urls': 'stun:stun1.l.google.com:19302'},
      ];
      final turnUrl = const String.fromEnvironment('DEJAVU_TURN_URL');
      if (turnUrl.isNotEmpty) {
        iceServers.add({'urls': turnUrl});
      }
      _peer = await createPeerConnection({
        'iceServers': iceServers,
        'sdpSemantics': 'unified-plan',
      });
      _peer!.onIceCandidate = (candidate) async {
        if (candidate.candidate == null) return;
        await _call.collection(widget.isCaller ? 'callerCandidates' : 'calleeCandidates').add(candidate.toMap());
      };
      _peer!.onTrack = (event) {
        if (event.streams.isNotEmpty && mounted) setState(() => _remote.srcObject = event.streams.first);
      };
      _peer!.onConnectionState = (state) {
        if (mounted) setState(() => _status = state == RTCPeerConnectionState.RTCPeerConnectionStateConnected
          ? 'Connected' : state == RTCPeerConnectionState.RTCPeerConnectionStateFailed
            ? 'Connection failed — network may require a TURN relay' : 'Connecting…');
      };
      _localStream = await navigator.mediaDevices.getUserMedia({
        'audio': true,
        'video': widget.video ? {'facingMode': 'user', 'width': 640, 'height': 480, 'frameRate': 24} : false,
      });
      _local.srcObject = _localStream;
      for (final track in _localStream!.getTracks()) { await _peer!.addTrack(track, _localStream!); }

      if (widget.isCaller) {
        final offer = await _peer!.createOffer({'offerToReceiveAudio': 1, 'offerToReceiveVideo': widget.video ? 1 : 0});
        await _peer!.setLocalDescription(offer);
        await _call.update({'offer': offer.toMap(), 'updatedAt': FieldValue.serverTimestamp()});
        _listenCandidates('calleeCandidates');
      } else {
        var snap = await _call.get();
        if (snap.data()?['offer'] is! Map) {
          snap = await _call.snapshots().firstWhere((s) => s.data()?['offer'] is Map);
        }
        final offer = snap.data()?['offer'] as Map<String, dynamic>?;
        if (offer == null) throw StateError('Call offer is missing.');
        await _peer!.setRemoteDescription(RTCSessionDescription(offer['sdp'] as String?, offer['type'] as String?));
        _remoteDescriptionSet = true;
        final answer = await _peer!.createAnswer({'offerToReceiveAudio': 1, 'offerToReceiveVideo': widget.video ? 1 : 0});
        await _peer!.setLocalDescription(answer);
        await _call.update({'answer': answer.toMap(), 'status': 'accepted', 'acceptedAt': FieldValue.serverTimestamp(), 'updatedAt': FieldValue.serverTimestamp()});
        _listenCandidates('callerCandidates');
      }
      _callSub = _call.snapshots().listen((snap) async {
        final data = snap.data();
        if (data == null || !mounted) return;
        if (data['status'] == 'ended' || data['status'] == 'declined') {
          await _finish(localEnd: false);
        } else if (widget.isCaller && !_remoteDescriptionSet && data['answer'] is Map) {
          final answer = Map<String, dynamic>.from(data['answer'] as Map);
          await _peer!.setRemoteDescription(RTCSessionDescription(answer['sdp'] as String?, answer['type'] as String?));
          _remoteDescriptionSet = true;
        }
      });
      if (mounted) setState(() { _ready = true; _status = widget.isCaller ? 'Calling…' : 'Connecting…'; });
    } catch (error) {
      if (mounted) setState(() { _ready = true; _status = 'Call setup failed: $error'; });
    }
  }

  void _listenCandidates(String collection) {
    _candidateSub = _call.collection(collection).snapshots().listen((snapshot) async {
      for (final change in snapshot.docChanges) {
        if (change.type != DocumentChangeType.added) continue;
        final data = change.doc.data();
        if (data == null) continue;
        try {
          await _peer?.addCandidate(RTCIceCandidate(data['candidate'] as String?, data['sdpMid'] as String?, (data['sdpMLineIndex'] as num?)?.toInt()));
        } catch (_) {}
      }
    });
  }

  Future<void> _finish({bool localEnd = true}) async {
    if (_ended) return;
    _ended = true;
    if (localEnd) {
      try { await _call.update({'status': 'ended', 'endedAt': FieldValue.serverTimestamp(), 'updatedAt': FieldValue.serverTimestamp()}); } catch (_) {}
    }
    await _callSub?.cancel();
    await _candidateSub?.cancel();
    for (final track in _localStream?.getTracks() ?? <MediaStreamTrack>[]) { await track.stop(); }
    await _localStream?.dispose();
    await _peer?.close();
    await _local.dispose();
    await _remote.dispose();
    if (mounted) Navigator.of(context).maybePop();
  }

  @override
  void dispose() {
    _callSub?.cancel(); _candidateSub?.cancel();
    _peer?.close(); _localStream?.dispose(); _local.dispose(); _remote.dispose();
    super.dispose();
  }

  Widget _control(IconData icon, String label, VoidCallback action, {bool danger = false}) => Column(mainAxisSize: MainAxisSize.min, children: [
    CircleAvatar(radius: 28, backgroundColor: danger ? Colors.red : const Color(0xff20375b),
      child: IconButton(onPressed: action, icon: Icon(icon, color: Colors.white))),
    const SizedBox(height: 5), Text(label, style: const TextStyle(color: Colors.white70, fontSize: 11)),
  ]);

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xff070d1b),
    appBar: AppBar(title: Text(widget.video ? 'Video call' : 'Voice call'), backgroundColor: const Color(0xff070d1b)),
    body: SafeArea(child: Stack(children: [
      Positioned.fill(child: widget.video && _remote.srcObject != null
        ? RTCVideoView(_remote, objectFit: RTCVideoViewObjectFit.RTCVideoViewObjectFitContain)
        : Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
            const CircleAvatar(radius: 54, child: Icon(Icons.person, size: 58)),
            const SizedBox(height: 18), Text(widget.peerName, style: const TextStyle(color: Colors.white, fontSize: 22)),
            const SizedBox(height: 8), Text(_status, style: const TextStyle(color: Colors.white70)),
          ]))),
      if (widget.video && _local.srcObject != null)
        Positioned(right: 16, top: 16, width: 112, height: 160,
          child: ClipRRect(borderRadius: BorderRadius.circular(14), child: RTCVideoView(_local, mirror: true))),
      if (!_ready) const Center(child: CircularProgressIndicator()),
      Positioned(bottom: 28, left: 0, right: 0, child: Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
        _control(_muted ? Icons.mic_off : Icons.mic, 'Mute', () {
          setState(() => _muted = !_muted);
          for (final track in _localStream?.getAudioTracks() ?? <MediaStreamTrack>[]) { track.enabled = !_muted; }
        }),
        if (widget.video) _control(_cameraOff ? Icons.videocam_off : Icons.videocam, 'Camera', () {
          setState(() => _cameraOff = !_cameraOff);
          for (final track in _localStream?.getVideoTracks() ?? <MediaStreamTrack>[]) { track.enabled = !_cameraOff; }
        }),
        _control(Icons.call_end, 'End call', () => _finish(), danger: true),
      ])),
    ])),
  );
}

class DeJavuCallsScreen extends StatelessWidget {
  const DeJavuCallsScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return const Center(child: Text('Sign in to make calls.'));
    final stream = FirebaseFirestore.instance.collection('calls')
      .where('calleeUid', isEqualTo: uid).limit(30).snapshots();
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: stream,
      builder: (context, snapshot) {
        if (snapshot.hasError) return Center(child: Text('Calls unavailable: ${snapshot.error}'));
        if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
        final docs = snapshot.data!.docs.where((doc) => doc.data()['status'] == 'ringing').toList();
        if (docs.isEmpty) return const Center(child: Text('No incoming calls.'));
        return ListView(padding: const EdgeInsets.all(16), children: [
          const Text('Incoming calls', style: TextStyle(fontWeight: FontWeight.bold)),
          for (final doc in docs)
            Card(child: ListTile(
              leading: Icon(doc.data()['media'] == 'video' ? Icons.videocam : Icons.call),
              title: Text(doc.data()['callerName'] as String? ?? 'De~javu user'),
              subtitle: const Text('Incoming call'),
              trailing: Wrap(children: [
                IconButton(icon: const Icon(Icons.call_end, color: Colors.red), onPressed: () => doc.reference.update({'status':'declined','updatedAt':FieldValue.serverTimestamp()})),
                IconButton(icon: const Icon(Icons.call, color: Colors.green), onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => DeJavuCallScreen(
                  callId: doc.id, peerUid: doc.data()['callerUid'] as String,
                  peerName: doc.data()['callerName'] as String? ?? 'Contact',
                  video: doc.data()['media'] == 'video', isCaller: false,
                )))),
              ]),
            )),
        ]);
      },
    );
  }
}
