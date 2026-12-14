import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../services/media_storage_service.dart';
import 'package:video_player/video_player.dart';

class MomentsScreen extends StatelessWidget {
  const MomentsScreen({super.key});

  Future<String?> _textPrompt(BuildContext context) async {
    final controller = TextEditingController();
    final result = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Write a moment'),
        content: TextField(
          controller: controller,
          maxLength: 500,
          maxLines: 5,
          decoration: const InputDecoration(hintText: 'Share what is happening…'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(dialogContext, controller.text.trim()), child: const Text('Post')),
        ],
      ),
    );
    controller.dispose();
    return result;
  }

  Future<String?> _captionPrompt(BuildContext context) async {
    final controller = TextEditingController();
    final result = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Add a caption'),
        content: TextField(
          controller: controller,
          maxLength: 240,
          maxLines: 3,
          decoration: const InputDecoration(hintText: 'Add a little context (optional)'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, ''), child: const Text('Skip')),
          FilledButton(onPressed: () => Navigator.pop(dialogContext, controller.text.trim()), child: const Text('Continue')),
        ],
      ),
    );
    controller.dispose();
    return result;
  }

  Future<void> add(BuildContext context) async {
    final choice = await showModalBottomSheet<String>(
      context: context,
      builder: (c) => SafeArea(child: Wrap(children: [
        ListTile(leading: const Icon(Icons.photo_library), title: const Text('Choose photo'), onTap: () => Navigator.pop(c, 'photo_gallery')),
        ListTile(leading: const Icon(Icons.photo_camera), title: const Text('Take photo'), onTap: () => Navigator.pop(c, 'photo_camera')),
        ListTile(leading: const Icon(Icons.video_library), title: const Text('Choose video'), onTap: () => Navigator.pop(c, 'video_gallery')),
        ListTile(leading: const Icon(Icons.videocam), title: const Text('Record video (up to 30 seconds)'), onTap: () => Navigator.pop(c, 'video_camera')),
        ListTile(leading: const Icon(Icons.text_fields), title: const Text('Text moment'), onTap: () => Navigator.pop(c, 'text')),
      ])),
    );
    if (choice == null || !context.mounted) return;
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    final uid = user.uid;
    final profile = await FirebaseFirestore.instance.collection('users').doc(uid).get();
    final username = (profile.data()?['username'] as String?) ?? 'user';
    String? mediaUrl;
    String caption = '';
    var uploadDialogOpen = false;

    try {
      if (choice == 'text') {
        final text = await _textPrompt(context);
        if (text == null || text.isEmpty || !context.mounted) return;
        caption = text;
      } else {
        final isPhoto = choice.startsWith('photo');
        final source = choice.endsWith('camera') ? ImageSource.camera : ImageSource.gallery;
        final picker = ImagePicker();
        final XFile? picked = isPhoto
            ? await picker.pickImage(source: source, imageQuality: 82, maxWidth: 1600)
            : await picker.pickVideo(source: source, maxDuration: const Duration(seconds: 30));
        if (picked == null || !context.mounted) return;
        final note = await _captionPrompt(context);
        if (note == null || !context.mounted) return;
        caption = note;
        final file = File(picked.path);
        final bytes = await file.length();
        if (bytes <= 0 || bytes > 30 * 1024 * 1024) {
          throw StateError('The selected media is empty or exceeds the 30 MB limit.');
        }
        if (!context.mounted) return;
        final contentType = isPhoto ? 'image/jpeg' : 'video/mp4';
        final progress = ValueNotifier<double>(0);
        uploadDialogOpen = true;
        showDialog<void>(
          context: context,
          barrierDismissible: false,
          builder: (dialogContext) => AlertDialog(
            title: Text(isPhoto ? 'Uploading photo' : 'Uploading video'),
            content: ValueListenableBuilder<double>(
              valueListenable: progress,
              builder: (context, value, _) => Column(mainAxisSize: MainAxisSize.min, children: [
                LinearProgressIndicator(value: value),
                const SizedBox(height: 10),
                Text('${(value * 100).round()}%'),
              ]),
            ),
          ),
        );
        try {
          mediaUrl = await MediaStorageService().upload(
            file: file, contentType: contentType, scope: 'moments',
            onProgress: (value) => progress.value = value,
          );
        } finally {
          progress.dispose();
          if (context.mounted && uploadDialogOpen) Navigator.of(context).pop();
          uploadDialogOpen = false;
        }
      }

      await FirebaseFirestore.instance.collection('moments').add({
        'userId': uid,
        'username': username,
        'type': choice == 'text' ? 'text' : choice.startsWith('photo') ? 'photo' : 'video',
        if (mediaUrl != null) 'mediaUrl': mediaUrl,
        'text': caption,
        'createdAt': FieldValue.serverTimestamp(),
        'expiresAt': Timestamp.fromDate(DateTime.now().add(const Duration(hours: 24))),
        'likes': <String>[],
      });
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Moment posted · expires in 24 hours')));
      }
    } catch (error) {
      if (context.mounted) {
        // Close the upload progress dialog if it is still on screen.
        if (uploadDialogOpen && Navigator.of(context).canPop()) Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Could not post moment: $error')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return const Center(child: Text('Sign in to view moments'));
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => add(context),
        icon: const Icon(Icons.add),
        label: const Text('Add moment'),
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance.collection('moments')
            .orderBy('createdAt', descending: true).limit(40).snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) return Center(child: Text('Moments unavailable: ${snapshot.error}'));
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
          final now = DateTime.now();
          final docs = snapshot.data!.docs.where((doc) {
            final data = doc.data();
            final expiry = data['expiresAt'];
            if (expiry is Timestamp) return expiry.toDate().isAfter(now);
            final created = data['createdAt'];
            return created is Timestamp &&
                created.toDate().add(const Duration(hours: 24)).isAfter(now);
          }).toList();
          if (docs.isEmpty) {
            return Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
              const Icon(Icons.auto_awesome, size: 54, color: Color(0xff42d8ff)),
              const SizedBox(height: 12),
              const Text('Your moments start here'),
              const SizedBox(height: 6),
              const Text('Share a photo, short video or thought.'),
              const SizedBox(height: 12),
              FilledButton.icon(onPressed: () => add(context), icon: const Icon(Icons.add), label: const Text('Create a moment')),
            ]));
          }
          return ListView(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 88),
            children: [
              for (final doc in docs)
                Builder(builder: (context) {
                  final data = doc.data();
                  final own = data['userId'] == uid;
                  final kind = data['type'] ?? 'text';
                  final caption = data['text'] as String? ?? '';
                  return Card(
                    clipBehavior: Clip.antiAlias,
                    child: ListTile(
                      leading: CircleAvatar(child: Icon(kind == 'video' ? Icons.play_circle_outline : kind == 'photo' ? Icons.image_outlined : Icons.text_fields)),
                      title: Text(own ? 'Your Moment' : 'Moment'),
                      subtitle: Text(caption.isNotEmpty ? caption : kind == 'video' ? 'Video moment' : kind == 'photo' ? 'Photo moment' : 'Text moment', maxLines: 2, overflow: TextOverflow.ellipsis),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => _openMoment(context, data),
                    ),
                  );
                }),
            ],
          );
        },
      ),
    );
  }
}

Future<void> _openMoment(BuildContext context, Map<String, dynamic> data) async {
  await Navigator.push<void>(context, MaterialPageRoute(
    fullscreenDialog: true,
    builder: (_) => _MomentViewer(data: data),
  ));
}

class _MomentViewer extends StatefulWidget {
  const _MomentViewer({required this.data});
  final Map<String, dynamic> data;

  @override
  State<_MomentViewer> createState() => _MomentViewerState();
}

class _MomentViewerState extends State<_MomentViewer> {
  VideoPlayerController? _video;
  bool _showControls = true;

  @override
  void initState() {
    super.initState();
    if (widget.data['type'] == 'video') {
      final url = widget.data['mediaUrl'] as String?;
      if (url != null && url.isNotEmpty) {
        _video = VideoPlayerController.networkUrl(Uri.parse(url))
          ..initialize().then((_) {
            if (mounted) setState(() {});
          }).catchError((_) {
            if (mounted) setState(() {});
          });
      }
    }
  }

  @override
  void dispose() {
    _video?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final kind = widget.data['type'] as String? ?? 'text';
    final caption = widget.data['text'] as String? ?? '';
    final url = widget.data['mediaUrl'] as String?;
    final video = _video;
    return Scaffold(
      backgroundColor: const Color(0xff080d18),
      appBar: AppBar(
        backgroundColor: const Color(0xff080d18),
        foregroundColor: Colors.white,
        title: const Text('Moment'),
        actions: [
          IconButton(
            tooltip: 'Close moment',
            onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.close),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: Row(
                children: [
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: const LinearProgressIndicator(
                        value: 1,
                        minHeight: 3,
                        backgroundColor: Colors.white24,
                        color: Color(0xff35c8f4),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Icon(Icons.schedule, size: 15, color: Colors.white70),
                  const SizedBox(width: 4),
                  const Text('24h', style: TextStyle(color: Colors.white70, fontSize: 12)),
                ],
              ),
            ),
            Expanded(
              child: Center(
                child: kind == 'text'
                    ? Padding(
                        padding: const EdgeInsets.all(28),
                        child: Text(
                          caption,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 27,
                            height: 1.35,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      )
                    : kind == 'photo' && url != null
                        ? InteractiveViewer(
                            minScale: 0.8,
                            maxScale: 4,
                            child: Image.network(
                              url,
                              fit: BoxFit.contain,
                              errorBuilder: (_, __, ___) => const Text(
                                'Photo unavailable',
                                style: TextStyle(color: Colors.white70),
                              ),
                            ),
                          )
                        : video != null && video.value.isInitialized
                            ? GestureDetector(
                                onTap: () => setState(() => _showControls = !_showControls),
                                child: AspectRatio(
                                  aspectRatio: video.value.aspectRatio,
                                  child: VideoPlayer(video),
                                ),
                              )
                            : const CircularProgressIndicator(color: Color(0xff35c8f4)),
              ),
            ),
            if (kind == 'video' && video != null && video.value.isInitialized && _showControls)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                child: Row(
                  children: [
                    IconButton(
                      color: Colors.white,
                      onPressed: () => setState(() {
                        video.value.isPlaying ? video.pause() : video.play();
                      }),
                      icon: Icon(video.value.isPlaying ? Icons.pause : Icons.play_arrow),
                    ),
                    Expanded(
                      child: VideoProgressIndicator(
                        video,
                        allowScrubbing: true,
                        colors: const VideoProgressColors(
                          playedColor: Color(0xff35c8f4),
                          bufferedColor: Colors.white38,
                          backgroundColor: Colors.white12,
                        ),
                      ),
                    ),
                    IconButton(
                      color: Colors.white,
                      onPressed: () => setState(() {
                        video.setPlaybackSpeed(video.value.playbackSpeed == 1 ? 1.5 : 1);
                      }),
                      icon: const Icon(Icons.speed),
                    ),
                  ],
                ),
              ),
            if (caption.isNotEmpty && kind != 'text')
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 22),
                child: Text(caption, style: const TextStyle(color: Colors.white, fontSize: 15)),
              ),
          ],
        ),
      ),
    );
  }
}
