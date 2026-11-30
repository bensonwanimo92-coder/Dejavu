import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../services/conversation_service.dart';
import 'chat_screen.dart';
import 'contact_qr_screen.dart';

class ChatsScreen extends StatelessWidget {
  const ChatsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      return const Scaffold(body: Center(child: Text('Sign in to view chats.')));
    }

    final chats = FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .collection('chats')
        .orderBy('updatedAt', descending: true)
        .snapshots();

    return Scaffold(
      appBar: AppBar(title: const Text('Chats')),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: chats,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(child: Text('Unable to load chats.'));
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final docs = snapshot.data!.docs;
          if (docs.isEmpty) {
            return const Center(child: Text('Your chats will appear here.'));
          }
          return ListView.separated(
            itemCount: docs.length,
            separatorBuilder: (_, __) => const Divider(height: 1),
            itemBuilder: (context, index) {
              final doc = docs[index];
              final data = doc.data();
              final title = data['title'] is String
                  ? data['title'] as String
                  : 'Conversation';
              final lastMessage = data['lastMessage'] is String
                  ? data['lastMessage'] as String
                  : '';
              return ListTile(
                leading: const CircleAvatar(child: Icon(Icons.person_outline)),
                title: Text(title),
                subtitle: Text(lastMessage, maxLines: 1, overflow: TextOverflow.ellipsis),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => ChatScreen(chatId: doc.id, title: title),
                  ),
                ),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => showDialog<void>(
          context: context,
          builder: (_) => const _NewChatDialog(),
        ),
        child: const Icon(Icons.person_add_alt_1),
      ),
    );
  }
}

class _NewChatDialog extends StatefulWidget {
  const _NewChatDialog();

  @override
  State<_NewChatDialog> createState() => _NewChatDialogState();
}

class _NewChatDialogState extends State<_NewChatDialog> {
  final _controller = TextEditingController();
  String? _error;
  bool _busy = false;

  Future<void> _start() async {
    final username = _controller.text.trim().toLowerCase();
    if (username.isEmpty || _busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final mapping = await FirebaseFirestore.instance.collection('usernames').doc(username).get();
      if (!mapping.exists || mapping.data()?['uid'] is! String) throw StateError('User not found');
      final otherUid = mapping.data()!['uid'] as String;
      final publicProfile = await FirebaseFirestore.instance.collection('publicProfiles').doc(otherUid).get();
      final otherDisplayName = publicProfile.data()?['displayName'] is String
          ? publicProfile.data()!['displayName'] as String : username;
      if (otherUid == FirebaseAuth.instance.currentUser?.uid) {
        throw StateError('Cannot chat with yourself');
      }
      final chatId = await ConversationService()
          .openDirect(otherUid, otherDisplayName: otherDisplayName);
      if (!mounted) return;
      Navigator.pop(context);
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ChatScreen(chatId: chatId, title: otherDisplayName),
        ),
      );
    } catch (_) {
      if (mounted) {
        setState(() {
          _error = 'User not found or unable to start chat. Check the username and connection.';
        });
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: const Text('Find or add a contact'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _controller,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _start(),
              decoration: const InputDecoration(labelText: 'Username'),
            ),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(_error!, style: const TextStyle(color: Colors.red)),
              ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: _busy ? null : () {
              Navigator.pop(context);
              Navigator.push(context, MaterialPageRoute(builder: (_) => const ContactQrScreen()));
            },
            child: const Text('Scan QR'),
          ),
          TextButton(
            onPressed: _busy ? null : () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: _busy ? null : _start,
            child: Text(_busy ? 'Searching…' : 'Start'),
          ),
        ],
      );
}
