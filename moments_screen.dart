import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:video_player/video_player.dart';

class MomentsScreen extends StatelessWidget { const MomentsScreen({super.key});
 // ignore_for_file: use_build_context_synchronously
 Future<void> add(BuildContext context)async{final choice=await showModalBottomSheet<String>(context:context,builder:(c)=>SafeArea(child:Wrap(children:[ListTile(title:const Text('Photo moment'),leading:const Icon(Icons.photo),onTap:()=>Navigator.pop(c,'photo')),ListTile(title:const Text('Video moment'),leading:const Icon(Icons.video_library),onTap:()=>Navigator.pop(c,'video')),ListTile(title:const Text('Text moment'),leading:const Icon(Icons.text_fields),onTap:()=>Navigator.pop(c,'text'))])));if(choice==null)return;final uid=FirebaseAuth.instance.currentUser!.uid;String? mediaUrl;String? caption;
 try{if(choice=='text'){caption=await showDialog<String>(context:context,builder:(c){final t=TextEditingController();return AlertDialog(title:const Text('Write a moment'),content:TextField(controller:t,maxLength:600,decoration:const InputDecoration(hintText:'Share what is happening…')),actions:[TextButton(onPressed:()=>Navigator.pop(c),child:const Text('Cancel')),FilledButton(onPressed:()=>Navigator.pop(c,t.text.trim()),child:const Text('Post'))]);});if(caption==null||caption.isEmpty)return;}else{final x=choice=='photo'?await ImagePicker().pickImage(source:ImageSource.gallery,imageQuality:80):await ImagePicker().pickVideo(source:ImageSource.gallery,maxDuration:const Duration(seconds:30));if(x==null)return;final ext=choice=='photo'?'jpg':'mp4';final ref=FirebaseStorage.instance.ref('moments/$uid/${DateTime.now().millisecondsSinceEpoch}.$ext');await ref.putFile(File(x.path),SettableMetadata(contentType:choice=='photo'?'image/jpeg':'video/mp4'));mediaUrl=await ref.getDownloadURL();caption='';}
 await FirebaseFirestore.instance.collection('moments').add({'uid':uid,'kind':choice,'mediaUrl':mediaUrl,'text':caption,'createdAt':FieldValue.serverTimestamp(),'expiresAt':Timestamp.fromDate(DateTime.now().add(const Duration(hours:24))),'views':[]});if(context.mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Moment posted')));}
 catch(e){if(context.mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('Could not post moment: $e')));}}
 @override Widget build(BuildContext context){final uid=FirebaseAuth.instance.currentUser?.uid;return Scaffold(floatingActionButton:FloatingActionButton.extended(onPressed:uid==null?null:()=>add(context),icon:const Icon(Icons.add),label:const Text('Add moment')),body:uid==null?const Center(child:Text('Sign in to view moments')):StreamBuilder<QuerySnapshot<Map<String,dynamic>>>(stream:FirebaseFirestore.instance.collection('moments').where('expiresAt',isGreaterThan:Timestamp.now()).orderBy('expiresAt').snapshots(),builder:(c,s){if(s.hasError)return Center(child:Text('Moments unavailable: ${s.error}'));if(!s.hasData)return const Center(child:CircularProgressIndicator());final docs=s.data!.docs;return ListView(padding:const EdgeInsets.all(12),children:[Card(child:ListTile(leading:const CircleAvatar(child:Icon(Icons.add)),title:const Text('Create a Moment'),subtitle:const Text('Photo, video or text · expires after 24 hours'),onTap:()=>add(context))),for(final d in docs) ...[Builder(builder:(ctx){final data=d.data();final own=data['uid']==uid;final kind=data['kind']??'text';final caption=(data['text']??'') as String;return Card(clipBehavior:Clip.antiAlias,child:ListTile(leading:CircleAvatar(child:Icon(kind=='video'?Icons.play_circle_outline:kind=='photo'?Icons.image_outlined:Icons.text_fields)),title:Text(own?'Your Moment':'Moment'),subtitle:Text(caption.isNotEmpty?caption:(kind=='video'?'Video Moment':kind=='photo'?'Photo Moment':'Text Moment'),maxLines:2,overflow:TextOverflow.ellipsis),trailing:const Icon(Icons.chevron_right),onTap:()=>_openMoment(ctx,data)));})]]);}));}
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
    if (widget.data['kind'] == 'video') {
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
    final kind = widget.data['kind'] as String? ?? 'text';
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
