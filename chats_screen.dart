import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../services/conversation_service.dart';
import '../services/contact_discovery_service.dart';
import 'chat_screen.dart';
import 'contact_qr_screen.dart';

class ChatsScreen extends StatelessWidget {
  const ChatsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      return const Scaffold(
        body: Center(child: Text('Sign in to view chats.')),
      );
    }

    final chats = FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .collection('chats')
        .orderBy('updatedAt', descending: true)
        .snapshots();

    return Scaffold(
      appBar: AppBar(
        title: const Text('De~javu'),
        actions: [
          IconButton(
            tooltip: 'Find or add contact',
            icon: const Icon(Icons.person_add_alt_1),
            onPressed: () => showDialog<void>(
              context: context,
              builder: (_) => const _NewChatDialog(),
            ),
          ),
        ],
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: chats,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Text('Unable to load chats: ${snapshot.error}'),
            );
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final docs = snapshot.data!.docs;
          if (docs.isEmpty) {
            return const Center(child: Text('Your chats will appear here.'));
          }

          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 88),
            itemCount: docs.length,
            separatorBuilder: (_, __) => const SizedBox(height: 8),
            itemBuilder: (context, index) {
              final doc = docs[index];
              final data = doc.data();
              final title = data['title'] is String
                  ? data['title'] as String
                  : 'Conversation';
              final last = data['lastMessage'] is String
                  ? data['lastMessage'] as String
                  : '';

              return Card(
                color: Theme.of(context).colorScheme.surfaceContainerLow,
                clipBehavior: Clip.antiAlias,
                child: ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 6,
                  ),
                  leading: CircleAvatar(
                    backgroundColor:
                        Theme.of(context).colorScheme.primaryContainer,
                    child: Icon(
                      Icons.person_outline,
                      color: Theme.of(context).colorScheme.onPrimaryContainer,
                    ),
                  ),
                  title: Text(
                    title,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    last.isEmpty ? 'Start a conversation' : last,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) =>
                            ChatScreen(chatId: doc.id, title: title),
                      ),
                    );
                  },
                ),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => showDialog<void>(
          context: context,
          builder: (_) => const _NewChatDialog(),
        ),
        icon: const Icon(Icons.edit_square),
        label: const Text('New chat'),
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
    final username = _controller.text
        .trim()
        .replaceFirst(RegExp(r'^@'), '')
        .toLowerCase();
    if (username.isEmpty || _busy) return;

    if (!RegExp(r'^[a-z0-9_]{3,24}$').hasMatch(username)) {
      setState(() => _error =
          'Enter a valid username (3–24 letters, numbers or underscores).');
      return;
    }

    setState(() {
      _busy = true;
      _error = null;
    });

    try {
      final discovery = ContactDiscoveryService();
      final result = await discovery.searchUsername(username);
      if (result['found'] != true || result['uid'] is! String) {
        throw StateError('No account uses @$username');
      }
      final otherUid = result['uid'] as String;
      if (otherUid == FirebaseAuth.instance.currentUser?.uid) {
        throw StateError('You cannot start a chat with yourself.');
      }

      final publicProfile = await FirebaseFirestore.instance
          .collection('publicProfiles')
          .doc(otherUid)
          .get();
      final profile = publicProfile.data();
      final displayName =
          profile?['displayName'] is String &&
                  (profile!['displayName'] as String).trim().isNotEmpty
              ? profile['displayName'] as String
              : username;

      final chatId = await ConversationService()
          .openDirect(otherUid, otherDisplayName: displayName);
      if (!mounted) return;

      Navigator.pop(context);
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ChatScreen(chatId: chatId, title: displayName),
        ),
      );
    } on FirebaseException catch (e) {
      if (mounted) {
        setState(() => _error =
            'Firebase ${e.code}: ${e.message ?? 'Request failed'}');
      }
    } catch (e) {
      if (mounted) {
        setState(() =>
            _error = e.toString().replaceFirst('Bad state: ', ''));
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
              decoration: const InputDecoration(
                labelText: 'Username',
                hintText: '@username',
              ),
            ),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  _error!,
                  style: const TextStyle(color: Colors.red),
                ),
              ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: _busy
                ? null
                : () {
                    Navigator.pop(context);
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const ContactQrScreen(),
                      ),
                    );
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
