import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import '../services/conversation_service.dart';
import 'chat_screen.dart';

class ChatsScreen extends StatelessWidget { const ChatsScreen({super.key});
 @override Widget build(BuildContext context){final uid=FirebaseAuth.instance.currentUser!.uid;return Scaffold(body:StreamBuilder<QuerySnapshot<Map<String,dynamic>>>(stream:FirebaseFirestore.instance.collection('users').doc(uid).collection('chats').orderBy('updatedAt',descending:true).snapshots(),builder:(context,s){if(s.hasError)return const Center(child:Text('Unable to load chats'));if(!s.hasData)return const Center(child:CircularProgressIndicator());if(s.data!.docs.isEmpty)return const Center(child:Text('Your chats will appear here'));return ListView.builder(itemCount:s.data!.docs.length,itemBuilder:(context,i){final d=s.data!.docs[i];final data=d.data();return ListTile(title:Text(data['title']??'Conversation'),subtitle:Text(data['lastMessage']??''),onTap:()=>Navigator.push(context,MaterialPageRoute(builder:(_)=>ChatScreen(chatId:d.id,title:data['title']??'Chat')));});}),floatingActionButton:FloatingActionButton(onPressed:()=>showDialog(context:context,builder:(_)=>const _NewChatDialog()),child:const Icon(Icons.add_chat));}
}
class _NewChatDialog extends StatefulWidget{const _NewChatDialog();@override State<_NewChatDialog> createState()=>_NewChatDialogState();}
class _NewChatDialogState extends State<_NewChatDialog>{
 final controller=TextEditingController(); String? error; bool busy=false;
 Future<void> start()async{
  setState(()=>busy=true);
  try{
   final username=controller.text.trim().toLowerCase();
   final result=await FirebaseFunctions.instance.httpsCallable('lookupUsername').call({'username':username});
   final data=Map<String,dynamic>.from(result.data as Map);
   if(data['found']!=true || data['uid'] is! String) throw StateError('User not found');
   final other=data['uid'] as String;
   if(other==FirebaseAuth.instance.currentUser!.uid) throw StateError('Cannot chat with yourself');
   final chatId=await ConversationService().openDirect(other,otherDisplayName:username);
   if(mounted){Navigator.pop(context);Navigator.push(context,MaterialPageRoute(builder:(_)=>ChatScreen(chatId:chatId,title:username)));}
  }catch(e){if(mounted)setState(()=>error='User not found or unable to start chat. Check username and connection.');}
  finally{if(mounted)setState(()=>busy=false);}
 }
 @override Widget build(BuildContext context)=>AlertDialog(title:const Text('Start a chat'),content:Column(mainAxisSize:MainAxisSize.min,children:[TextField(controller:controller,decoration:const InputDecoration(labelText:'Username')),if(error!=null)Text(error!,style:const TextStyle(color:Colors.red))]),actions:[TextButton(onPressed:busy?null:()=>Navigator.pop(context),child:const Text('Cancel')),FilledButton(onPressed:busy?null:start,child:Text(busy?'Searching…':'Start'))]);
}
