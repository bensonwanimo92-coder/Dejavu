import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

const _profilePurple = Color(0xFF673DE6);

bool _momentIsActive(Map<String, dynamic> data) {
  final now = DateTime.now();
  final expiry = data['expiresAt'];
  if (expiry is Timestamp) return expiry.toDate().isAfter(now);
  final created = data['createdAt'];
  return created is Timestamp &&
      created.toDate().add(const Duration(hours: 24)).isAfter(now);
}

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key, required this.onSettings, required this.onEditProfile});
  final VoidCallback onSettings;
  final VoidCallback onEditProfile;

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return const Center(child: Text('Sign in to view your profile.'));
    final profile = FirebaseFirestore.instance.collection('users').doc(user.uid).snapshots();
    final posts = FirebaseFirestore.instance.collection('moments').where('userId', isEqualTo: user.uid).orderBy('createdAt', descending: true).snapshots();
    return Scaffold(
      backgroundColor: const Color(0xFFFBF9FF),
      body: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: profile,
        builder: (context, snapshot) {
          if (snapshot.hasError) return Center(child: Text('Profile unavailable: ' + snapshot.error.toString()));
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator(color: _profilePurple));
          final data = snapshot.data!.data() ?? {};
          final username = data['username'] as String? ?? 'user';
          final name = data['displayName'] as String? ?? username;
          final photo = data['photoUrl'] as String? ?? '';
          final bio = data['bio'] as String? ?? '';
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
            children: [
              Row(children: [
                const Expanded(child: Text('Profile', style: TextStyle(fontSize: 25, fontWeight: FontWeight.w900))),
                IconButton(onPressed: onSettings, icon: const Icon(Icons.settings_outlined, color: _profilePurple), tooltip: 'Settings'),
              ]),
              Row(children: [
                CircleAvatar(
                  radius: 48,
                  backgroundColor: const Color(0xFFE7DFFF),
                  backgroundImage: photo.startsWith('http') ? NetworkImage(photo) : null,
                  child: photo.startsWith('http') ? null : const Icon(Icons.person, size: 52, color: _profilePurple),
                ),
                const SizedBox(width: 16),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('@' + username, style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w900)),
                  Text(name, style: const TextStyle(color: Colors.black54)),
                  if (bio.isNotEmpty) Text(bio, maxLines: 2, overflow: TextOverflow.ellipsis),
                ])),
              ]),
              const SizedBox(height: 20),
              StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                stream: posts,
                builder: (context, p) {
                  final count = p.data?.docs.where((doc) => _momentIsActive(doc.data())).length ?? 0;
                  return Row(children: [
                    _Stat(value: count.toString(), label: 'Posts'),
                    const _Stat(value: '—', label: 'Followers'),
                    const _Stat(value: '—', label: 'Following'),
                  ]);
                },
              ),
              const SizedBox(height: 16),
              Row(children: [
                Expanded(child: FilledButton(
                  onPressed: onEditProfile,
                  style: FilledButton.styleFrom(backgroundColor: _profilePurple),
                  child: const Text('Edit Profile'),
                )),
                const SizedBox(width: 10),
                Expanded(child: OutlinedButton.icon(
                  onPressed: () async {
                    await Clipboard.setData(ClipboardData(text: '@' + username));
                    if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Username copied to share')));
                  },
                  icon: const Icon(Icons.share_outlined),
                  label: const Text('Share Profile'),
                )),
              ]),
              const SizedBox(height: 24),
              const Text('Your moments', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
              const SizedBox(height: 12),
              StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                stream: posts,
                builder: (context, p) {
                  if (p.hasError) return Text('Posts unavailable: ' + p.error.toString());
                  if (!p.hasData) return const Center(child: CircularProgressIndicator());
                  final docs = p.data!.docs.where((doc) => _momentIsActive(doc.data())).toList();
                  if (docs.isEmpty) return const Padding(padding: EdgeInsets.all(24), child: Text('Your photos, videos and stories will appear here.'));
                  return GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: docs.length,
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 3, crossAxisSpacing: 5, mainAxisSpacing: 5),
                    itemBuilder: (context, i) {
                      final d = docs[i].data();
                      final url = d['mediaUrl'] as String?;
                      return Container(
                        color: const Color(0xFFEAE4F7),
                        child: url != null && url.startsWith('http')
                            ? Image.network(url, fit: BoxFit.cover, errorBuilder: (_, __, ___) => const Icon(Icons.image_not_supported))
                            : Center(child: Padding(padding: const EdgeInsets.all(6), child: Text(d['text'] as String? ?? '', maxLines: 5, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center))),
                      );
                    },
                  );
                },
              ),
            ],
          );
        },
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.value, required this.label});
  final String value, label;
  @override
  Widget build(BuildContext context) => Expanded(child: Column(children: [
    Text(value, style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w900)),
    Text(label, style: const TextStyle(color: Colors.black54)),
  ]));
}
