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
  String username = '';
  bool busy = false;
  bool loading = true;

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      if (mounted) setState(() => loading = false);
      return;
    }
    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('users').doc(user.uid).get();
      final data = snapshot.data() ?? <String, dynamic>{};
      name.text = (data['displayName'] as String?) ?? user.displayName ?? '';
      bio.text = data['bio'] as String? ?? '';
      photo = (data['photoUrl'] as String?) ?? user.photoURL;
      username = data['username'] as String? ?? '';
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not load profile: $error')),
        );
      }
    } finally {
      if (mounted) setState(() => loading = false);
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
      final downloadUrl = await MediaStorageService().upload(
        file: file, contentType: 'image/jpeg', scope: 'profiles',
      );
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
    if (displayName.isEmpty || displayName.length > 60) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Display name must be 1–60 characters.')),
      );
      return;
    }
    if (bioText.length > 160) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Bio must be 160 characters or fewer.')),
      );
      return;
    }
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
      final publicRef = FirebaseFirestore.instance.collection('publicProfiles').doc(user.uid);
      final current = (await userRef.get()).data() ?? <String, dynamic>{};
      final resolvedUsername = current['username'] as String? ?? username;
      final updates = <String, dynamic>{
        'displayName': displayName,
        'bio': bioText,
        'updatedAt': FieldValue.serverTimestamp(),
        if (photo != null && photo!.isNotEmpty) 'photoUrl': photo,
      };

      await userRef.set(updates, SetOptions(merge: true));
      await publicRef.set({
        'uid': user.uid,
        'username': resolvedUsername,
        'displayName': displayName,
        'bio': bioText,
        if (photo != null && photo!.isNotEmpty) 'photoUrl': photo,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      await user.updateDisplayName(displayName);
      if (photo != null && photo!.isNotEmpty) {
        await user.updatePhotoURL(photo);
      }
      await user.reload();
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
    body: loading
        ? const Center(child: CircularProgressIndicator())
        : ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Center(child: GestureDetector(
                onTap: busy ? null : pick,
                child: CircleAvatar(
                  radius: 56,
                  backgroundImage: photo == null || photo!.isEmpty
                      ? null : NetworkImage(photo!),
                  child: photo == null || photo!.isEmpty
                      ? const Icon(Icons.person, size: 52) : null,
                ),
              )),
              const SizedBox(height: 10),
              Center(child: TextButton.icon(
                onPressed: busy ? null : pick,
                icon: const Icon(Icons.photo_camera),
                label: const Text('Change profile photo'),
              )),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.alternate_email),
                title: Text(username.isEmpty ? 'Username not set' : '@$username'),
                subtitle: const Text('Your De~javu username'),
              ),
              TextField(
                controller: name,
                maxLength: 60,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(labelText: 'Display name'),
              ),
              TextField(
                controller: bio,
                maxLength: 160,
                maxLines: 3,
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
