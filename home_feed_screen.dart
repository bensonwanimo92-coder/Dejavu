import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'dart:io';
import 'package:image_picker/image_picker.dart';
import 'package:video_player/video_player.dart';
import '../services/media_storage_service.dart';

const _purple = Color(0xFF673DE6);
const _blue = Color(0xFF4778F5);
const _ink = Color(0xFF202033);
const _surface = Color(0xFFFBF9FF);

class HomeFeedScreen extends StatelessWidget {
  const HomeFeedScreen({super.key});

  Future<void> _createMoment(BuildContext context) async {
    final choice = await showModalBottomSheet<String>(
      context: context,
      builder: (c) => SafeArea(child: Wrap(children: [
        ListTile(leading: const Icon(Icons.text_fields), title: const Text('Text post'), onTap: () => Navigator.pop(c, 'text')),
        ListTile(leading: const Icon(Icons.photo_library_outlined), title: const Text('Photo post'), onTap: () => Navigator.pop(c, 'photo')),
        ListTile(leading: const Icon(Icons.video_library_outlined), title: const Text('Short video'), onTap: () => Navigator.pop(c, 'video')),
      ])),
    );
    if (choice == null || !context.mounted) return;
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    String caption = '';
    String? mediaUrl;
    var type = 'text';
    var uploadDialogOpen = false;
    try {
      if (choice == 'text') {
        final controller = TextEditingController();
        final result = await showDialog<String>(
          context: context,
          builder: (c) => AlertDialog(
            title: const Text('Share a moment'),
            content: TextField(controller: controller, maxLength: 500, maxLines: 4,
              decoration: const InputDecoration(hintText: 'What is happening?')),
            actions: [
              TextButton(onPressed: () => Navigator.pop(c), child: const Text('Cancel')),
              FilledButton(onPressed: () => Navigator.pop(c, controller.text.trim()), child: const Text('Post')),
            ],
          ),
        );
        controller.dispose();
        if (result == null || result.isEmpty) return;
        caption = result;
      } else {
        final isPhoto = choice == 'photo';
        final picker = ImagePicker();
        final picked = isPhoto
            ? await picker.pickImage(source: ImageSource.gallery, imageQuality: 82, maxWidth: 1600)
            : await picker.pickVideo(source: ImageSource.gallery, maxDuration: const Duration(seconds: 30));
        if (picked == null || !context.mounted) return;

        final captionController = TextEditingController();
        final result = await showDialog<String>(
          context: context,
          builder: (c) => AlertDialog(
            title: const Text('Add a caption'),
            content: TextField(controller: captionController, maxLength: 240, maxLines: 3,
              decoration: const InputDecoration(hintText: 'Write something about this media (optional)')),
            actions: [
              TextButton(onPressed: () => Navigator.pop(c), child: const Text('Cancel')),
              FilledButton(onPressed: () => Navigator.pop(c, captionController.text.trim()), child: const Text('Continue')),
            ],
          ),
        );
        captionController.dispose();
        if (result == null) return;
        caption = result;

        final file = File(picked.path);
        final bytes = await file.length();
        if (bytes <= 0 || bytes > 30 * 1024 * 1024) {
          throw StateError('Choose a file smaller than 30 MB.');
        }
        type = isPhoto ? 'photo' : 'video';
        final progress = ValueNotifier<double>(0);
        uploadDialogOpen = true;
        showDialog<void>(
          context: context,
          barrierDismissible: false,
          builder: (c) => AlertDialog(
            title: Text(isPhoto ? 'Uploading photo' : 'Uploading video'),
            content: ValueListenableBuilder<double>(
              valueListenable: progress,
              builder: (context, value, _) => Column(mainAxisSize: MainAxisSize.min, children: [
                LinearProgressIndicator(value: value),
                const SizedBox(height: 10),
                Text(value >= 0.95 ? 'Bytes sent · finalizing on server…' : (value * 100).round().toString() + '%'),
              ]),
            ),
          ),
        );
        try {
          mediaUrl = await MediaStorageService().upload(
            file: file,
            contentType: isPhoto ? 'image/jpeg' : 'video/mp4',
            scope: 'moments',
            onProgress: (value) => progress.value = value,
          );
        } finally {
          progress.dispose();
          if (context.mounted && uploadDialogOpen && Navigator.of(context).canPop()) Navigator.of(context).pop();
          uploadDialogOpen = false;
        }
      }

      final profile = await FirebaseFirestore.instance.collection('users').doc(user.uid).get();
      await FirebaseFirestore.instance.collection('moments').add({
        'userId': user.uid,
        'username': profile.data()?['username'] ?? user.displayName ?? 'user',
        'text': caption,
        'type': type,
        if (mediaUrl != null) 'mediaUrl': mediaUrl,
        'createdAt': FieldValue.serverTimestamp(),
        'expiresAt': Timestamp.fromDate(DateTime.now().add(const Duration(hours: 24))),
        'likes': <String>[],
      });
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Post shared')));
      }
    } catch (error) {
      if (context.mounted) {
        if (uploadDialogOpen && Navigator.of(context).canPop()) Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Could not share post: ' + error.toString())));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    final stream = FirebaseFirestore.instance.collection('moments')
        .orderBy('createdAt', descending: true).limit(40).snapshots();
    return Scaffold(
      backgroundColor: _surface,
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: stream,
        builder: (context, snapshot) {
          if (snapshot.hasError) return Center(child: Text('Feed unavailable: ' + snapshot.error.toString()));
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator(color: _purple));
          final now = DateTime.now();
          final docs = snapshot.data!.docs.where((doc) {
            final data = doc.data();
            final expiry = data['expiresAt'];
            if (expiry is Timestamp) return expiry.toDate().isAfter(now);
            final created = data['createdAt'];
            return created is Timestamp &&
                created.toDate().add(const Duration(hours: 24)).isAfter(now);
          }).toList();
          final seen = <String>{};
          final storyDocs = docs.where((d) {
            final name = (d.data()['username'] as String?) ?? 'user';
            return seen.add(name);
          }).take(12).toList();
          return ListView(
            padding: const EdgeInsets.fromLTRB(14, 8, 14, 28),
            children: [
              Row(children: [
                const Text('Stories', style: TextStyle(color: _ink, fontSize: 18, fontWeight: FontWeight.w800)),
                const Spacer(),
                TextButton(onPressed: () => _createMoment(context), child: const Text('See all')),
              ]),
              SizedBox(
                height: 112,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: [
                    _StoryBubble(label: 'You', own: true, onTap: () => _createMoment(context)),
                    for (final doc in storyDocs)
                      _StoryBubble(
                        label: '@' + ((doc.data()['username'] as String?) ?? 'user'),
                        onTap: () => _openStory(context, doc.data()),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Row(children: [
                const Text('Your feed', style: TextStyle(color: _ink, fontSize: 20, fontWeight: FontWeight.w800)),
                const Spacer(),
                IconButton(onPressed: () => _createMoment(context), icon: const Icon(Icons.add_circle, color: _purple), tooltip: 'Create post'),
              ]),
              if (docs.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(28),
                  child: Column(children: [
                    Icon(Icons.auto_awesome, color: _purple, size: 48),
                    SizedBox(height: 10),
                    Text('Your feed is waiting for its first story.', textAlign: TextAlign.center,
                      style: TextStyle(color: _ink, fontWeight: FontWeight.w600)),
                  ]),
                ),
              for (final doc in docs)
                _MomentPost(id: doc.id, data: doc.data(), uid: uid ?? ''),
            ],
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: _purple,
        foregroundColor: Colors.white,
        onPressed: () => _createMoment(context),
        child: const Icon(Icons.add),
      ),
    );
  }

  void _openStory(BuildContext context, Map<String, dynamic> data) {
    showDialog<void>(context: context, builder: (c) => AlertDialog(
      title: Text('@' + ((data['username'] as String?) ?? 'user')),
      content: Text(data['text'] as String? ?? 'A new moment'),
      actions: [TextButton(onPressed: () => Navigator.pop(c), child: const Text('Close'))],
    ));
  }
}

class _StoryBubble extends StatelessWidget {
  const _StoryBubble({required this.label, this.own = false, required this.onTap});
  final String label;
  final bool own;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: SizedBox(
      width: 76,
      child: Column(children: [
        Container(
          padding: const EdgeInsets.all(3),
          decoration: const BoxDecoration(shape: BoxShape.circle,
            gradient: LinearGradient(colors: [_purple, _blue, Color(0xFFFF9C62)])),
          child: CircleAvatar(
            radius: 27,
            backgroundColor: const Color(0xFFE8E0FF),
            child: own ? const Icon(Icons.add, color: _purple, size: 28) : const Icon(Icons.person, color: _purple, size: 28),
          ),
        ),
        const SizedBox(height: 6),
        Text(label, maxLines: 1, overflow: TextOverflow.ellipsis,
          style: const TextStyle(color: _ink, fontSize: 11, fontWeight: FontWeight.w600)),
      ]),
    ),
  );
}

class _MomentPost extends StatelessWidget {
  const _MomentPost({required this.id, required this.data, required this.uid});
  final String id;
  final Map<String, dynamic> data;
  final String uid;

  @override
  Widget build(BuildContext context) {
    final likes = List<String>.from(data['likes'] ?? const []);
    final liked = uid.isNotEmpty && likes.contains(uid);
    final text = data['text'] as String? ?? '';
    final mediaUrl = data['mediaUrl'] as String?;
    final type = data['type'] as String? ?? 'text';
    final stamp = data['createdAt'];
    final when = stamp is Timestamp ? stamp.toDate().day.toString() + '/' + stamp.toDate().month.toString() : 'Just now';
    final ref = FirebaseFirestore.instance.collection('moments').doc(id);
    return Card(
      color: Colors.white,
      elevation: 1.5,
      margin: const EdgeInsets.only(bottom: 14),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(15, 14, 15, 10),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            const CircleAvatar(backgroundColor: Color(0xFFE7DFFF), child: Icon(Icons.person, color: _purple)),
            const SizedBox(width: 10),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('@' + ((data['username'] as String?) ?? 'user'), style: const TextStyle(color: _ink, fontWeight: FontWeight.w800)),
              Text('Dejavu moments · ' + when, style: const TextStyle(color: Colors.black54, fontSize: 11)),
            ])),
            const Icon(Icons.more_horiz, color: Colors.black54),
          ]),
          if (text.isNotEmpty) Padding(
            padding: const EdgeInsets.symmetric(vertical: 13),
            child: Text(text, style: const TextStyle(color: _ink, fontSize: 15, height: 1.35)),
          ),
          if (mediaUrl != null && mediaUrl.isNotEmpty && type == 'photo')
            ClipRRect(borderRadius: BorderRadius.circular(16), child: Image.network(mediaUrl, width: double.infinity, height: 210, fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => const SizedBox(height: 100, child: Center(child: Icon(Icons.broken_image_outlined))))),
          if (mediaUrl != null && mediaUrl.isNotEmpty && type == 'video')
            _MomentVideo(url: mediaUrl),
          const Divider(height: 18),
          Row(children: [
            IconButton(
              onPressed: uid.isEmpty ? null : () => ref.update({'likes': liked ? FieldValue.arrayRemove([uid]) : FieldValue.arrayUnion([uid])}),
              icon: Icon(liked ? Icons.favorite : Icons.favorite_border, color: liked ? Colors.pink : _ink),
              visualDensity: VisualDensity.compact,
            ),
            Text(likes.length.toString(), style: const TextStyle(color: _ink)),
            const SizedBox(width: 18),
            IconButton(onPressed: () => _showComments(context, ref), icon: const Icon(Icons.chat_bubble_outline, color: _ink), visualDensity: VisualDensity.compact),
            const Text('Comment', style: TextStyle(color: _ink)),
            const Spacer(),
            IconButton(
              tooltip: 'Copy post text',
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: text));
                if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Post text copied')));
              },
              icon: const Icon(Icons.ios_share, color: _ink),
            ),
          ]),
        ]),
      ),
    );
  }

  Future<void> _showComments(BuildContext context, DocumentReference<Map<String, dynamic>> post) async {
    final controller = TextEditingController();
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (c) => Padding(
        padding: EdgeInsets.fromLTRB(16, 18, 16, MediaQuery.viewInsetsOf(c).bottom + 16),
        child: SizedBox(
          height: 420,
          child: Column(children: [
            const Text('Comments', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            Expanded(child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: post.collection('comments').orderBy('createdAt').snapshots(),
              builder: (context, s) {
                if (s.hasError) return Text('Comments unavailable: ' + s.error.toString());
                if (!s.hasData) return const Center(child: CircularProgressIndicator());
                if (s.data!.docs.isEmpty) return const Center(child: Text('Be the first to comment.'));
                return ListView(children: [for (final d in s.data!.docs) ListTile(
                  leading: const CircleAvatar(child: Icon(Icons.person)),
                  title: Text(d.data()['username'] as String? ?? 'user'),
                  subtitle: Text(d.data()['text'] as String? ?? ''),
                )]);
              },
            )),
            Row(children: [
              Expanded(child: TextField(controller: controller, maxLength: 300, decoration: const InputDecoration(hintText: 'Write a comment'))),
              IconButton(
                onPressed: () async {
                  final value = controller.text.trim();
                  final user = FirebaseAuth.instance.currentUser;
                  if (value.isEmpty || user == null) return;
                  final profile = await FirebaseFirestore.instance.collection('users').doc(user.uid).get();
                  await post.collection('comments').add({
                    'uid': user.uid,
                    'username': profile.data()?['username'] ?? 'user',
                    'text': value,
                    'createdAt': FieldValue.serverTimestamp(),
                  });
                  controller.clear();
                },
                icon: const Icon(Icons.send, color: _purple),
              ),
            ]),
          ]),
        ),
      ),
    );
    controller.dispose();
  }
}


class _MomentVideo extends StatefulWidget {
  const _MomentVideo({required this.url});
  final String url;
  @override
  State<_MomentVideo> createState() => _MomentVideoState();
}

class _MomentVideoState extends State<_MomentVideo> {
  late final VideoPlayerController controller;
  bool failed = false;

  @override
  void initState() {
    super.initState();
    controller = VideoPlayerController.networkUrl(Uri.parse(widget.url))
      ..initialize().then((_) {
        if (mounted) setState(() {});
      }).catchError((_) {
        if (mounted) setState(() => failed = true);
      });
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (failed) return const SizedBox(height: 130, child: Center(child: Text('Video unavailable')));
    if (!controller.value.isInitialized) {
      return const SizedBox(height: 150, child: Center(child: CircularProgressIndicator(color: _purple)));
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: Column(children: [
        AspectRatio(aspectRatio: controller.value.aspectRatio, child: VideoPlayer(controller)),
        Row(children: [
          IconButton(
            onPressed: () => setState(() {
              controller.value.isPlaying ? controller.pause() : controller.play();
            }),
            icon: Icon(controller.value.isPlaying ? Icons.pause : Icons.play_arrow, color: _purple),
          ),
          Expanded(child: VideoProgressIndicator(controller, allowScrubbing: true)),
        ]),
      ]),
    );
  }
}
