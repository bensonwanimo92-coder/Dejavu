import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../services/media_storage_service.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

class ProfileEditorScreen extends StatefulWidget {
  const ProfileEditorScreen({super.key});

  @override
  State<ProfileEditorScreen> createState() => _ProfileEditorScreenState();
}

class _ProfileEditorScreenState extends State<ProfileEditorScreen> {
  final name = TextEditingController();
  final bio = TextEditingController();
  String? photo;
  bool busy = false;

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('users').doc(user.uid).get();
      final data = snapshot.data() ?? <String, dynamic>{};
      name.text = data['displayName'] as String? ?? '';
      bio.text = data['bio'] as String? ?? '';
      photo = data['photoUrl'] as String?;
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not load profile: $error')),
        );
      }
    } finally {
      if (mounted) setState(() {});
    }
  }

  Future<void> pick() async {
    if (busy) return;
    final image = await ImagePicker().pickImage(
      source: ImageSource.gallery, imageQuality: 85, maxWidth: 1200,
    );
    if (image == null || !mounted) return;

    setState(() => busy = true);
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) throw StateError('Sign in before uploading a photo.');
      final file = File(image.path);
      if (!await file.exists() || await file.length() == 0) {
        throw StateError('The selected image is empty or unavailable.');
      }

      // A fresh object path prevents stale references when replacing a photo.
      final downloadUrl = await MediaStorageService().upload(
        file: file, contentType: 'image/jpeg', scope: 'profiles',
      );
      // Persist the new URL immediately so leaving the editor cannot discard it.
      final profileRef = FirebaseFirestore.instance.collection('users').doc(user.uid);
      final current = (await profileRef.get()).data() ?? <String, dynamic>{};
      await profileRef.set({
        'photoUrl': downloadUrl,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      await FirebaseFirestore.instance.collection('publicProfiles').doc(user.uid).set({
        'uid': user.uid,
        'username': current['username'] ?? '',
        'displayName': current['displayName'] ?? '',
        'bio': current['bio'] ?? '',
        'photoUrl': downloadUrl,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      if (!mounted) return;
      setState(() => photo = downloadUrl);
    } on FirebaseException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Photo upload failed: ${error.message ?? 'Please try again.'}')),
        );
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Photo upload failed: $error')),
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> save() async {
    final displayName = name.text.trim();
    final bioText = bio.text.trim();
    if (displayName.isEmpty || displayName.length > 60 || bioText.length > 160) return;
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please sign in again to save your profile.')),
      );
      return;
    }

    setState(() => busy = true);
    try {
      final userRef = FirebaseFirestore.instance.collection('users').doc(user.uid);
      final existing = (await userRef.get()).data() ?? <String, dynamic>{};
      final profile = <String, dynamic>{
        'uid': user.uid,
        'username': existing['username'] ?? '',
        'displayName': displayName,
        'bio': bioText,
        'updatedAt': FieldValue.serverTimestamp(),
        'photoUrl': photo ?? existing['photoUrl'] ?? '',
      };
      await userRef.set({
        'displayName': displayName,
        'bio': bioText,
        'updatedAt': FieldValue.serverTimestamp(),
        if (photo != null) 'photoUrl': photo,
      }, SetOptions(merge: true));
      await FirebaseFirestore.instance.collection('publicProfiles')
          .doc(user.uid).set(profile, SetOptions(merge: true));
      if (mounted) Navigator.pop(context, true);
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Save failed: $error')),
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  void dispose() {
    name.dispose();
    bio.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Edit profile')),
    body: ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Center(child: GestureDetector(
          onTap: busy ? null : pick,
          child: CircleAvatar(
            radius: 56,
            backgroundImage: photo == null ? null : NetworkImage(photo!),
            child: photo == null ? const Icon(Icons.person, size: 52) : null,
          ),
        )),
        const SizedBox(height: 10),
        Center(child: TextButton.icon(
          onPressed: busy ? null : pick,
          icon: const Icon(Icons.photo_camera),
          label: const Text('Change profile photo'),
        )),
                FutureBuilder<Map<String, dynamic>?>(
          future: FirebaseFirestore.instance.collection('users').doc(FirebaseAuth.instance.currentUser?.uid ?? '').get().then((s) => s.data()),
          builder: (context, snapshot) {
            final handle = snapshot.data?['username'] as String? ?? '';
            return ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.alternate_email),
              title: Text(handle.isEmpty ? 'Username not set' : '@$handle'),
              subtitle: const Text('Your public De~javu username'),
            );
          },
        ),
        TextField(
          controller: name, maxLength: 60,
          decoration: const InputDecoration(labelText: 'Display name'),
        ),
        TextField(
          controller: bio, maxLength: 160,
          decoration: const InputDecoration(labelText: 'Bio'),
        ),
        const SizedBox(height: 20),
        FilledButton(
          onPressed: busy ? null : save,
          child: Text(busy ? 'Please wait…' : 'Save profile'),
        ),
      ],
    ),
  );
}
