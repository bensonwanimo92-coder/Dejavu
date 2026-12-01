import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'dart:async';
import 'dart:io';
import 'package:image_picker/image_picker.dart';
import 'package:video_player/video_player.dart';
import 'package:record/record.dart';
import 'package:path_provider/path_provider.dart';
import 'package:audioplayers/audioplayers.dart';
import '../services/media_upload_service.dart';
import '../services/media_message_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/message_outbox.dart';
import '../services/outbox_sender.dart';
import '../services/receipt_service.dart';
import '../services/message_actions_service.dart';
import '../services/chat_interaction_service.dart';
import '../services/call_screen.dart';
import '../services/report_service.dart';

class ChatScreen extends StatefulWidget {
  final String chatId, title;
  const ChatScreen({super.key, required this.chatId, required this.title});
  @override State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> with WidgetsBindingObserver {
  final text = TextEditingController();
  final scroll = ScrollController();
  bool sending = false;
  final AudioRecorder _voiceRecorder = AudioRecorder();
  bool _recordingVoice = false;
  int _recordingSeconds = 0;
  Timer? _voiceTimer;
  String? sendError;
  final _outbox = MessageOutbox();
  final _sender = OutboxSender();
  final _receipts = ReceiptService();
  final Set<String> _readMarked = <String>{};
  final _actions = MessageActionsService();
  final _interactions = ChatInteractionService();
  final _reports = ReportService();
  Map<String, dynamic>? _replyTo;
  StreamSubscription<List<ConnectivityResult>>? _connectivitySub;
  Timer? _retryTimer;
  bool _syncing = false;
  int _wallpaperIndex = 0;
  static const _wallpapers = [Color(0xfffafafa), Color(0xffe3f2fd), Color(0xfffff3e0), Color(0xffe8f5e9), Color(0xff212121)];
  Future<void> _loadWallpaper() async { final uid=FirebaseAuth.instance.currentUser?.uid; if(uid==null)return; final prefs=await SharedPreferences.getInstance(); final v=prefs.getInt('wallpaper_${uid}_${widget.chatId}')??0; if(mounted)setState(()=>_wallpaperIndex=v.clamp(0,_wallpapers.length-1)); }
  Future<void> _chooseWallpaper() async { final selected=await showDialog<int>(context:context,builder:(ctx)=>AlertDialog(title:const Text('Chat wallpaper'),content:Wrap(spacing:12,runSpacing:12,children:List.generate(_wallpapers.length,(i)=>GestureDetector(onTap:()=>Navigator.pop(ctx,i),child:Container(width:54,height:54,decoration:BoxDecoration(color:_wallpapers[i],shape:BoxShape.circle,border:Border.all(color:Colors.grey)))))),actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('Cancel'))])); if(selected==null)return; final uid=FirebaseAuth.instance.currentUser?.uid; if(uid==null)return; final prefs=await SharedPreferences.getInstance(); await prefs.setInt('wallpaper_${uid}_${widget.chatId}',selected); if(mounted)setState(()=>_wallpaperIndex=selected); }

  Future<void> _startCall({required bool video}) async {
    try {
      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid == null) throw StateError('Sign in to call.');
      final conversation = await FirebaseFirestore.instance.collection('conversations').doc(widget.chatId).get();
      final members = List<String>.from(conversation.data()?['members'] ?? const []);
      final peer = members.firstWhere((id) => id != uid, orElse: () => '');
      if (peer.isEmpty) throw StateError('Could not identify the other participant.');
      final callId = await DeJavuCallService().createCall(conversationId: widget.chatId, peerUid: peer, peerName: widget.title, video: video);
      if (!mounted) return;
      await Navigator.push(context, MaterialPageRoute(builder: (_) => DeJavuCallScreen(
        callId: callId, peerUid: peer, peerName: widget.title, video: video, isCaller: true,
      )));
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Could not start call: $e')));
    }
  }

  @override void initState() {
    super.initState();
    _loadWallpaper();
    WidgetsBinding.instance.addObserver(this);
    _connectivitySub = Connectivity().onConnectivityChanged.listen((results) {
      if (results.any((r) => r != ConnectivityResult.none)) _syncOutbox();
    });
    _retryTimer = Timer.periodic(const Duration(seconds: 30), (_) => _syncOutbox());
    _syncOutbox();
  }

  @override void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _syncOutbox();
  }

  Future<void> _syncOutbox() async {
    if (_syncing || FirebaseAuth.instance.currentUser == null) return;
    _syncing = true;
    try { await _sender.sendDue(batchSize: 20); } catch (_) {}
    finally { _syncing = false; }
  }

  Future<void> _toggleVoiceNote() async {
    if (_recordingVoice) {
      _voiceTimer?.cancel();
      final path = await _voiceRecorder.stop();
      if (mounted) setState(() => _recordingVoice = false);
      if (path == null) return;
      try {
        setState(() { sending = true; sendError = null; });
        final media = await MediaUploadService().upload(
          conversationId: widget.chatId,
          file: File(path),
          contentType: 'audio/mp4',
          onProgress: (value) { if (mounted) setState(() => _mediaProgress = value); },
        );
        await MediaMessageService().publish(conversationId: widget.chatId, media: media);
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Voice note sent')));
      } catch (error) {
        if (mounted) setState(() => sendError = 'Voice note could not be sent: $error');
      } finally {
        if (mounted) setState(() { sending = false; _mediaProgress = 0; });
      }
      return;
    }
    try {
      if (!await _voiceRecorder.hasPermission()) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Microphone permission is required to record a voice note.')));
        return;
      }
      final directory = await getTemporaryDirectory();
      final path = '${directory.path}/dejavu_voice_${DateTime.now().millisecondsSinceEpoch}.m4a';
      await _voiceRecorder.start(const RecordConfig(encoder: AudioEncoder.aacLc, bitRate: 64000, sampleRate: 24000, numChannels: 1), path: path);
      if (!mounted) { await _voiceRecorder.stop(); return; }
      setState(() { _recordingVoice = true; _recordingSeconds = 0; });
      _voiceTimer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (mounted) setState(() => _recordingSeconds++);
      });
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Could not start recording: $error')));
    }
  }

  Future<void> _pickAndSendMedia() async {
    if (sending) return;
    final kind = await showModalBottomSheet<String>(
      context: context,
      builder: (ctx) => SafeArea(child: Wrap(children: [
        ListTile(leading: const Icon(Icons.photo), title: const Text('Send a photo'), onTap: () => Navigator.pop(ctx, 'image')),
        ListTile(leading: const Icon(Icons.videocam), title: const Text('Send a video'), onTap: () => Navigator.pop(ctx, 'video')),
      ])),
    );
    if (kind == null || !mounted) return;
    try {
      final picker = ImagePicker();
      final XFile? selected = kind == 'image'
          ? await picker.pickImage(source: ImageSource.gallery, imageQuality: 82, maxWidth: 1600)
          : await picker.pickVideo(source: ImageSource.gallery, maxDuration: const Duration(minutes: 2));
      if (selected == null || !mounted) return;
      setState(() { sending = true; sendError = null; });
      final isImage = kind == 'image';
      final upload = MediaUploadService();
      final result = await upload.upload(
        conversationId: widget.chatId,
        file: File(selected.path),
        contentType: isImage ? 'image/jpeg' : 'video/mp4',
        onProgress: (value) {
          if (mounted) setState(() => _mediaProgress = value);
        },
      );
      await MediaMessageService().publish(
        conversationId: widget.chatId,
        media: result,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(isImage ? 'Photo sent' : 'Video sent')),
        );
      }
    } catch (error) {
      if (mounted) setState(() => sendError = 'Media could not be sent: $error');
    } finally {
      if (mounted) setState(() { sending = false; _mediaProgress = 0; });
    }
  }

  double _mediaProgress = 0;

  Future<void> _openVideo(String url) async {
    final controller = VideoPlayerController.networkUrl(Uri.parse(url));
    try {
      await controller.initialize();
      if (!mounted) { await controller.dispose(); return; }
      await showDialog<void>(
        context: context,
        builder: (ctx) => Dialog(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              AspectRatio(aspectRatio: controller.value.aspectRatio, child: VideoPlayer(controller)),
              Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                IconButton(
                  onPressed: () => controller.value.isPlaying ? controller.pause() : controller.play(),
                  icon: Icon(controller.value.isPlaying ? Icons.pause : Icons.play_arrow),
                ),
                TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Close')),
              ]),
            ]),
          ),
        ),
      );
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Video unavailable: $error')),
        );
      }
    } finally {
      await controller.dispose();
    }
  }

  Future<void> send() async {
    final body = text.text.trim();
    if (body.isEmpty || sending) return;
    if (body.length > 4000) { setState(() => sendError = 'Message is too long (maximum 4,000 characters).'); return; }
    setState(() { sending = true; sendError = null; });
    try {
      final reply = _replyTo;
      if (reply != null) {
        await _interactions.reply(conversationId: widget.chatId, messageId: reply['id'] as String, text: body);
        text.clear();
        setState(() => _replyTo = null);
      } else {
        await _outbox.queueText(conversationId: widget.chatId, text: body);
        text.clear();
        // Persist first; transmission is attempted second. If it fails, it remains queued.
        await _sender.sendDue();
      }
    } catch (e) {
      setState(() => sendError = 'Message saved if queued, but sending failed. Please retry when connected.');
    } finally { if (mounted) setState(() => sending = false); }
  }

  Future<void> _markVisibleMessagesRead(List<QueryDocumentSnapshot<Map<String,dynamic>>> docs) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    for (final doc in docs) {
      if (doc.data()['senderId'] != uid && _readMarked.add(doc.id)) {
        // The service is idempotent and never downgrades read to delivered.
        try { await _receipts.markRead(widget.chatId, doc.id); } catch (_) { _readMarked.remove(doc.id); /* retry on later stream event */ }
      }
    }
  }

  Future<void> _messageMenu(String id, Map<String, dynamic> message, bool mine) async {
    final body = message['text'] is String ? message['text'] as String : '';
    final senderId = message['senderId'] is String ? message['senderId'] as String : '';
    final choice = await showModalBottomSheet<String>(context: context, builder: (ctx) => SafeArea(
      child: Wrap(children: [
        ListTile(leading: const Icon(Icons.reply), title: const Text('Reply'), onTap: () => Navigator.pop(ctx, 'reply')),
        ListTile(leading: const Icon(Icons.emoji_emotions_outlined), title: const Text('React'), onTap: () => Navigator.pop(ctx, 'react')),
        if (mine) ListTile(leading: const Icon(Icons.edit), title: const Text('Edit'), onTap: () => Navigator.pop(ctx, 'edit')),
        if (mine) ListTile(leading: const Icon(Icons.delete_outline), title: const Text('Delete'), onTap: () => Navigator.pop(ctx, 'delete')),
        ListTile(leading: const Icon(Icons.push_pin_outlined), title: const Text('Pin / unpin'), onTap: () => Navigator.pop(ctx, 'pin')),
        ListTile(leading: const Icon(Icons.copy), title: const Text('Copy'), onTap: () => Navigator.pop(ctx, 'copy')),
        if (!mine) ListTile(leading: const Icon(Icons.flag_outlined), title: const Text('Report'), onTap: () => Navigator.pop(ctx, 'report')),
      ]),
    ));
    if (!mounted || choice == null) return;
    try {
      switch (choice) {
        case 'reply': setState(() => _replyTo = {'id': id, 'text': body, 'senderId': senderId}); break;
        case 'copy': await Clipboard.setData(ClipboardData(text: body)); break;
        case 'react':
          final emoji = await showDialog<String>(context: context, builder: (ctx) => SimpleDialog(
            title: const Text('React to message'), children: ['👍','❤️','😂','😮','😢','🙏'].map((e) => SimpleDialogOption(onPressed: () => Navigator.pop(ctx, e), child: Text(e, style: const TextStyle(fontSize: 26)))).toList()));
          if (emoji != null) await _interactions.toggleReaction(conversationId: widget.chatId, messageId: id, emoji: emoji); break;
        case 'edit':
          final controller = TextEditingController(text: body);
          final edited = await showDialog<String>(context: context, builder: (ctx) => AlertDialog(title: const Text('Edit message'), content: TextField(controller: controller, maxLength: 4000, maxLines: 4), actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')), TextButton(onPressed: () => Navigator.pop(ctx, controller.text), child: const Text('Save'))]));
          controller.dispose(); if (edited != null) await _actions.edit(conversationId: widget.chatId, messageId: id, text: edited); break;
        case 'delete':
          final confirmed = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(title: const Text('Delete message?'), content: const Text('This action may be irreversible.'), actions: [TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')), TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Delete'))]));
          if (confirmed == true) await _actions.delete(conversationId: widget.chatId, messageId: id); break;
        case 'pin': await _interactions.pin(conversationId: widget.chatId, messageId: id, pinned: message['pinned'] != true); break;
        case 'report':
          final reason = await showDialog<String>(context: context, builder: (ctx) => SimpleDialog(title: const Text('Report message'), children: ['spam','harassment','impersonation','scam','other'].map((r) => SimpleDialogOption(onPressed: () => Navigator.pop(ctx, r), child: Text(r))).toList()));
          if (reason != null && senderId.isNotEmpty) await _reports.submit(targetUid: senderId, reason: reason, conversationId: widget.chatId, messageId: id); break;
      }
    } catch (_) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('That action could not be completed. Try again later.'))); }
  }

  @override void dispose() { WidgetsBinding.instance.removeObserver(this); _connectivitySub?.cancel(); _retryTimer?.cancel(); _voiceTimer?.cancel(); unawaited(_voiceRecorder.dispose()); text.dispose(); scroll.dispose(); super.dispose(); }

  @override Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return const Scaffold(body: Center(child: Text('Sign in to chat.')));
    final stream = FirebaseFirestore.instance.collection('conversations').doc(widget.chatId)
        .collection('messages').orderBy('createdAt', descending: true).limit(50).snapshots();
    return Scaffold(
      appBar: AppBar(title: Text(widget.title), actions: [IconButton(tooltip: 'Voice call', icon: const Icon(Icons.call_outlined), onPressed: () => _startCall(video: false)), IconButton(tooltip: 'Video call', icon: const Icon(Icons.videocam_outlined), onPressed: () => _startCall(video: true)), IconButton(tooltip: 'Chat wallpaper', icon: const Icon(Icons.wallpaper_outlined), onPressed: _chooseWallpaper)]),
      body: Container(color: _wallpapers[_wallpaperIndex], child: Column(children: [
        Expanded(
          child: StreamBuilder<QuerySnapshot<Map<String,dynamic>>>(
            stream: stream,
            builder: (context, snapshot) {
              if (snapshot.hasError) return const Center(child: Text('Unable to load messages.'));
              if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
              final docs = snapshot.data!.docs;
              _markVisibleMessagesRead(docs);
              if (docs.isEmpty) return const Center(child: Text('Start the conversation.'));
              return ListView.builder(
                reverse: true,
                itemCount: docs.length,
                itemBuilder: (context, i) {
                  final doc = docs[i];
                  final m = doc.data();
                  final mine = m['senderId'] == uid;
                  final body = m['text'] is String ? m['text'] as String : '';
                  return GestureDetector(
                    onLongPress: () => _messageMenu(doc.id, m, mine),
                    child: Align(
                      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
                      child: Container(
                        margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                        padding: const EdgeInsets.all(12),
                        constraints: const BoxConstraints(maxWidth: 300),
                        decoration: BoxDecoration(
                          color: mine ? const Color(0xff135b75) : const Color(0xff172a3d),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            if (m['replyToText'] is String)
                              Text('↪ ${m['replyToText']}', style: const TextStyle(color: Colors.white70, fontSize: 11)),
                            if (m['kind'] == 'media' && m['mediaUrl'] is String)
                              _ChatMediaBubble(
                                mediaUrl: m['mediaUrl'] as String,
                                mediaType: m['mediaType'] as String? ?? '',
                                caption: m['caption'] as String? ?? '',
                                onVideoTap: _openVideo,
                              )
                            else
                              Text(body, style: const TextStyle(color: Colors.white)),
                            if (m['pinned'] == true)
                              const Icon(Icons.push_pin, size: 13, color: Colors.white70),
                            const SizedBox(height: 5),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(_messageTime(m['createdAt']),
                                  style: const TextStyle(color: Colors.white60, fontSize: 10)),
                                if (mine) ...[
                                  const SizedBox(width: 5),
                                  _ReceiptIndicator(conversationId: widget.chatId, messageId: doc.id),
                                ],
                              ],
                            ),
                            _ReactionSummary(conversationId: widget.chatId, messageId: doc.id),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ),
        if (sendError != null) Padding(padding: const EdgeInsets.symmetric(horizontal: 12), child: Text(sendError!, style: const TextStyle(color: Colors.orange))),
        if (_replyTo != null) ListTile(dense: true, leading: const Icon(Icons.reply), title: Text('Replying: ${_replyTo!['text']}'), trailing: IconButton(icon: const Icon(Icons.close), onPressed: () => setState(() => _replyTo = null))),
        if (sending && _mediaProgress > 0)
          Padding(padding: const EdgeInsets.symmetric(horizontal: 12), child: LinearProgressIndicator(value: _mediaProgress)),
        SafeArea(child: Padding(padding: const EdgeInsets.all(8), child: Row(children: [
          if (_recordingVoice)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Text('REC ${(_recordingSeconds ~/ 60).toString().padLeft(2, '0')}:${(_recordingSeconds % 60).toString().padLeft(2, '0')}',
                style: const TextStyle(color: Colors.redAccent, fontWeight: FontWeight.w600)),
            ),
          IconButton(
            tooltip: _recordingVoice ? 'Stop and send voice note' : 'Record voice note',
            onPressed: sending ? null : _toggleVoiceNote,
            icon: Icon(_recordingVoice ? Icons.stop_circle : Icons.mic,
              color: _recordingVoice ? Colors.redAccent : const Color(0xff42d8ff)),
          ),
          IconButton(
            tooltip: 'Attach photo or video',
            onPressed: sending ? null : _pickAndSendMedia,
            icon: const Icon(Icons.attach_file, color: Color(0xff42d8ff)),
          ),
          Expanded(child: TextField(controller: text, minLines: 1, maxLines: 4,
            decoration: const InputDecoration(hintText: 'Message', border: OutlineInputBorder()),
            onChanged: (_) { if (sendError != null) setState(() => sendError = null); })),
          IconButton(onPressed: sending ? null : send, icon: const Icon(Icons.send, color: Color(0xff13c6d8))),
        ]))),
      ])));
  }
}

String _messageTime(dynamic value) {
  DateTime? date;
  if (value is Timestamp) date = value.toDate();
  if (value is DateTime) date = value;
  if (date == null) return '';
  final hour = date.hour % 12 == 0 ? 12 : date.hour % 12;
  final minute = date.minute.toString().padLeft(2, '0');
  return '$hour:$minute ${date.hour >= 12 ? 'PM' : 'AM'}';
}

class _ReceiptIndicator extends StatelessWidget {
  const _ReceiptIndicator({required this.conversationId, required this.messageId});
  final String conversationId;
  final String messageId;
  @override
  Widget build(BuildContext context) {
    final receipts = FirebaseFirestore.instance.collection('conversations').doc(conversationId)
      .collection('messages').doc(messageId).collection('receipts');
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: receipts.snapshots(),
      builder: (context, snapshot) {
        final states = snapshot.data?.docs.map((doc) => doc.data()['state']).whereType<String>().toList() ?? const <String>[];
        final read = states.contains('read');
        final delivered = states.contains('delivered') || read;
        return Icon(Icons.done_all, size: 14, color: read ? const Color(0xff48d9ff) : delivered ? Colors.white70 : Colors.white38);
      },
    );
  }
}

class _ChatMediaBubble extends StatefulWidget {
  const _ChatMediaBubble({
    required this.mediaUrl,
    required this.mediaType,
    required this.caption,
    required this.onVideoTap,
  });
  final String mediaUrl, mediaType, caption;
  final ValueChanged<String> onVideoTap;

  @override
  State<_ChatMediaBubble> createState() => _ChatMediaBubbleState();
}

class _ChatMediaBubbleState extends State<_ChatMediaBubble> {
  final AudioPlayer _audio = AudioPlayer();
  PlayerState _playerState = PlayerState.stopped;

  @override
  void initState() {
    super.initState();
    _audio.onPlayerStateChanged.listen((state) {
      if (mounted) setState(() => _playerState = state);
    });
  }

  Future<void> _toggleAudio() async {
    try {
      if (_playerState == PlayerState.playing) {
        await _audio.pause();
      } else {
        if (_playerState == PlayerState.stopped || _playerState == PlayerState.completed) {
          await _audio.setSourceUrl(widget.mediaUrl);
        }
        await _audio.resume();
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Voice note unavailable: $error')),
        );
      }
    }
  }

  @override
  void dispose() {
    unawaited(_audio.dispose());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isImage = widget.mediaType.startsWith('image/');
    final isAudio = widget.mediaType.startsWith('audio/');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (isImage)
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: Image.network(
              widget.mediaUrl,
              width: 230,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => const SizedBox(
                width: 210, height: 100,
                child: Center(child: Icon(Icons.broken_image_outlined, color: Colors.white70)),
              ),
            ),
          )
        else if (isAudio)
          Row(mainAxisSize: MainAxisSize.min, children: [
            IconButton(
              tooltip: 'Play or pause voice note',
              onPressed: _toggleAudio,
              icon: Icon(_playerState == PlayerState.playing ? Icons.pause_circle : Icons.play_circle,
                color: const Color(0xff42d8ff), size: 34),
            ),
            const Text('Voice note', style: TextStyle(color: Colors.white)),
          ])
        else
          InkWell(
            onTap: () => widget.onVideoTap(widget.mediaUrl),
            child: Container(
              width: 220,
              height: 112,
              decoration: BoxDecoration(
                color: Colors.black26,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.play_circle_fill, color: Color(0xff42d8ff), size: 42),
                  SizedBox(height: 4),
                  Text('Play video', style: TextStyle(color: Colors.white)),
                ],
              ),
            ),
          ),
        if (widget.caption.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(widget.caption, style: const TextStyle(color: Colors.white)),
          ),
      ],
    );
  }
}

class _ReactionSummary extends StatelessWidget {
  const _ReactionSummary({required this.conversationId, required this.messageId});
  final String conversationId, messageId;

  @override
  Widget build(BuildContext context) {
    final stream = FirebaseFirestore.instance
        .collection('conversations').doc(conversationId)
        .collection('messages').doc(messageId).collection('reactions').snapshots();
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: stream,
      builder: (context, snapshot) {
        final counts = <String, int>{};
        for (final doc in snapshot.data?.docs ?? const []) {
          final emoji = doc.data()['emoji'];
          if (emoji is String) counts[emoji] = (counts[emoji] ?? 0) + 1;
        }
        if (counts.isEmpty) return const SizedBox.shrink();
        return Padding(
          padding: const EdgeInsets.only(top: 5),
          child: Wrap(
            spacing: 4,
            children: counts.entries.map((entry) => Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
              decoration: BoxDecoration(color: Colors.white12, borderRadius: BorderRadius.circular(12)),
              child: Text('${entry.key} ${entry.value}', style: const TextStyle(color: Colors.white, fontSize: 11)),
            )).toList(),
          ),
        );
      },
    );
  }
}
