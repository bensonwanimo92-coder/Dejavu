import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

const _channelPurple = Color(0xFF673DE6);
const _channelBlue = Color(0xFF4778F5);

class ChannelsScreen extends StatefulWidget {
  const ChannelsScreen({super.key});
  @override
  State<ChannelsScreen> createState() => _ChannelsScreenState();
}

class _ChannelsScreenState extends State<ChannelsScreen> {
  String query = '';

  Future<void> _createChannel(BuildContext context) async {
    final name = TextEditingController();
    final description = TextEditingController();
    final ok = await showDialog<bool>(context: context, builder: (c) => AlertDialog(
      title: const Text('Create a channel'),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(controller: name, maxLength: 40, decoration: const InputDecoration(labelText: 'Channel name')),
        TextField(controller: description, maxLength: 180, maxLines: 3, decoration: const InputDecoration(labelText: 'Description')),
      ]),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
        FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Create')),
      ],
    ));
    if (ok == true && name.text.trim().isNotEmpty) {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return;
      final profile = await FirebaseFirestore.instance.collection('users').doc(user.uid).get();
      await FirebaseFirestore.instance.collection('channels').add({
        'name': name.text.trim(),
        'description': description.text.trim(),
        'ownerUid': user.uid,
        'ownerName': profile.data()?['displayName'] ?? profile.data()?['username'] ?? 'Creator',
        'members': [user.uid],
        'memberCount': 1,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    }
    name.dispose();
    description.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final stream = FirebaseFirestore.instance.collection('channels').orderBy('memberCount', descending: true).limit(40).snapshots();
    final uid = FirebaseAuth.instance.currentUser?.uid ?? '';
    return Scaffold(
      backgroundColor: const Color(0xFFFBF9FF),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: stream,
        builder: (context, snapshot) {
          if (snapshot.hasError) return Center(child: Text('Channels unavailable: ' + snapshot.error.toString()));
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator(color: _channelPurple));
          final docs = snapshot.data!.docs.where((doc) {
            final data = doc.data();
            final searchable = ((data['name'] as String?) ?? '') + ' ' + ((data['description'] as String?) ?? '');
            return searchable.toLowerCase().contains(query);
          }).toList();
          return ListView(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 28),
            children: [
              TextField(
                readOnly: true,
                onChanged: (value) => setState(() => query = value.trim().toLowerCase()),
                decoration: InputDecoration(
                  hintText: 'Search channels, groups, topics…',
                  prefixIcon: const Icon(Icons.search, color: _channelPurple),
                  filled: true, fillColor: const Color(0xFFEDE8FF),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: BorderSide.none),
                ),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(22),
                  gradient: const LinearGradient(colors: [_channelPurple, _channelBlue]),
                ),
                child: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Find your people.', style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800)),
                  SizedBox(height: 5),
                  Text('Join conversations around the things you love.', style: TextStyle(color: Colors.white70)),
                ]),
              ),
              const SizedBox(height: 18),
              Row(children: [
                const Text('Channels & Groups', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
                const Spacer(),
                TextButton.icon(onPressed: () => _createChannel(context), icon: const Icon(Icons.add), label: const Text('Create')),
              ]),
              if (docs.isEmpty)
                const Padding(padding: EdgeInsets.all(28), child: Text('No channels yet. Create the first community.', textAlign: TextAlign.center)),
              for (final doc in docs)
                _ChannelCard(
                  id: doc.id,
                  data: doc.data(),
                  uid: uid,
                  onOpen: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ChannelDetailScreen(channelId: doc.id, data: doc.data()))),
                ),
              const SizedBox(height: 14),
              const Text('Explore topics', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
              const SizedBox(height: 10),
              Wrap(spacing: 8, runSpacing: 8, children: [
                for (final tag in ['#Technology', '#Design', '#Travel', '#Education', '#Business', '#Photography'])
                  Chip(label: Text(tag), backgroundColor: const Color(0xFFE9E2FF), side: BorderSide.none),
              ]),
            ],
          );
        },
      ),
    );
  }
}

class _ChannelCard extends StatelessWidget {
  const _ChannelCard({required this.id, required this.data, required this.uid, required this.onOpen});
  final String id;
  final Map<String, dynamic> data;
  final String uid;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final members = List<String>.from(data['members'] ?? const []);
    final joined = members.contains(uid);
    return Card(
      color: Colors.white,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onOpen,
        child: Padding(
          padding: const EdgeInsets.all(15),
          child: Row(children: [
            Container(width: 58, height: 58, decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(17),
              gradient: const LinearGradient(colors: [_channelPurple, _channelBlue]),
            ), child: const Icon(Icons.groups_rounded, color: Colors.white, size: 30)),
            const SizedBox(width: 12),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(data['name'] as String? ?? 'Channel', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
              Text(data['description'] as String? ?? '', maxLines: 2, overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: Colors.black54, fontSize: 12)),
              const SizedBox(height: 5),
              Text((data['memberCount'] ?? members.length).toString() + ' members', style: const TextStyle(color: _channelPurple, fontSize: 11)),
            ])),
            const SizedBox(width: 8),
            FilledButton.tonal(
              onPressed: uid.isEmpty || (joined && members.length <= 1) ? null : () async {
                final ref = FirebaseFirestore.instance.collection('channels').doc(id);
                await ref.update({
                  'members': joined ? FieldValue.arrayRemove([uid]) : FieldValue.arrayUnion([uid]),
                  'memberCount': FieldValue.increment(joined ? -1 : 1),
                  'updatedAt': FieldValue.serverTimestamp(),
                });
              },
              child: Text(joined ? (members.length <= 1 ? 'Owner' : 'Joined') : 'Join'),
            ),
          ]),
        ),
      ),
    );
  }
}

class ChannelDetailScreen extends StatelessWidget {
  const ChannelDetailScreen({super.key, required this.channelId, required this.data});
  final String channelId;
  final Map<String, dynamic> data;

  Future<void> _post(BuildContext context) async {
    final controller = TextEditingController();
    final text = await showDialog<String>(context: context, builder: (c) => AlertDialog(
      title: const Text('New channel post'),
      content: TextField(controller: controller, maxLength: 1200, maxLines: 4, decoration: const InputDecoration(hintText: 'Start a discussion…')),
      actions: [TextButton(onPressed: () => Navigator.pop(c), child: const Text('Cancel')), FilledButton(onPressed: () => Navigator.pop(c, controller.text.trim()), child: const Text('Post'))],
    ));
    controller.dispose();
    final value = text?.trim() ?? '';
    final user = FirebaseAuth.instance.currentUser;
    if (value.isEmpty || user == null) return;
    final profile = await FirebaseFirestore.instance.collection('users').doc(user.uid).get();
    await FirebaseFirestore.instance.collection('channels').doc(channelId).collection('posts').add({
      'authorUid': user.uid,
      'authorName': profile.data()?['displayName'] ?? profile.data()?['username'] ?? 'Member',
      'text': value,
      'createdAt': FieldValue.serverTimestamp(),
      'likes': <String>[],
    });
  }

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid ?? '';
    final joined = List<String>.from(data['members'] ?? const []).contains(uid);
    final posts = FirebaseFirestore.instance.collection('channels').doc(channelId).collection('posts').orderBy('createdAt', descending: true).snapshots();
    return Scaffold(
      backgroundColor: const Color(0xFFFBF9FF),
      appBar: AppBar(title: Text(data['name'] as String? ?? 'Channel')),
      floatingActionButton: joined ? FloatingActionButton(onPressed: () => _post(context), child: const Icon(Icons.edit)) : null,
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: posts,
        builder: (context, snapshot) {
          if (snapshot.hasError) return Center(child: Text('Posts unavailable: ' + snapshot.error.toString()));
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
          final docs = snapshot.data!.docs;
          if (docs.isEmpty) return const Center(child: Text('No posts yet. Start the conversation.'));
          return ListView(padding: const EdgeInsets.all(14), children: [
            for (final post in docs)
              Card(color: Colors.white, child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(post.data()['authorName'] as String? ?? 'Member', style: const TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                Text(post.data()['text'] as String? ?? ''),
              ]))),
          ]);
        },
      ),
    );
  }
}
