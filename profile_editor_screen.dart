import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';

class ProfileEditorScreen extends StatefulWidget { const ProfileEditorScreen({super.key}); @override State<ProfileEditorScreen> createState()=>_ProfileEditorScreenState(); }
class _ProfileEditorScreenState extends State<ProfileEditorScreen>{
 final name=TextEditingController(), bio=TextEditingController(); String? photo; bool busy=false;
 @override void initState(){super.initState();load();}
 Future<void> load()async{final u=FirebaseAuth.instance.currentUser;if(u==null)return;final d=(await FirebaseFirestore.instance.collection('users').doc(u.uid).get()).data()??{};name.text=d['displayName']??'';bio.text=d['bio']??'';photo=d['photoUrl'];if(mounted)setState((){});}
 Future<void> pick()async{final x=await ImagePicker().pickImage(source:ImageSource.gallery,imageQuality:85,maxWidth:1200);if(x==null)return;setState(()=>busy=true);try{final uid=FirebaseAuth.instance.currentUser!.uid;final ref=FirebaseStorage.instance.ref('profiles/$uid/avatar.jpg');await ref.putFile(File(x.path),SettableMetadata(contentType:'image/jpeg'));photo=await ref.getDownloadURL();}catch(e){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('Photo upload failed: $e')));}finally{if(mounted)setState(()=>busy=false);}}
 Future<void> save()async{if(name.text.trim().isEmpty||name.text.trim().length>60||bio.text.length>160)return;setState(()=>busy=true);try{final uid=FirebaseAuth.instance.currentUser!.uid;await FirebaseFirestore.instance.collection('users').doc(uid).set({'displayName':name.text.trim(),'bio':bio.text.trim(),'photoUrl':photo},SetOptions(merge:true));if(mounted)Navigator.pop(context);}catch(e){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('Save failed: $e')));}finally{if(mounted)setState(()=>busy=false);}}
 @override void dispose(){name.dispose();bio.dispose();super.dispose();}
 @override Widget build(BuildContext c)=>Scaffold(appBar:AppBar(title:const Text('Edit profile')),body:ListView(padding:const EdgeInsets.all(20),children:[Center(child:GestureDetector(onTap:busy?null:pick,child:CircleAvatar(radius:56,backgroundImage:photo!=null?NetworkImage(photo!):null,child:photo==null?const Icon(Icons.person,size:52):null))),const SizedBox(height:10),Center(child:TextButton.icon(onPressed:busy?null:pick,icon:const Icon(Icons.photo_camera),label:const Text('Change profile photo'))),TextField(controller:name,maxLength:60,decoration:const InputDecoration(labelText:'Display name')),TextField(controller:bio,maxLength:160,decoration:const InputDecoration(labelText:'Bio')),const SizedBox(height:20),FilledButton(onPressed:busy?null:save,child:Text(busy?'Please wait…':'Save profile'))]));
}